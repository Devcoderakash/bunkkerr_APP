import 'package:flutter/foundation.dart';

import '../models/engagement_models.dart';
import 'auth_service.dart';
import 'supabase_config.dart';

/// Server-computed Aura, Campus Titles, Kudos, Streaks, Leaderboards, Daily Drop & Weekly Recap.
class EngagementService {
  const EngagementService();

  static final ValueNotifier<int> _changes = ValueNotifier<int>(0);
  ValueNotifier<int> get changes => _changes;

  // Deterministic in-memory store for offline unit/widget tests.
  static final List<AuraLedgerEntry> _localAura = <AuraLedgerEntry>[];
  static final List<KudosItem> _localKudosReceived = <KudosItem>[];
  static final Map<String, DateTime> _localKudosSentKeys = <String, DateTime>{};
  static int _localKudosSentToday = 0;
  static bool _localShowAura = true;
  static bool _localRecoveryUsedMonth = false;
  static int _localVibeStreak = 0;
  static String? _localDailyDropResponse;
  static bool _localDailyDropAnon = true;
  static final List<DailyDropReply> _localDailyDropReplies = <DailyDropReply>[];

  void reset() {
    _localAura.clear();
    _localKudosReceived.clear();
    _localKudosSentKeys.clear();
    _localKudosSentToday = 0;
    _localShowAura = true;
    _localRecoveryUsedMonth = false;
    _localVibeStreak = 0;
    _localDailyDropResponse = null;
    _localDailyDropAnon = true;
    _localDailyDropReplies.clear();
    _changes.value++;
  }

  int get _tzOffsetMinutes => DateTime.now().timeZoneOffset.inMinutes;

