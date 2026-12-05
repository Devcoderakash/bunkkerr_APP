import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'block_service.dart';
import 'match_service.dart';
import 'supabase_config.dart';

/// Follow relationship state between the signed-in student and another user.
enum FollowState {
  self,
  none,
  requested,
  following;

  static FollowState parse(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'self' => FollowState.self,
      'requested' || 'pending' => FollowState.requested,
      'following' || 'accepted' => FollowState.following,
      _ => FollowState.none,
    };
  }
}

/// Live result from `check_handle_available`.
class HandleCheckResult {
  const HandleCheckResult({
    required this.available,
    required this.normalized,
    this.reason,
  });

  final bool available;
  final String normalized;
  final String? reason;
}

/// Compact student profile row returned by search, followers, following, or requests.
class SocialUserSummary {
  const SocialUserSummary({
    required this.id,
    required this.name,
    required this.handle,
    required this.emojiAvatar,
    required this.college,
    required this.year,
    required this.isVerified,
    required this.followState,
    this.avatarUrl,
    this.branch,
    this.followsMe = false,
    this.mutualCount = 0,
    this.isSenior = false,
    this.timestamp,
  });

  final String id;
  final String name;
  final String? handle;
  final String emojiAvatar;
  final String? avatarUrl;
  final String college;
  final String year;
  final String? branch;
  final bool isVerified;
  final FollowState followState;
  final bool followsMe;
  final int mutualCount;
  final bool isSenior;
  final DateTime? timestamp;

  SocialUserSummary copyWith({FollowState? followState}) {
    return SocialUserSummary(
      id: id,
      name: name,
      handle: handle,
      emojiAvatar: emojiAvatar,
      avatarUrl: avatarUrl,
      college: college,
      year: year,
      branch: branch,
      isVerified: isVerified,
      followState: followState ?? this.followState,
      followsMe: followsMe,
      mutualCount: mutualCount,
      isSenior: isSenior,
      timestamp: timestamp,
    );
  }
}

/// Full public profile returned by `get_public_profile`.
class PublicProfileData {
  const PublicProfileData({
    required this.id,
    required this.name,
    required this.handle,
    required this.emojiAvatar,
    required this.college,
    required this.year,
    required this.bio,
    required this.interests,
    required this.isVerified,
    required this.followersCount,
    required this.followingCount,
    required this.myFollowState,
    required this.followsMe,
    required this.isBuddy,
    required this.mutualFollowers,
    this.avatarUrl,
    this.branch,
    this.auraTitlePlaceholder = 'Campus Explorer (Preview)',
    this.storyHighlightPlaceholder = 'Story highlights • Coming in Phase 2',
  });

  final String id;
  final String name;
  final String? handle;
  final String emojiAvatar;
  final String? avatarUrl;
  final String college;
  final String year;
  final String? branch;
  final String bio;
  final List<String> interests;
  final bool isVerified;
  final int followersCount;
  final int followingCount;
  final FollowState myFollowState;
  final bool followsMe;
  final bool isBuddy;
  final List<SocialUserSummary> mutualFollowers;
  final String auraTitlePlaceholder;
  final String storyHighlightPlaceholder;
}

/// Contract for Phase 1 Social Foundation operations (handles, search, follows).
abstract interface class SocialService {
  const factory SocialService() = _SocialServiceProxy;

  ValueListenable<int> get changes;

  Future<HandleCheckResult> checkHandleAvailable(String handle);
  Future<List<String>> suggestHandles({String? nameSeed});
  Future<String> setHandle(String handle);
  Future<bool> setFollowApproval(bool required);
  Future<List<SocialUserSummary>> searchUsers(
    String query, {
    String category = 'all',
  });
  Future<PublicProfileData?> getPublicProfile(String userId);
  Future<FollowState> followUser(String userId);
  Future<void> unfollowUser(String userId);
  Future<void> cancelFollowRequest(String userId);
  Future<List<SocialUserSummary>> getIncomingFollowRequests();
  Future<List<SocialUserSummary>> getOutgoingFollowRequests();
  Future<FollowState> respondFollowRequest(
    String userId, {
    required bool accept,
  });
  Future<void> removeFollower(String userId);
  Future<List<SocialUserSummary>> getFollowers(
    String userId, {
    DateTime? cursor,
  });
  Future<List<SocialUserSummary>> getFollowing(
    String userId, {
    DateTime? cursor,
  });
  Future<void> reportUser(String userId, String reason);
  void reset();

