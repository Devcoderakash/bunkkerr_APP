import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_notification.dart';
import '../models/safety_models.dart';
import 'campus_feed_service.dart';
import 'chat_service.dart';
import 'event_service.dart';
import 'local_alert_bridge.dart';
import 'match_service.dart';
import 'safety_service.dart';
import 'social_service.dart';
import 'supabase_config.dart';

/// Aggregates live chats, buddy requests, events, and quest updates into
/// an observable notification feed + floating alert banner.
class NotificationService {
  NotificationService._internal() {
    _chatService.changes.addListener(_scheduleRefresh);
    _matchService.changes.addListener(_scheduleRefresh);
    _eventService.changes.addListener(_scheduleRefresh);
    _campusFeedService.changes.addListener(_scheduleRefresh);
    _socialService.changes.addListener(_scheduleRefresh);
    _safetyService.changes.addListener(_scheduleRefresh);
  }

  static final NotificationService instance = NotificationService._internal();

  final ChatService _chatService = const ChatService();
  final MatchService _matchService = const MatchService();
  final EventService _eventService = EventService();
  final CampusFeedService _campusFeedService = const CampusFeedService();
  final SocialService _socialService = const SocialService();
  final SafetyService _safetyService = const SafetyService();

  final ValueNotifier<List<AppNotification>> notifications =
      ValueNotifier<List<AppNotification>>(const []);
  final ValueNotifier<AppNotification?> activeBanner =
      ValueNotifier<AppNotification?>(null);

  final Set<String> _readIds = <String>{};
  final Set<String> _dismissedIds = <String>{};
  final Map<String, int> _lastConvUnread = <String, int>{};
  final Set<String> _seenIncomingIds = <String>{};
  final Set<String> _seenAcceptedIds = <String>{};

  bool _initialized = false;
  bool _isRefreshing = false;
  bool _pendingRefresh = false;
  Timer? _bannerTimer;
  Timer? _pollTimer;
  RealtimeChannel? _realtimeChannel;
  String? _realtimeUid;

  void startRealtimeSync() {
    if (!SupabaseConfig.isEnabled) return;
    final uid = SupabaseConfig.currentUserId;
    if (uid == null || _realtimeUid == uid) return;

    final prev = _realtimeChannel;
    if (prev != null) {
      SupabaseConfig.client.removeChannel(prev);
    }

    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _scheduleRefresh(),
    );