  Future<AuraSummary> getMyAuraSummary() async {
    if (!SupabaseConfig.isEnabled) {
      final total = _localAura.fold<int>(0, (s, e) => s + e.points);
      final counts = <KudosType, int>{};
      for (final k in _localKudosReceived) {
        counts[k.type] = (counts[k.type] ?? 0) + 1;
      }
      return AuraSummary(
        totalAura: total,
        weeklyAura: total,
        showAuraNumber: _localShowAura,
        campusTitle: total >= 50 ? 'Explorer' : 'Backbencher',
        titleEmoji: total >= 50 ? '🧭' : '🎒',
        titleSubtitle: 'Derived from real campus activity',
        recentEntries: List.unmodifiable(_localAura),
        kudosCounts: counts,
      );
    }

    final raw = await SupabaseConfig.client.rpc('get_my_aura_summary');
    return AuraSummary.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<UserAuraKudos> getUserAuraAndKudos(String userId) async {
    if (!SupabaseConfig.isEnabled) {
      final counts = <KudosType, int>{};
      for (final k in _localKudosReceived) {
        counts[k.type] = (counts[k.type] ?? 0) + 1;
      }
      final total = _localAura.fold<int>(0, (s, e) => s + e.points);
      return UserAuraKudos(
        userId: userId,
        showAuraNumber: _localShowAura,
        totalAura: _localShowAura ? total : null,
        campusTitle: total >= 50 ? 'Explorer' : 'Backbencher',
        titleEmoji: total >= 50 ? '🧭' : '🎒',
        titleSubtitle: 'Derived from verified campus interactions',
        kudosCounts: counts,
        recentKudos: List.unmodifiable(_localKudosReceived),
      );
    }

    final raw = await SupabaseConfig.client.rpc(
      'get_user_aura_and_kudos',
      params: {'p_user_id': userId},
    );
    return UserAuraKudos.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<void> setAuraVisibility(bool showAura) async {
    if (!SupabaseConfig.isEnabled) {
      _localShowAura = showAura;
      _changes.value++;
      return;
    }
    await SupabaseConfig.client.rpc(
      'set_aura_visibility',
      params: {'p_show_aura': showAura},
    );
    _changes.value++;
  }

  Future<int> recordVerifiedAuraEvent(
    String actionKey, {
    String? referenceId,
  }) async {
    if (!SupabaseConfig.isEnabled) {
      final pointsMap = <String, int>{
        'daily_vibe': 5,
        'confirmed_meetup': 20,
        'helpful_answer_upvote': 5,
        'verified_event': 15,
        'story_participation': 4,
      };
      final capMap = <String, int>{
        'daily_vibe': 1,
        'confirmed_meetup': 2,
        'helpful_answer_upvote': 3,
        'verified_event': 2,
        'story_participation': 2,
      };
      final pts = pointsMap[actionKey];
      if (pts == null) return 0;
      if (referenceId != null &&
          _localAura.any(
            (e) => e.actionKey == actionKey && e.id.endsWith(':$referenceId'),
          )) {
        return 0;
      }
      final todayCount = _localAura
          .where((e) => e.actionKey == actionKey)
          .length;
      if (todayCount >= (capMap[actionKey] ?? 1)) return 0;
      _localAura.insert(
        0,
        AuraLedgerEntry(
          id: '$actionKey:${referenceId ?? todayCount}',
          actionKey: actionKey,
          points: pts,
          awardedDate: DateTime.now(),
          createdAt: DateTime.now(),
        ),
      );
      if (actionKey == 'daily_vibe' && _localVibeStreak == 0) {
        _localVibeStreak = 1;
      }
      _changes.value++;
      return pts;
    }

    try {
      final raw = await SupabaseConfig.client.rpc(
        'record_verified_aura_event',
        params: {
          'p_action_key': actionKey,
          'p_reference_id': ?referenceId,
        },
      );
      _changes.value++;
      if (raw is Map) {
        return (raw['awarded'] as num?)?.toInt() ?? 0;
      }
      return 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> sendKudos({
    required String receiverId,
    required KudosType type,
    String note = '',
  }) async {
    final cleanNote = note.trim();
    if (cleanNote.length > 160) {
      throw StateError('Kudos note must be at most 160 characters.');
    }

    if (!SupabaseConfig.isEnabled) {
      final myId = AuthService.offlineUser?.id ?? 'dummy-user-001';
      if (receiverId == myId) {
        throw StateError('You cannot send kudos to yourself.');
      }
      if (_localKudosSentToday >= 5) {
        throw StateError('Daily limit reached: up to 5 kudos per day.');
      }
      final dedupKey = '$receiverId:${type.key}';
      final prev = _localKudosSentKeys[dedupKey];
      if (prev != null && DateTime.now().difference(prev).inHours < 24) {
        throw StateError(
          'You already sent ${type.label} kudos to this student today.',
        );
      }
      _localKudosSentToday++;
      _localKudosSentKeys[dedupKey] = DateTime.now();
      _localKudosReceived.insert(
        0,
        KudosItem(
          id: 'kudos-${DateTime.now().microsecondsSinceEpoch}',
          type: type,
          note: cleanNote,
          senderName: AuthService.offlineUser?.name ?? 'Peer',
          senderEmoji: AuthService.offlineUser?.emojiAvatar ?? '✨',
          createdAt: DateTime.now(),
        ),
      );
      _localAura.insert(
        0,
        AuraLedgerEntry(
          id: 'kudos-${_localAura.length}',
          actionKey: 'received_kudos',
          points: 8,
          awardedDate: DateTime.now(),
          createdAt: DateTime.now(),
        ),
      );
      _changes.value++;
      return;
    }

    await SupabaseConfig.client.rpc(
      'send_kudos',
      params: {
        'p_receiver_id': receiverId,
        'p_kudos_type': type.key,
        'p_note': cleanNote,
      },
    );
    _changes.value++;
  }

  Future<StreakSummary> getMyStreaks() async {
    if (!SupabaseConfig.isEnabled) {
      return StreakSummary(
        vibeStreak: _localVibeStreak,
        buddyStreak: _localAura.any((e) => e.actionKey == 'confirmed_meetup')
            ? 1
            : 0,
        crewStreak: 0,
        todayVibeDone: _localVibeStreak > 0,
        canRecoverVibeStreak: !_localRecoveryUsedMonth && _localVibeStreak == 0,
        recoveryUsedThisMonth: _localRecoveryUsedMonth,
      );
    }

    final raw = await SupabaseConfig.client.rpc(
      'get_my_streaks',
      params: {'p_tz_offset_minutes': _tzOffsetMinutes},
    );
    return StreakSummary.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<StreakSummary> recoverVibeStreak() async {
    if (!SupabaseConfig.isEnabled) {
      if (_localRecoveryUsedMonth) {
        throw StateError('Monthly streak recovery already used.');
      }
      _localRecoveryUsedMonth = true;
      _localVibeStreak += 1;
      _changes.value++;
      return getMyStreaks();
    }

    final raw = await SupabaseConfig.client.rpc(
      'recover_vibe_streak',
      params: {'p_tz_offset_minutes': _tzOffsetMinutes},
    );
    _changes.value++;
    return StreakSummary.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<LeaderboardsData> getWeeklyLeaderboards() async {
    if (!SupabaseConfig.isEnabled) {
      final score = _localAura.fold<int>(0, (s, e) => s + e.points);
      final user = AuthService.offlineUser;
      return LeaderboardsData(
        friends: user == null
            ? const []
            : [
                FriendLeaderboardEntry(
                  userId: user.id,
                  name: user.name,
                  handle: user.handle,
                  emojiAvatar: user.emojiAvatar,
                  weeklyScore: score,
                  isSelf: true,
                ),
              ],
        crews: const [],
      );
    }

    final raw = await SupabaseConfig.client.rpc('get_weekly_leaderboards');
    return LeaderboardsData.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<DailyDropState> getTodayDailyDrop() async {
    if (!SupabaseConfig.isEnabled) {
      return DailyDropState(
        promptText: "What's happening on campus right now?",
        responseCount: _localDailyDropReplies.length,
        myResponse: _localDailyDropResponse,
        myIsAnonymous: _localDailyDropAnon,
        recentResponses: List.unmodifiable(_localDailyDropReplies),
      );
    }

    final raw = await SupabaseConfig.client.rpc('get_today_daily_drop');
    return DailyDropState.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<DailyDropState> submitDailyDropResponse(
    String text, {
    bool isAnonymous = true,
  }) async {
    final clean = text.trim();
    if (clean.length < 2 || clean.length > 200) {
      throw StateError('Response must be between 2 and 200 characters.');
    }

    if (!SupabaseConfig.isEnabled) {
      if (_localDailyDropResponse != null) {
        throw StateError('You already shared today\'s Daily Drop.');
      }
      _localDailyDropResponse = clean;
      _localDailyDropAnon = isAnonymous;
      _localDailyDropReplies.insert(
        0,
        DailyDropReply(
          id: 'dd-${DateTime.now().microsecondsSinceEpoch}',
          text: clean,
          isAnonymous: isAnonymous,
          displayName: isAnonymous
              ? 'Anonymous Student'
              : (AuthService.offlineUser?.name ?? 'You'),
          displayEmoji: isAnonymous
              ? '🎭'
              : (AuthService.offlineUser?.emojiAvatar ?? '😎'),
          createdAt: DateTime.now(),
        ),
      );
      _changes.value++;
      return getTodayDailyDrop();
    }

    final raw = await SupabaseConfig.client.rpc(
      'submit_daily_drop_response',
      params: {'p_text': clean, 'p_is_anonymous': isAnonymous},
    );
    _changes.value++;
    return DailyDropState.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<WeeklyRecapData> getWeeklyRecap() async {
    if (!SupabaseConfig.isEnabled) {
      final aura = _localAura.fold<int>(0, (s, e) => s + e.points);
      return WeeklyRecapData(
        weekStart: DateTime.now().subtract(const Duration(days: 6)),
        weekEnd: DateTime.now(),
        storiesPosted: _localAura
            .where((e) => e.actionKey == 'story_participation')
            .length,
        plansJoined: _localAura
            .where((e) => e.actionKey == 'confirmed_meetup')
            .length,
        plansHosted: 0,
        eventsAttended: _localAura
            .where((e) => e.actionKey == 'verified_event')
            .length,
        newConnections: 0,
        kudosReceived: _localKudosReceived.length,
        auraEarned: aura,
        vibeStreak: _localVibeStreak,
        buddyStreak: _localAura.any((e) => e.actionKey == 'confirmed_meetup')
            ? 1
            : 0,
        campusTitle: aura >= 50 ? 'Explorer' : 'Backbencher',
        titleEmoji: aura >= 50 ? '🧭' : '🎒',
      );
    }

    final raw = await SupabaseConfig.client.rpc(
      'get_weekly_recap',
      params: {'p_tz_offset_minutes': _tzOffsetMinutes},
    );
    return WeeklyRecapData.fromJson(Map<String, dynamic>.from(raw as Map));
  }
}