  static const Set<String> reservedHandles = {
    'admin',
    'admins',
    'administrator',
    'bunkkerrs',
    'bunkkerr',
    'support',
    'help',
    'official',
    'moderator',
    'moderators',
    'mod',
    'staff',
    'team',
    'null',
    'undefined',
    'system',
    'root',
    'owner',
    'verified',
    'security',
    'privacy',
    'terms',
    'about',
    'api',
    'auth',
    'login',
    'signup',
    'search',
    'settings',
    'profile',
    'profiles',
    'anonymous',
    'anon',
    'everyone',
    'here',
    'me',
    'you',
    'test',
  };

  /// Normalizes `@handle` to lowercase without leading `@`.
  static String normalizeHandle(String raw) =>
      raw.trim().replaceFirst(RegExp(r'^@+'), '').toLowerCase();

  /// Client-side precheck matching Postgres `_validate_handle_code`.
  static String? validateHandleFormat(String raw) {
    final norm = normalizeHandle(raw);
    if (norm.length < 3 || norm.length > 20) return 'handle_invalid';
    if (!RegExp(r'^[a-z0-9][a-z0-9._]*[a-z0-9]$').hasMatch(norm) ||
        norm.contains('..')) {
      return 'handle_invalid';
    }
    if (reservedHandles.contains(norm)) return 'handle_invalid';
    return null;
  }
}

class _SocialServiceProxy implements SocialService {
  const _SocialServiceProxy();

  SocialService get _delegate => SupabaseConfig.isEnabled
      ? const SupabaseSocialService()
      : const _DummySocialService();

  @override
  ValueListenable<int> get changes => _delegate.changes;

  @override
  Future<HandleCheckResult> checkHandleAvailable(String handle) =>
      _delegate.checkHandleAvailable(handle);

  @override
  Future<List<String>> suggestHandles({String? nameSeed}) =>
      _delegate.suggestHandles(nameSeed: nameSeed);

  @override
  Future<String> setHandle(String handle) => _delegate.setHandle(handle);

  @override
  Future<bool> setFollowApproval(bool required) =>
      _delegate.setFollowApproval(required);

  @override
  Future<List<SocialUserSummary>> searchUsers(
    String query, {
    String category = 'all',
  }) => _delegate.searchUsers(query, category: category);

  @override
  Future<PublicProfileData?> getPublicProfile(String userId) =>
      _delegate.getPublicProfile(userId);

  @override
  Future<FollowState> followUser(String userId) => _delegate.followUser(userId);

  @override
  Future<void> unfollowUser(String userId) => _delegate.unfollowUser(userId);

  @override
  Future<void> cancelFollowRequest(String userId) =>
      _delegate.cancelFollowRequest(userId);

  @override
  Future<List<SocialUserSummary>> getIncomingFollowRequests() =>
      _delegate.getIncomingFollowRequests();

  @override
  Future<List<SocialUserSummary>> getOutgoingFollowRequests() =>
      _delegate.getOutgoingFollowRequests();

  @override
  Future<FollowState> respondFollowRequest(
    String userId, {
    required bool accept,
  }) => _delegate.respondFollowRequest(userId, accept: accept);

  @override
  Future<void> removeFollower(String userId) =>
      _delegate.removeFollower(userId);

  @override
  Future<List<SocialUserSummary>> getFollowers(
    String userId, {
    DateTime? cursor,
  }) => _delegate.getFollowers(userId, cursor: cursor);

