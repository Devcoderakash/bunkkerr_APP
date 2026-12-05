import 'package:flutter/foundation.dart';

import '../models/safety_models.dart';
import 'auth_service.dart';
import 'supabase_config.dart';

/// Safe Walk, SOS emergency trusted-contact workflows, push token & preference management.
class SafetyService {
  const SafetyService();

  static final ValueNotifier<int> _changes = ValueNotifier<int>(0);
  ValueNotifier<int> get changes => _changes;

  // Deterministic offline state for tests.
  static final List<SafeWalkSession> _localWalks = <SafeWalkSession>[];
  static final List<SosTrustedContact> _localContacts = <SosTrustedContact>[];
  static final List<SosAlertRecord> _localAlerts = <SosAlertRecord>[];
  static NotificationPreferences _localPrefs = const NotificationPreferences();
  static String? _localPushToken;

  void reset() {
    _localWalks.clear();
    _localContacts.clear();
    _localAlerts.clear();
    _localPrefs = const NotificationPreferences();
    _localPushToken = null;
    _changes.value++;
  }

  Future<SafeWalkState> getSafeWalkState() async {
    if (!SupabaseConfig.isEnabled) {
      return SafeWalkState(
        myWalks: List.unmodifiable(_localWalks),
        watchingWalks: const [],
      );
    }

    final raw = await SupabaseConfig.client.rpc('get_safe_walk_state');
    final map = Map<String, dynamic>.from(raw as Map);
    final myWalks = (map['my_walks'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SafeWalkSession.fromJson)
        .toList();
    final watching = (map['watching_walks'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((e) => SafeWalkSession.fromJson(e, isIncomingWatch: true))
        .toList();
    return SafeWalkState(myWalks: myWalks, watchingWalks: watching);
  }

  Future<void> startSafeWalk({
    required String trustedBuddyId,
    required String trustedBuddyName,
    required String destination,
    required int etaMinutes,
  }) async {
    final cleanDest = destination.trim();
    if (cleanDest.length < 2 || cleanDest.length > 140) {
      throw StateError('Destination must be 2–140 characters.');
    }
    if (etaMinutes < 5 || etaMinutes > 180) {
      throw StateError('ETA must be between 5 and 180 minutes.');
    }

    if (!SupabaseConfig.isEnabled) {
      if (_localWalks.any((w) => w.status == SafeWalkStatus.active)) {
        throw StateError('You already have an active Safe Walk.');
      }
      _localWalks.insert(
        0,
        SafeWalkSession(
          id: 'walk-${DateTime.now().microsecondsSinceEpoch}',
          walkerId: AuthService.offlineUser?.id ?? 'dummy-user-001',
          trustedBuddyId: trustedBuddyId,
          peerName: trustedBuddyName,
          peerEmoji: '🛡️',
          destination: cleanDest,
          expectedArrivalAt: DateTime.now().add(Duration(minutes: etaMinutes)),
          status: SafeWalkStatus.active,
          createdAt: DateTime.now(),
        ),
      );
      _changes.value++;
      return;
    }

    await SupabaseConfig.client.rpc(
      'start_safe_walk',
      params: {
        'p_trusted_buddy_id': trustedBuddyId,
        'p_destination': cleanDest,
        'p_eta_minutes': etaMinutes,
      },
    );
    _changes.value++;
  }

  Future<void> completeSafeWalk(String walkId, String action) async {
    if (!SupabaseConfig.isEnabled) {
      final idx = _localWalks.indexWhere((w) => w.id == walkId);
      if (idx == -1) return;
      final existing = _localWalks[idx];
      final nextStatus = switch (action) {
        'arrived' => SafeWalkStatus.arrived,
        'cancelled' => SafeWalkStatus.cancelled,
        'trigger_missed' => SafeWalkStatus.missedAlertSent,
        _ => existing.status,
      };
      if (action == 'trigger_missed' && existing.alertSentAt != null) {
        return; // Prevent duplicate alert
      }
      _localWalks[idx] = SafeWalkSession(
        id: existing.id,
        walkerId: existing.walkerId,
        trustedBuddyId: existing.trustedBuddyId,
        peerName: existing.peerName,
        peerEmoji: existing.peerEmoji,
        destination: existing.destination,
        expectedArrivalAt: existing.expectedArrivalAt,
        status: nextStatus,
        alertSentAt: action == 'trigger_missed'
            ? DateTime.now()
            : existing.alertSentAt,
        completedAt: DateTime.now(),
        createdAt: existing.createdAt,
      );
      _changes.value++;
      return;
    }

    await SupabaseConfig.client.rpc(
      'complete_safe_walk',
      params: {'p_walk_id': walkId, 'p_action': action},
    );
    _changes.value++;
  }

  Future<SosState> getSosState() async {
    if (!SupabaseConfig.isEnabled) {
      return SosState(
        contacts: List.unmodifiable(_localContacts),
        myAlerts: List.unmodifiable(_localAlerts),
        peerAlerts: const [],
      );
    }

    final raw = await SupabaseConfig.client.rpc('get_sos_state');
    final map = Map<String, dynamic>.from(raw as Map);
    return SosState(
      contacts: (map['contacts'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SosTrustedContact.fromJson)
          .toList(),
      myAlerts: (map['my_alerts'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SosAlertRecord.fromJson)
          .toList(),
      peerAlerts: (map['peer_alerts'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SosAlertRecord.fromJson)
          .toList(),
    );
  }

  Future<void> upsertTrustedContact({
    required String name,
    String? phone,
    String? contactUserId,
  }) async {
    final cleanName = name.trim();
    if (cleanName.length < 2) {
      throw StateError('Please enter a valid contact name.');
    }

    if (!SupabaseConfig.isEnabled) {
      if (_localContacts.length >= 5) {
        throw StateError('You can save up to 5 trusted contacts.');
      }
      _localContacts.insert(
        0,
        SosTrustedContact(
          id: 'sos-contact-${DateTime.now().microsecondsSinceEpoch}',
          contactUserId: contactUserId,
          contactName: cleanName,
          contactPhone: phone?.trim(),
          createdAt: DateTime.now(),
        ),
      );
      _changes.value++;
      return;
    }

    final cleanPhone = phone?.trim();
    await SupabaseConfig.client.rpc(
      'upsert_sos_trusted_contact',
      params: {
        'p_contact_name': cleanName,
        if (cleanPhone != null && cleanPhone.isNotEmpty)
          'p_contact_phone': cleanPhone,
        'p_contact_user_id': ?contactUserId,
      },
    );
    _changes.value++;
  }

  Future<void> removeTrustedContact(String contactId) async {
    if (!SupabaseConfig.isEnabled) {
      _localContacts.removeWhere((c) => c.id == contactId);
      _changes.value++;
      return;
    }

    await SupabaseConfig.client.rpc(
      'remove_sos_trusted_contact',
      params: {'p_contact_id': contactId},
    );
    _changes.value++;
  }

  Future<String> triggerSosAlert({
    required bool shareLocation,
    double? latitude,
    double? longitude,
    String note = '',
  }) async {
    if (!SupabaseConfig.isEnabled) {
      if (_localContacts.isEmpty) {
        throw StateError('Add at least one trusted contact before using SOS.');
      }
      final id = 'sos-${DateTime.now().microsecondsSinceEpoch}';
      _localAlerts.insert(
        0,
        SosAlertRecord(
          id: id,
          userId: AuthService.offlineUser?.id ?? 'dummy-user-001',
          status: 'active',
          shareLocation: shareLocation,
          latitude: shareLocation ? latitude : null,
          longitude: shareLocation ? longitude : null,
          note: note.trim(),
          triggeredAt: DateTime.now(),
        ),
      );
      _changes.value++;
      return id;
    }

    final raw = await SupabaseConfig.client.rpc(
      'trigger_sos_alert',
      params: {
        'p_share_location': shareLocation,
        if (shareLocation && latitude != null) 'p_lat': latitude,
        if (shareLocation && longitude != null) 'p_lng': longitude,
        'p_note': note.trim(),
      },
    );
    _changes.value++;
    return (raw as Map)['id'].toString();
  }

  Future<void> resolveSosAlert(String alertId, {String status = 'resolved'}) async {
    if (!SupabaseConfig.isEnabled) {
      final idx = _localAlerts.indexWhere((a) => a.id == alertId);
      if (idx != -1) {
        final existing = _localAlerts[idx];
        _localAlerts[idx] = SosAlertRecord(
          id: existing.id,
          userId: existing.userId,
          status: status,
          shareLocation: existing.shareLocation,
          latitude: existing.latitude,
          longitude: existing.longitude,
          note: existing.note,
          triggeredAt: existing.triggeredAt,
          resolvedAt: DateTime.now(),
        );
      }
      _changes.value++;
      return;
    }

    await SupabaseConfig.client.rpc(
      'resolve_sos_alert',
      params: {'p_alert_id': alertId, 'p_status': status},
    );
    _changes.value++;
  }

  Future<NotificationPreferences> getNotificationPreferences() async {
    if (!SupabaseConfig.isEnabled) return _localPrefs;
    final raw = await SupabaseConfig.client.rpc('get_notification_preferences');
    return NotificationPreferences.fromJson(
      Map<String, dynamic>.from(raw as Map),
    );
  }

  Future<NotificationPreferences> updateNotificationPreferences(
    NotificationPreferences prefs,
  ) async {
    if (!SupabaseConfig.isEnabled) {
      _localPrefs = prefs;
      _changes.value++;
      return _localPrefs;
    }
    final raw = await SupabaseConfig.client.rpc(
      'update_notification_preferences',
      params: {'p_prefs': prefs.toJson()},
    );
    _changes.value++;
    return NotificationPreferences.fromJson(
      Map<String, dynamic>.from(raw as Map),
    );
  }

  Future<void> registerPushToken(
    String token, {
    String platform = 'android',
  }) async {
    final clean = token.trim();
    if (clean.length < 16) {
      throw StateError('Invalid push registration token.');
    }
    if (!SupabaseConfig.isEnabled) {
      _localPushToken = clean;
      return;
    }
    await SupabaseConfig.client.rpc(
      'register_push_token',
      params: {'p_token': clean, 'p_platform': platform},
    );
  }

  Future<void> unregisterCurrentPushToken() async {
    final token = _localPushToken;
    _localPushToken = null;
    if (!SupabaseConfig.isEnabled || token == null) return;
    await SupabaseConfig.client.rpc(
      'unregister_push_token',
      params: {'p_token': token},
    );
  }
}
