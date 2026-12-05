import 'package:flutter/foundation.dart';

import '../models/vibe.dart';
import 'auth_service.dart';
import 'block_service.dart';
import 'engagement_service.dart';
import 'supabase_config.dart';

/// Contract for Phase 2 current user vibe status & server-scored Vibe Match suggestions.
abstract interface class VibeService {
  const factory VibeService() = _VibeServiceProxy;

  ValueListenable<int> get changes;

  Future<UserVibe?> getMyVibe();
  Future<UserVibe> setMyVibe(StudentVibeType vibe, {String? note});
  Future<void> clearMyVibe();

  Future<List<VibeMatchSuggestion>> getVibeMatches({
    bool girlsOnly = false,
    int limit = 20,
  });

  void reset();
}

class _VibeServiceProxy implements VibeService {
  const _VibeServiceProxy();

  VibeService get _delegate => SupabaseConfig.isEnabled
      ? const SupabaseVibeService()
      : const _DummyVibeService();

  @override
  ValueListenable<int> get changes => _delegate.changes;

  @override
  Future<UserVibe?> getMyVibe() => _delegate.getMyVibe();

  @override
  Future<UserVibe> setMyVibe(StudentVibeType vibe, {String? note}) =>
      _delegate.setMyVibe(vibe, note: note);

  @override
  Future<void> clearMyVibe() => _delegate.clearMyVibe();

  @override
  Future<List<VibeMatchSuggestion>> getVibeMatches({
    bool girlsOnly = false,
    int limit = 20,
  }) => _delegate.getVibeMatches(girlsOnly: girlsOnly, limit: limit);

  @override
  void reset() => _delegate.reset();
}

/// Offline / test implementation with real-signal semantics (no random fallback users).
class _DummyVibeService implements VibeService {
  const _DummyVibeService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  static UserVibe? _activeVibe;
  static final List<UserVibe> _history = <UserVibe>[];

  @override
  ValueListenable<int> get changes => _revision;

  @override
  Future<UserVibe?> getMyVibe() async {
    return _activeVibe;
  }

  @override
  Future<UserVibe> setMyVibe(StudentVibeType vibe, {String? note}) async {
    final me = AuthService.offlineUser;
    if (me == null) throw StateError('Not authenticated');
    if (!me.isApproved) throw StateError('not_verified');
    final cleanNote = note?.trim();
    if (cleanNote != null && cleanNote.length > 100) {
      throw StateError('invalid_note');
    }
    final next = UserVibe(
      vibe: vibe,
      note: (cleanNote != null && cleanNote.isNotEmpty) ? cleanNote : null,
      updatedAt: DateTime.now(),
    );
    _activeVibe = next;
    _history.insert(0, next);
    _revision.value++;
    await const EngagementService().recordVerifiedAuraEvent('daily_vibe');
    return next;
  }

  @override
  Future<void> clearMyVibe() async {
    _activeVibe = null;
    _revision.value++;
  }

  @override
  Future<List<VibeMatchSuggestion>> getVibeMatches({
    bool girlsOnly = false,
    int limit = 20,
  }) async {
    // Never invent random fallback users when no real peer signals exist.
    return const [];
  }

  @override
  void reset() {
    _activeVibe = null;
    _history.clear();
    _revision.value++;
  }
}

/// Live Supabase Postgres service for `user_vibes`, `vibe_history`, and `get_vibe_matches`.
class SupabaseVibeService implements VibeService {
  const SupabaseVibeService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  static UserVibe? _cachedVibe;

  static void resetCache() {
    _cachedVibe = null;
    _revision.value++;
  }

  @override
  ValueListenable<int> get changes => _revision;

  @override
  Future<UserVibe?> getMyVibe() async {
    final res = await SupabaseConfig.client.rpc('get_my_vibe');
    if (res is! List || res.isEmpty || res.first is! Map) {
      _cachedVibe = null;
      return null;
    }
    final row = Map<String, dynamic>.from(res.first as Map);
    final vibe = StudentVibeType.tryParse(row['vibe_key']?.toString());
    if (vibe == null) {
      _cachedVibe = null;
      return null;
    }
    _cachedVibe = UserVibe(
      vibe: vibe,
      note: row['note']?.toString(),
      updatedAt:
          DateTime.tryParse(row['updated_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
    return _cachedVibe;
  }

  @override
  Future<UserVibe> setMyVibe(StudentVibeType vibe, {String? note}) async {
    final clean = note?.trim();
    final res = await SupabaseConfig.client.rpc(
      'set_my_vibe',
      params: <String, dynamic>{
        'p_vibe_key': vibe.dbKey,
        'p_note': (clean != null && clean.isNotEmpty) ? clean : null,
      },
    );
    final row = res is List && res.isNotEmpty && res.first is Map
        ? Map<String, dynamic>.from(res.first as Map)
        : <String, dynamic>{};
    _cachedVibe = UserVibe(
      vibe: vibe,
      note: row['note']?.toString(),
      updatedAt:
          DateTime.tryParse(row['updated_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
    _revision.value++;
    await const EngagementService().recordVerifiedAuraEvent('daily_vibe');
    return _cachedVibe!;
  }

  @override
  Future<void> clearMyVibe() async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return;
    await SupabaseConfig.client
        .from('user_vibes')
        .delete()
        .eq('user_id', uid);
    _cachedVibe = null;
    _revision.value++;
  }

  @override
  Future<List<VibeMatchSuggestion>> getVibeMatches({
    bool girlsOnly = false,
    int limit = 20,
  }) async {
    await SupabaseBlockService.ensureSynced();
    final res = await SupabaseConfig.client.rpc(
      'get_vibe_matches',
      params: <String, dynamic>{'p_girls_only': girlsOnly, 'p_limit': limit},
    );
    if (res is! List) return const [];
    final blocked = const BlockService();

    final list = <VibeMatchSuggestion>[];
    for (final raw in res) {
      if (raw is! Map) continue;
      final m = Map<String, dynamic>.from(raw);
      final id = m['id']?.toString() ?? '';
      if (id.isEmpty || blocked.isBlocked(id)) continue;

      final interests = m['shared_interests'] is List
          ? (m['shared_interests'] as List).map((e) => e.toString()).toList()
          : const <String>[];
      final reasons = m['match_reasons'] is List
          ? (m['match_reasons'] as List).map((e) => e.toString()).toList()
          : const <String>[];
      if (reasons.isEmpty) continue;

      list.add(
        VibeMatchSuggestion(
          id: id,
          handle: m['handle']?.toString(),
          name: m['name']?.toString() ?? 'Student',
          emojiAvatar: m['emoji_avatar']?.toString() ?? '🪩',
          avatarUrl: m['avatar_url']?.toString(),
          college: m['college']?.toString() ?? 'Campus',
          year: m['year']?.toString() ?? '1st',
          branch: m['branch']?.toString(),
          isVerified: m['is_verified'] == true,
          currentVibe: StudentVibeType.tryParse(m['current_vibe']?.toString()),
          vibeNote: m['vibe_note']?.toString(),
          mutualCount: (m['mutual_count'] as num?)?.toInt() ?? 0,
          sharedInterests: interests,
          matchReasons: reasons,
          matchScore: (m['match_score'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    return list;
  }

  @override
  void reset() {
    resetCache();
  }
}