  @override
  Future<List<SocialUserSummary>> getFollowing(
    String userId, {
    DateTime? cursor,
  }) => _delegate.getFollowing(userId, cursor: cursor);

  @override
  Future<void> reportUser(String userId, String reason) =>
      _delegate.reportUser(userId, reason);

  @override
  void reset() => _delegate.reset();
}

class _DummySocialService implements SocialService {
  const _DummySocialService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  static final Map<String, String> _handlesByUser = <String, String>{};
  static final Map<String, DateTime> _handleChangedAt = <String, DateTime>{};
  static final Map<String, FollowState> _outgoing = <String, FollowState>{
    'st-01': FollowState.following,
  };
  static final Map<String, FollowState> _incoming = <String, FollowState>{
    'st-02': FollowState.requested,
  };
  static final Map<String, DateTime> _declinedAt = <String, DateTime>{};
  static bool _requireFollowApproval = true;

  @override
  ValueListenable<int> get changes => _revision;

  @override
  Future<HandleCheckResult> checkHandleAvailable(String handle) async {
    await Future.delayed(const Duration(milliseconds: 120));
    final norm = SocialService.validateHandleFormat(handle) == null
        ? SocialService.normalizeHandle(handle)
        : SocialService.normalizeHandle(handle);
    final err = SocialService.validateHandleFormat(handle);
    if (err != null) {
      return HandleCheckResult(available: false, normalized: norm, reason: err);
    }
    final uid = 'local-user';
    final taken = _handlesByUser.entries.any(
      (e) => e.key != uid && e.value == norm,
    );
    if (taken || norm == 'taken.user') {
      return HandleCheckResult(
        available: false,
        normalized: norm,
        reason: 'handle_taken',
      );
    }
    return HandleCheckResult(available: true, normalized: norm);
  }

  @override
  Future<List<String>> suggestHandles({String? nameSeed}) async {
    final clean = (nameSeed ?? 'bunkker')
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .trim();
    final parts = clean
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    final first = parts.isNotEmpty ? parts.first : 'bunkker';
    final base = first.length < 3 ? first.padRight(3, 'x') : first;
    return [
      if (parts.length >= 2) '$base.${parts[1]}',
      '${base}_01',
      '$base.campus',
    ].where((s) => SocialService.validateHandleFormat(s) == null).take(3).toList();
  }

  @override
  Future<String> setHandle(String handle) async {
    final check = await checkHandleAvailable(handle);
    if (!check.available) {
      throw PostgrestException(message: check.reason ?? 'handle_invalid');
    }
    final uid = 'local-user';
    final prev = _handlesByUser[uid];
    final prevAt = _handleChangedAt[uid];
    if (prev != null &&
        prev != check.normalized &&
        prevAt != null &&
        prevAt.isAfter(DateTime.now().subtract(const Duration(days: 14)))) {
      throw const PostgrestException(message: 'handle_cooldown');
    }
    _handlesByUser[uid] = check.normalized;
    _handleChangedAt[uid] = DateTime.now();
    _revision.value++;
    return check.normalized;
  }

  @override
  Future<bool> setFollowApproval(bool required) async {
    await Future.delayed(const Duration(milliseconds: 120));
    _requireFollowApproval = required;
    _revision.value++;
    return required;
  }