    _realtimeUid = uid;
    _realtimeChannel = SupabaseConfig.client
        .channel('bunkkerrs:alerts:$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          callback: (_) => _scheduleRefresh(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'buddy_requests',
          callback: (_) => _scheduleRefresh(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'follows',
          callback: (_) => _scheduleRefresh(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'safe_walks',
          callback: (_) => _scheduleRefresh(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'sos_alerts',
          callback: (_) => _scheduleRefresh(),
        )
        .subscribe();
  }

  int get unreadCount => notifications.value.where((n) => !n.isRead).length;

  void _scheduleRefresh() {
    refresh();
  }

  Future<void> refresh() async {
    if (_isRefreshing) {
      _pendingRefresh = true;
      return;
    }
    _isRefreshing = true;

    try {
      final results = await Future.wait([
        _chatService.getConversations(),
        _matchService.getConnections(),
        _eventService.getEvents(),
        _socialService.getIncomingFollowRequests().catchError(
          (_) => const <SocialUserSummary>[],
        ),
        _safetyService.getNotificationPreferences().catchError(
          (_) => const NotificationPreferences(),
        ),
        _safetyService.getSafeWalkState().catchError(
          (_) => const SafeWalkState(),
        ),
        _safetyService.getSosState().catchError((_) => const SosState()),
      ]);

      final conversations = results[0] as dynamic;
      final connections = results[1] as dynamic;
      final events = results[2] as dynamic;
      final followRequests = results[3] as List<SocialUserSummary>;
      final prefs = results[4] as NotificationPreferences;
      final walkState = results[5] as SafeWalkState;
      final sosState = results[6] as SosState;

      final built = <AppNotification>[];
      AppNotification? bannerCandidate;

      // 1. Unread chat conversations.
      if (prefs.messages) {
        for (final conv in conversations) {
          if (conv.unreadCount <= 0) {
            _lastConvUnread[conv.id] = 0;
            continue;
          }
          final id = 'chat_${conv.id}';
          final prevCount = _lastConvUnread[conv.id] ?? 0;
          if (_initialized && conv.unreadCount > prevCount) {
            _readIds.remove(id);
            _dismissedIds.remove(id);
          }
          _lastConvUnread[conv.id] = conv.unreadCount;

          if (_dismissedIds.contains(id)) continue;

          final item = AppNotification(
            id: id,
            title: '${conv.student.name} sent a message',
            body: conv.lastMessage,
            type: AppNotificationType.chat,
            createdAt: conv.lastMessageAt,
            isRead: _readIds.contains(id),
            conversationId: conv.id,
            studentId: conv.student.id,
            avatarEmoji: conv.student.emojiAvatar,
            avatarUrl: conv.student.avatarUrl,
          );
          built.add(item);

          if (_initialized && conv.unreadCount > prevCount && !item.isRead) {
            bannerCandidate ??= item;
          }
        }
      }

      // 2. Incoming buddy requests & accepted connections.
      for (final entry in connections) {
        if (entry.isIncomingPending && prefs.buddyRequests) {
          final id = 'req_in_${entry.student.id}';
          final isNew =
              _initialized && !_seenIncomingIds.contains(entry.student.id);
          _seenIncomingIds.add(entry.student.id);
          if (_dismissedIds.contains(id)) continue;

          final item = AppNotification(
            id: id,
            title: '${entry.student.name} wants to be buddies',
            body: '${entry.student.college} • Tap to review request',
            type: AppNotificationType.buddyRequest,
            createdAt: entry.createdAt,
            isRead: _readIds.contains(id),
            studentId: entry.student.id,
            avatarEmoji: entry.student.emojiAvatar,
            avatarUrl: entry.student.avatarUrl,
          );
          built.add(item);
          if (isNew && !item.isRead) {
            bannerCandidate ??= item;
          }
        } else if (entry.isConnected) {
          final id = 'buddy_acc_${entry.student.id}';
          final isNew =
              _initialized && !_seenAcceptedIds.contains(entry.student.id);
          _seenAcceptedIds.add(entry.student.id);
          if (_dismissedIds.contains(id)) continue;

          final item = AppNotification(
            id: id,
            title: 'Connected with ${entry.student.name}',
            body: 'You are campus buddies — say hi in Chats!',
            type: AppNotificationType.buddyAccepted,
            createdAt: entry.createdAt,
            isRead: _readIds.contains(id),
            studentId: entry.student.id,
            avatarEmoji: entry.student.emojiAvatar,
            avatarUrl: entry.student.avatarUrl,
          );
          built.add(item);
          if (isNew && !item.isRead) {
            bannerCandidate ??= item;
          }
        }
      }

      // 2b. Incoming follow requests.
      if (prefs.followRequests) {
        for (final req in followRequests) {
          final id = 'follow_in_${req.id}';
          final isNew = _initialized && !_seenIncomingIds.contains(id);
          _seenIncomingIds.add(id);
          if (_dismissedIds.contains(id)) continue;

          final handlePart = req.handle != null ? '@${req.handle}' : req.college;
          final item = AppNotification(
            id: id,
            title: '${req.name} wants to follow you',
            body: '$handlePart • Tap to review request',
            type: AppNotificationType.followRequest,
            createdAt: req.timestamp ?? DateTime.now(),
            isRead: _readIds.contains(id),
            studentId: req.id,
            avatarEmoji: req.emojiAvatar,
            avatarUrl: req.avatarUrl,
          );
          built.add(item);
          if (isNew && !item.isRead) {
            bannerCandidate ??= item;
          }
        }
      }

      // 2c. Safe Walk watch alerts & SOS alerts from trusted connections.
      if (prefs.safeWalkAlerts) {
        for (final walk in walkState.watchingWalks) {
          final id = 'safewalk_${walk.id}';
          if (_dismissedIds.contains(id)) continue;
          final missed = walk.status == SafeWalkStatus.missedAlertSent;
          final item = AppNotification(
            id: id,
            title: missed
                ? 'Safe Walk check-in missed: ${walk.peerName}'
                : 'Safe Walk active: ${walk.peerName}',
            body: 'Heading to ${walk.destination}',
            type: AppNotificationType.safeWalkAlert,
            createdAt: walk.alertSentAt ?? walk.createdAt,
            isRead: _readIds.contains(id) && !missed,
            avatarEmoji: walk.peerEmoji,
          );
          built.add(item);
          if (missed && !_seenIncomingIds.contains(id)) {
            _seenIncomingIds.add(id);
            bannerCandidate ??= item;
          }
        }
      }

      for (final sos in sosState.peerAlerts) {
        final id = 'sos_${sos.id}';
        if (_dismissedIds.contains(id)) continue;
        final item = AppNotification(
          id: id,
          title: 'SOS alert from ${sos.senderName ?? "trusted friend"}',
          body: sos.note.isNotEmpty
              ? sos.note
              : 'Needs help — check Safety Hub immediately',
          type: AppNotificationType.sosAlert,
          createdAt: sos.triggeredAt,
          isRead: _readIds.contains(id),
        );
        built.add(item);
        if (!_seenIncomingIds.contains(id)) {
          _seenIncomingIds.add(id);
          bannerCandidate ??= item;
        }
      }

      // 3. Registered upcoming campus events (or featured soon).
      if (prefs.eventReminders) {
        final upcoming = events.take(2).toList();
        for (final event in upcoming) {
          final id = 'event_${event.id}';
          if (_dismissedIds.contains(id)) continue;
          final isRegistered = event.isRegistered;
          built.add(
            AppNotification(
              id: id,
              title: isRegistered
                  ? 'Registered: ${event.title}'
                  : 'Happening soon: ${event.title}',
              body: '${event.venue} • ${event.organizer}',
              type: AppNotificationType.event,
              createdAt: event.dateTime,
              isRead: _readIds.contains(id) || !isRegistered,
              eventId: event.id,
            ),
          );
        }
      }

      built.sort((a, b) {
        if (a.isRead != b.isRead) return a.isRead ? 1 : -1;
        return b.createdAt.compareTo(a.createdAt);
      });

      _initialized = true;
      notifications.value = built;

      if (bannerCandidate != null) {
        pushBanner(bannerCandidate);
      }
    } catch (_) {
      // Keep existing notification list on transient errors.
    } finally {
      _isRefreshing = false;
      if (_pendingRefresh) {
        _pendingRefresh = false;
        unawaited(refresh());
      }
    }
  }

  /// Displays a floating top notification bar briefly without blocking touches,
  /// plus triggers Android's native heads-up pop-up notification & Bunkkerrs chime.
  void pushBanner(AppNotification notification) {
    _bannerTimer?.cancel();
    activeBanner.value = notification;
    final senderName = notification.title
        .replaceAll(' sent a message', '')
        .replaceAll(' wants to be buddies', '')
        .replaceAll(' wants to follow you', '')
        .replaceAll('Connected with ', '')
        .trim();
    unawaited(
      LocalAlertBridge.showSystemNotification(
        notificationId: notification.id,
        title: notification.title,
        body: notification.body,
        subtitle: switch (notification.type) {
          AppNotificationType.chat => 'New message',
          AppNotificationType.buddyRequest ||
          AppNotificationType.followRequest => 'New request',
          AppNotificationType.sosAlert ||
          AppNotificationType.safeWalkAlert => 'Safety Alert',
          _ => 'Bunkkerrs',
        },
        senderName: senderName.isEmpty ? notification.title : senderName,
        avatarText: notification.avatarEmoji ?? '',
      ),
    );
    _bannerTimer = Timer(const Duration(seconds: 4), () {
      if (activeBanner.value?.id == notification.id) {
        activeBanner.value = null;
      }
    });
  }

  void dismissBanner() {
    _bannerTimer?.cancel();
    activeBanner.value = null;
  }

  void markRead(String id) {
    _readIds.add(id);
    notifications.value = [
      for (final n in notifications.value)
        if (n.id == id) n.copyWith(isRead: true) else n,
    ];
  }

  void markAllRead() {
    for (final n in notifications.value) {
      _readIds.add(n.id);
    }
    notifications.value = [
      for (final n in notifications.value) n.copyWith(isRead: true),
    ];
    dismissBanner();
  }

  void clearAll() {
    for (final n in notifications.value) {
      _dismissedIds.add(n.id);
      _readIds.add(n.id);
    }
    notifications.value = const [];
    dismissBanner();
  }

  void resetSession() {
    _bannerTimer?.cancel();
    _pollTimer?.cancel();
    _pollTimer = null;
    if (SupabaseConfig.isEnabled && _realtimeChannel != null) {
      SupabaseConfig.client.removeChannel(_realtimeChannel!);
    }
    _realtimeChannel = null;
    _realtimeUid = null;
    _readIds.clear();
    _dismissedIds.clear();
    _lastConvUnread.clear();
    _seenIncomingIds.clear();
    _seenAcceptedIds.clear();
    _initialized = false;
    activeBanner.value = null;
    notifications.value = const [];
  }
}