  SocialUserSummary _toSummary(String studentId, {FollowState? override}) {
    final student = MatchService.dummyStudents.firstWhere(
      (s) => s.id == studentId,
      orElse: () => MatchService.dummyStudents.first,
    );
    final handleSlug = student.name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '.')
        .replaceAll(RegExp(r'^\.+|\.+$'), '');
    return SocialUserSummary(
      id: student.id,
      name: student.name,
      handle: handleSlug.isEmpty ? 'campus.peer' : handleSlug,
      emojiAvatar: student.emojiAvatar,
      college: student.college,
      year: student.year,
      branch: 'CSE',
      isVerified: student.isVerified,
      followState: override ?? _outgoing[student.id] ?? FollowState.none,
      followsMe: _incoming[student.id] == FollowState.following,
      mutualCount: student.id == 'st-01' ? 1 : 0,
      isSenior: student.year == '3rd' || student.year == '4th',
      timestamp: DateTime.now(),
    );
  }

  @override
  Future<List<SocialUserSummary>> searchUsers(
    String query, {
    String category = 'all',
  }) async {
    await Future.delayed(const Duration(milliseconds: 180));
    final q = SocialService.normalizeHandle(query);
    if (q.isEmpty && category != 'seniors') return const [];
    final blocked = const BlockService();
    return MatchService.dummyStudents
        .where((s) => s.isVerified && !blocked.isBlocked(s.id))
        .map((s) => _toSummary(s.id))
        .where((u) {
          if (category == 'seniors' && !u.isSenior) return false;
          if (q.isEmpty) return true;
          if (category == 'handles') {
            return (u.handle ?? '').toLowerCase().contains(q);
          }
          if (category == 'names') {
            return u.name.toLowerCase().contains(q);
          }
          return u.name.toLowerCase().contains(q) ||
              (u.handle ?? '').toLowerCase().contains(q) ||
              u.college.toLowerCase().contains(q);
        })
        .toList();
  }

  @override
  Future<PublicProfileData?> getPublicProfile(String userId) async {
    await Future.delayed(const Duration(milliseconds: 140));
    final blocked = const BlockService();
    if (blocked.isBlocked(userId)) return null;

    final uid = 'local-user';
    if (userId == uid) {
      final followers = _incoming.values
          .where((v) => v == FollowState.following)
          .length;
      final following = _outgoing.values
          .where((v) => v == FollowState.following)
          .length;
      return PublicProfileData(
        id: uid,
        name: 'Student',
        handle: _handlesByUser[uid],
        emojiAvatar: '🪩',
        college: 'Campus',
        year: '2nd',
        bio: '',
        interests: const [],
        isVerified: true,
        followersCount: followers,
        followingCount: following,
        myFollowState: FollowState.self,
        followsMe: false,
        isBuddy: false,
        mutualFollowers: const [],
      );
    }

    final student = MatchService.dummyStudents.firstWhere(
      (s) => s.id == userId,
      orElse: () => MatchService.dummyStudents.first,
    );
    final summary = _toSummary(student.id);
    return PublicProfileData(
      id: student.id,
      name: student.name,
      handle: summary.handle,
      emojiAvatar: student.emojiAvatar,
      college: student.college,
      year: student.year,
      branch: summary.branch,
      bio: student.bio,
      interests: student.mutualInterests,
      isVerified: student.isVerified,
      followersCount: _incoming[student.id] == FollowState.following ? 1 : 0,
      followingCount: _outgoing[student.id] == FollowState.following ? 1 : 0,
      myFollowState: _outgoing[student.id] ?? FollowState.none,
      followsMe: _incoming[student.id] == FollowState.following,
      isBuddy: const MatchService().requestStatus(student.id) ==
          BuddyRequestStatus.accepted,
      mutualFollowers: const [],
    );
  }

  @override
  Future<FollowState> followUser(String userId) async {
    await Future.delayed(const Duration(milliseconds: 140));
    final declined = _declinedAt[userId];
    if (declined != null &&
        declined.isAfter(DateTime.now().subtract(const Duration(days: 7)))) {
      throw const PostgrestException(message: 'request_cooldown');
    }
    final next = _requireFollowApproval
        ? FollowState.requested
        : FollowState.following;
    _outgoing[userId] = next;
    _revision.value++;
    return next;
  }

  @override
  Future<void> unfollowUser(String userId) async {
    await Future.delayed(const Duration(milliseconds: 120));
    _outgoing.remove(userId);
    _revision.value++;
  }

  @override
  Future<void> cancelFollowRequest(String userId) async {
    await Future.delayed(const Duration(milliseconds: 120));
    if (_outgoing[userId] == FollowState.requested) {
      _outgoing.remove(userId);
      _revision.value++;
    }
  }

  @override
  Future<List<SocialUserSummary>> getIncomingFollowRequests() async {
    final blocked = const BlockService();
    return _incoming.entries
        .where((e) => e.value == FollowState.requested && !blocked.isBlocked(e.key))
        .map((e) => _toSummary(e.key, override: FollowState.none))
        .toList();
  }

  @override
  Future<List<SocialUserSummary>> getOutgoingFollowRequests() async {
    final blocked = const BlockService();
    return _outgoing.entries
        .where((e) => e.value == FollowState.requested && !blocked.isBlocked(e.key))
        .map((e) => _toSummary(e.key, override: FollowState.requested))
        .toList();
  }

  @override
  Future<FollowState> respondFollowRequest(
    String userId, {
    required bool accept,
  }) async {
    await Future.delayed(const Duration(milliseconds: 120));
    if (accept) {
      _incoming[userId] = FollowState.following;
      _revision.value++;
      return FollowState.following;
    } else {
      _incoming.remove(userId);
      _declinedAt[userId] = DateTime.now();
      _revision.value++;
      return FollowState.none;
    }
  }

  @override
  Future<void> removeFollower(String userId) async {
    await Future.delayed(const Duration(milliseconds: 120));
    _incoming.remove(userId);
    _revision.value++;
  }

  @override
  Future<List<SocialUserSummary>> getFollowers(
    String userId, {
    DateTime? cursor,
  }) async {
    final blocked = const BlockService();
    return _incoming.entries
        .where((e) => e.value == FollowState.following && !blocked.isBlocked(e.key))
        .map((e) => _toSummary(e.key))
        .toList();
  }

  @override
  Future<List<SocialUserSummary>> getFollowing(
    String userId, {
    DateTime? cursor,
  }) async {
    final blocked = const BlockService();
    return _outgoing.entries
        .where((e) => e.value == FollowState.following && !blocked.isBlocked(e.key))
        .map((e) => _toSummary(e.key, override: FollowState.following))
        .toList();
  }

  @override
  Future<void> reportUser(String userId, String reason) async {
    await Future.delayed(const Duration(milliseconds: 150));
  }

  @override
  void reset() {
    _handlesByUser.clear();
    _handleChangedAt.clear();
    _outgoing
      ..clear()
      ..['st-01'] = FollowState.following;
    _incoming
      ..clear()
      ..['st-02'] = FollowState.requested;
    _declinedAt.clear();
    _requireFollowApproval = true;
    _revision.value++;
  }
}

/// Live Supabase Social Service backed by Phase 1 SECURITY DEFINER RPCs.
class SupabaseSocialService implements SocialService {
  const SupabaseSocialService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);

  static void notifyChanged() {
    _revision.value++;
  }

  @override
  ValueListenable<int> get changes => _revision;

  @override
  Future<HandleCheckResult> checkHandleAvailable(String handle) async {
    final res = await SupabaseConfig.client.rpc(
      'check_handle_available',
      params: <String, dynamic>{'p_handle': handle},
    );
    if (res is List && res.isNotEmpty && res.first is Map) {
      final row = Map<String, dynamic>.from(res.first as Map);
      return HandleCheckResult(
        available: row['available'] == true,
        normalized: row['normalized']?.toString() ?? '',
        reason: row['reason']?.toString(),
      );
    }
    return const HandleCheckResult(
      available: false,
      normalized: '',
      reason: 'handle_invalid',
    );
  }

  @override
  Future<List<String>> suggestHandles({String? nameSeed}) async {
    final res = await SupabaseConfig.client.rpc('suggest_handles');
    if (res is List) {
      return res.map((e) => e.toString()).toList();
    }
    return const [];
  }

  @override
  Future<String> setHandle(String handle) async {
    final res = await SupabaseConfig.client.rpc(
      'set_handle',
      params: <String, dynamic>{'p_handle': handle},
    );
    _revision.value++;
    return res.toString();
  }

  @override
  Future<bool> setFollowApproval(bool required) async {
    final res = await SupabaseConfig.client.rpc(
      'set_follow_approval',
      params: <String, dynamic>{'p_required': required},
    );
    _revision.value++;
    return res == true;
  }

  SocialUserSummary _summaryFromMap(
    Map<String, dynamic> row, {
    String? idKey,
    FollowState? forcedState,
  }) {
    final id = (row[idKey ?? 'id'] ?? '').toString();
    return SocialUserSummary(
      id: id,
      name: row['name']?.toString() ?? 'Student',
      handle: row['handle']?.toString(),
      emojiAvatar: row['emoji_avatar']?.toString() ?? '🪩',
      avatarUrl: row['avatar_url']?.toString(),
      college: row['college']?.toString() ?? 'Campus',
      year: row['year']?.toString() ?? '1st',
      branch: row['branch']?.toString(),
      isVerified: row['is_verified'] == true,
      followState:
          forcedState ??
          FollowState.parse(
            (row['follow_state'] ?? row['my_follow_state'])?.toString(),
          ),
      followsMe: row['follows_me'] == true,
      mutualCount: (row['mutual_count'] as num?)?.toInt() ?? 0,
      isSenior: row['is_senior'] == true,
      timestamp: DateTime.tryParse(
        (row['created_at'] ?? row['followed_at'] ?? '')?.toString() ?? '',
      )?.toLocal(),
    );
  }

  @override
  Future<List<SocialUserSummary>> searchUsers(
    String query, {
    String category = 'all',
  }) async {
    final res = await SupabaseConfig.client.rpc(
      'search_users_v2',
      params: <String, dynamic>{
        'p_query': query,
        'p_category': category,
      },
    );
    if (res is! List) return const [];
    return res
        .whereType<Map>()
        .map((r) => _summaryFromMap(Map<String, dynamic>.from(r)))
        .toList();
  }

  @override
  Future<PublicProfileData?> getPublicProfile(String userId) async {
    final res = await SupabaseConfig.client.rpc(
      'get_public_profile',
      params: <String, dynamic>{'p_id': userId},
    );
    if (res is! List || res.isEmpty || res.first is! Map) return null;
    final row = Map<String, dynamic>.from(res.first as Map);
    final rawMutual = row['mutual_followers'];
    final mutualList = <SocialUserSummary>[];
    if (rawMutual is List) {
      for (final item in rawMutual) {
        if (item is Map) {
          final m = Map<String, dynamic>.from(item);
          mutualList.add(
            SocialUserSummary(
              id: m['id']?.toString() ?? '',
              name: m['name']?.toString() ?? 'Student',
              handle: m['handle']?.toString(),
              emojiAvatar: m['emoji_avatar']?.toString() ?? '🪩',
              avatarUrl: m['avatar_url']?.toString(),
              college: row['college']?.toString() ?? '',
              year: '1st',
              isVerified: true,
              followState: FollowState.following,
            ),
          );
        }
      }
    }
    final rawInterests = row['interests'];
    final interests = rawInterests is List
        ? rawInterests.map((e) => e.toString()).toList()
        : const <String>[];

    return PublicProfileData(
      id: row['id']?.toString() ?? userId,
      name: row['name']?.toString() ?? 'Student',
      handle: row['handle']?.toString(),
      emojiAvatar: row['emoji_avatar']?.toString() ?? '🪩',
      avatarUrl: row['avatar_url']?.toString(),
      college: row['college']?.toString() ?? 'Campus',
      year: row['year']?.toString() ?? '1st',
      branch: row['branch']?.toString(),
      bio: row['bio']?.toString() ?? '',
      interests: interests,
      isVerified: row['is_verified'] == true,
      followersCount: (row['followers_count'] as num?)?.toInt() ?? 0,
      followingCount: (row['following_count'] as num?)?.toInt() ?? 0,
      myFollowState: FollowState.parse(row['my_follow_state']?.toString()),
      followsMe: row['follows_me'] == true,
      isBuddy: row['is_buddy'] == true,
      mutualFollowers: mutualList,
    );
  }

  @override
  Future<FollowState> followUser(String userId) async {
    final res = await SupabaseConfig.client.rpc(
      'follow_user',
      params: <String, dynamic>{'p_id': userId},
    );
    _revision.value++;
    return FollowState.parse(res?.toString());
  }

  @override
  Future<void> unfollowUser(String userId) async {
    await SupabaseConfig.client.rpc(
      'unfollow_user',
      params: <String, dynamic>{'p_id': userId},
    );
    _revision.value++;
  }

  @override
  Future<void> cancelFollowRequest(String userId) async {
    await SupabaseConfig.client.rpc(
      'cancel_follow_request',
      params: <String, dynamic>{'p_id': userId},
    );
    _revision.value++;
  }

  @override
  Future<List<SocialUserSummary>> getIncomingFollowRequests() async {
    final res = await SupabaseConfig.client.rpc('get_follow_requests');
    if (res is! List) return const [];
    return res
        .whereType<Map>()
        .map(
          (r) => _summaryFromMap(
            Map<String, dynamic>.from(r),
            idKey: 'follower_id',
            forcedState: FollowState.none,
          ),
        )
        .toList();
  }

  @override
  Future<List<SocialUserSummary>> getOutgoingFollowRequests() async {
    final res = await SupabaseConfig.client.rpc('get_outgoing_follow_requests');
    if (res is! List) return const [];
    return res
        .whereType<Map>()
        .map(
          (r) => _summaryFromMap(
            Map<String, dynamic>.from(r),
            idKey: 'following_id',
            forcedState: FollowState.requested,
          ),
        )
        .toList();
  }

  @override
  Future<FollowState> respondFollowRequest(
    String userId, {
    required bool accept,
  }) async {
    final res = await SupabaseConfig.client.rpc(
      'respond_follow_request',
      params: <String, dynamic>{'p_id': userId, 'p_accept': accept},
    );
    _revision.value++;
    return res?.toString() == 'accepted'
        ? FollowState.following
        : FollowState.none;
  }

  @override
  Future<void> removeFollower(String userId) async {
    await SupabaseConfig.client.rpc(
      'remove_follower',
      params: <String, dynamic>{'p_id': userId},
    );
    _revision.value++;
  }

  @override
  Future<List<SocialUserSummary>> getFollowers(
    String userId, {
    DateTime? cursor,
  }) async {
    final res = await SupabaseConfig.client.rpc(
      'get_followers',
      params: <String, dynamic>{
        'p_id': userId,
        if (cursor != null) 'p_cursor': cursor.toUtc().toIso8601String(),
      },
    );
    if (res is! List) return const [];
    return res
        .whereType<Map>()
        .map((r) => _summaryFromMap(Map<String, dynamic>.from(r)))
        .toList();
  }

  @override
  Future<List<SocialUserSummary>> getFollowing(
    String userId, {
    DateTime? cursor,
  }) async {
    final res = await SupabaseConfig.client.rpc(
      'get_following',
      params: <String, dynamic>{
        'p_id': userId,
        if (cursor != null) 'p_cursor': cursor.toUtc().toIso8601String(),
      },
    );
    if (res is! List) return const [];
    return res
        .whereType<Map>()
        .map((r) => _summaryFromMap(Map<String, dynamic>.from(r)))
        .toList();
  }

  @override
  Future<void> reportUser(String userId, String reason) async {
    await SupabaseConfig.client.rpc(
      'submit_moderation_report',
      params: <String, dynamic>{
        'p_target_type': 'user',
        'p_target_id': userId,
        'p_reason': reason.trim(),
      },
    );
  }

  @override
  void reset() {
    _revision.value++;
  }
}
