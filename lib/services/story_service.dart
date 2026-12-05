import 'package:flutter/foundation.dart';

import '../models/plan_type.dart';
import '../models/story.dart';
import '../models/student.dart';
import 'auth_service.dart';
import 'block_service.dart';
import 'chat_service.dart';
import 'match_service.dart';
import 'supabase_config.dart';

/// Contract for Phase 2 24-hour campus text stories, reactions, views, replies & moderation.
abstract interface class StoryService {
  const factory StoryService() = _StoryServiceProxy;

  ValueListenable<int> get changes;

  Future<List<StoryAuthorGroup>> getStoryFeed({
    required String currentUserId,
  });

  Future<List<CampusStory>> getUserStories(
    String userId, {
    required String currentUserId,
  });

  Future<CampusStory> createStory({
    required String text,
    required StoryGradient gradient,
    required StoryMood mood,
    required StoryAudience audience,
  });

  Future<void> deleteStory(String storyId);
  Future<void> recordView(String storyId);
  Future<List<StoryViewer>> getViewers(String storyId);
  Future<String?> reactToStory(String storyId, String emoji);
  Future<StoryReplyResult> replyToStory({
    required CampusStory story,
    required String text,
  });
  Future<void> reportStory(String storyId, String reason);
  void reset();
}

class _StoryServiceProxy implements StoryService {
  const _StoryServiceProxy();

  StoryService get _delegate => SupabaseConfig.isEnabled
      ? const SupabaseStoryService()
      : const _DummyStoryService();

  @override
  ValueListenable<int> get changes => _delegate.changes;

  @override
  Future<List<StoryAuthorGroup>> getStoryFeed({
    required String currentUserId,
  }) => _delegate.getStoryFeed(currentUserId: currentUserId);

  @override
  Future<List<CampusStory>> getUserStories(
    String userId, {
    required String currentUserId,
  }) => _delegate.getUserStories(userId, currentUserId: currentUserId);

  @override
  Future<CampusStory> createStory({
    required String text,
    required StoryGradient gradient,
    required StoryMood mood,
    required StoryAudience audience,
  }) => _delegate.createStory(
    text: text,
    gradient: gradient,
    mood: mood,
    audience: audience,
  );

  @override
  Future<void> deleteStory(String storyId) => _delegate.deleteStory(storyId);

  @override
  Future<void> recordView(String storyId) => _delegate.recordView(storyId);

  @override
  Future<List<StoryViewer>> getViewers(String storyId) =>
      _delegate.getViewers(storyId);

  @override
  Future<String?> reactToStory(String storyId, String emoji) =>
      _delegate.reactToStory(storyId, emoji);

  @override
  Future<StoryReplyResult> replyToStory({
    required CampusStory story,
    required String text,
  }) => _delegate.replyToStory(story: story, text: text);

  @override
  Future<void> reportStory(String storyId, String reason) =>
      _delegate.reportStory(storyId, reason);

  @override
  void reset() => _delegate.reset();
}

/// Offline / test double (0 fake pre-seeded stories by default).
class _DummyStoryService implements StoryService {
  const _DummyStoryService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  static final List<_StoredStory> _store = <_StoredStory>[];
  static final Map<String, Map<String, DateTime>> _viewsByStory =
      <String, Map<String, DateTime>>{};
  static final Map<String, Map<String, String>> _reactionsByStory =
      <String, Map<String, String>>{};
  static final Map<String, Set<String>> _reportsByStory =
      <String, Set<String>>{};

  static const _bannedTerms = {
    'fuck',
    'shit',
    'bitch',
    'asshole',
    'bastard',
    'kill yourself',
    'kys',
    'send pics',
    'whatsapp me',
  };

  @override
  ValueListenable<int> get changes => _revision;

  static void _validateCleanText(String text) {
    final digitsOnly = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length >= 10) {
      throw StateError('phone_number');
    }
    final lower = text.toLowerCase();
    for (final term in _bannedTerms) {
      if (lower.contains(term)) {
        throw StateError('disrespectful');
      }
    }
  }

  static bool _canView(
    _StoredStory item,
    String viewerId,
    String? viewerGender,
  ) {
    final now = DateTime.now();
    if (!item.expiresAt.isAfter(now)) return false;
    if (item.authorId == viewerId) return true;
    if (item.isHidden) return false;
    if (const BlockService().isBlocked(item.authorId)) return false;

    return switch (item.audience) {
      StoryAudience.college => true,
      StoryAudience.followers => true,
      StoryAudience.buddies => const MatchService().isRequested(item.authorId),
      StoryAudience.girlsOnly => viewerGender?.toLowerCase() == 'female',
    };
  }

  CampusStory _hydrate(_StoredStory s, String viewerId) {
    final views = _viewsByStory[s.id] ?? const <String, DateTime>{};
    final reactions = _reactionsByStory[s.id] ?? const <String, String>{};
    final counts = <String, int>{};
    for (final entry in reactions.entries) {
      if (const BlockService().isBlocked(entry.key)) continue;
      counts[entry.value] = (counts[entry.value] ?? 0) + 1;
    }

    return CampusStory(
      id: s.id,
      authorId: s.authorId,
      authorName: s.authorName,
      authorHandle: s.authorHandle,
      authorEmoji: s.authorEmoji,
      authorAvatarUrl: s.authorAvatarUrl,
      authorCollege: s.authorCollege,
      authorYear: s.authorYear,
      authorVerified: s.authorVerified,
      text: s.text,
      gradient: s.gradient,
      mood: s.mood,
      audience: s.audience,
      createdAt: s.createdAt,
      expiresAt: s.expiresAt,
      hasViewed: s.authorId == viewerId || views.containsKey(viewerId),
      myReaction: reactions[viewerId],
      viewCount: s.authorId == viewerId ? views.length : 0,
      reactionCounts: counts,
    );
  }

  @override
  Future<List<StoryAuthorGroup>> getStoryFeed({
    required String currentUserId,
  }) async {
    final me = AuthService.offlineUser;
    final visible = _store
        .where((s) => _canView(s, currentUserId, me?.gender))
        .map((s) => _hydrate(s, currentUserId))
        .toList();

    return StoryServiceHelpers.groupStories(
      visible,
      currentUserId: currentUserId,
    );
  }

  @override
  Future<List<CampusStory>> getUserStories(
    String userId, {
    required String currentUserId,
  }) async {
    final me = AuthService.offlineUser;
    return _store
        .where(
          (s) => s.authorId == userId && _canView(s, currentUserId, me?.gender),
        )
        .map((s) => _hydrate(s, currentUserId))
        .toList();
  }

  @override
  Future<CampusStory> createStory({
    required String text,
    required StoryGradient gradient,
    required StoryMood mood,
    required StoryAudience audience,
  }) async {
    final me = AuthService.offlineUser;
    if (me == null) throw StateError('Not authenticated');
    if (!me.isApproved) throw StateError('not_verified');

    final clean = text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty || clean.length > 200) {
      throw StateError('invalid_story_text');
    }
    if (audience == StoryAudience.girlsOnly &&
        me.gender?.toLowerCase() != 'female') {
      throw StateError('girls_only_ineligible');
    }
    _validateCleanText(clean);

    final now = DateTime.now();
    final utcTodayStart = DateTime.utc(now.toUtc().year, now.toUtc().month, now.toUtc().day);
    final createdToday = _store.where((s) {
      return s.authorId == me.id && !s.createdAt.toUtc().isBefore(utcTodayStart);
    }).length;
    if (createdToday >= 5) {
      throw StateError('story_daily_limit');
    }

    final duplicateRecent = _store.any(
      (s) =>
          s.authorId == me.id &&
          now.difference(s.createdAt) <= const Duration(minutes: 10) &&
          s.text.toLowerCase() == clean.toLowerCase(),
    );
    if (duplicateRecent) {
      throw StateError('duplicate_story');
    }

    final stored = _StoredStory(
      id: 'story-${now.microsecondsSinceEpoch}',
      authorId: me.id,
      authorName: me.name,
      authorHandle: me.handle,
      authorEmoji: me.emojiAvatar,
      authorAvatarUrl: me.avatarUrl,
      authorCollege: me.college,
      authorYear: me.year,
      authorVerified: me.isApproved,
      text: clean,
      gradient: gradient,
      mood: mood,
      audience: audience,
      createdAt: now,
      expiresAt: now.add(const Duration(hours: 24)),
    );
    _store.add(stored);
    _revision.value++;
    return _hydrate(stored, me.id);
  }

  @override
  Future<void> deleteStory(String storyId) async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    _store.removeWhere((s) => s.id == storyId && s.authorId == uid);
    _revision.value++;
  }

  @override
  Future<void> recordView(String storyId) async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    final story = _store.where((s) => s.id == storyId).firstOrNull;
    if (story == null || story.authorId == uid) return;
    final map = _viewsByStory.putIfAbsent(storyId, () => <String, DateTime>{});
    if (!map.containsKey(uid)) {
      map[uid] = DateTime.now();
      _revision.value++;
    }
  }

  @override
  Future<List<StoryViewer>> getViewers(String storyId) async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    final story = _store.where((s) => s.id == storyId).firstOrNull;
    if (story == null) throw StateError('story_not_found');
    if (story.authorId != uid) throw StateError('forbidden');

    final views = _viewsByStory[storyId] ?? const <String, DateTime>{};
    final reactions = _reactionsByStory[storyId] ?? const <String, String>{};
    return views.entries.map((entry) {
      return StoryViewer(
        viewerId: entry.key,
        name: 'Campus Student',
        emojiAvatar: '🪩',
        viewedAt: entry.value,
        reactionEmoji: reactions[entry.key],
      );
    }).toList();
  }

  @override
  Future<String?> reactToStory(String storyId, String emoji) async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    if (!kStoryReactionEmojis.contains(emoji)) {
      throw StateError('invalid_reaction');
    }
    final map = _reactionsByStory.putIfAbsent(storyId, () => <String, String>{});
    String? next;
    if (map[uid] == emoji) {
      map.remove(uid);
      next = null;
    } else {
      map[uid] = emoji;
      next = emoji;
    }
    _revision.value++;
    return next;
  }

  @override
  Future<StoryReplyResult> replyToStory({
    required CampusStory story,
    required String text,
  }) async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    if (story.authorId == uid) throw StateError('cannot_reply_own_story');
    final clean = text.trim();
    if (clean.isEmpty) throw StateError('invalid_message');
    _validateCleanText(clean);

    final conv = await const ChatService().startConversationWith(
      Student(
        id: story.authorId,
        name: story.authorName,
        college: story.authorCollege,
        year: story.authorYear,
        gender: 'Other',
        bio: '',
        emojiAvatar: story.authorEmoji,
        avatarUrl: story.authorAvatarUrl,
        planType: PlanType.chill,
        isVerified: story.authorVerified,
        mutualInterests: const [],
      ),
    );
    final msg = await const ChatService().sendMessage(
      conv.id,
      clean,
      replyStoryId: story.id,
      replyStoryText: story.text,
      replyStoryMood: story.mood.label,
    );
    return StoryReplyResult(
      conversationId: conv.id,
      messageId: msg.id,
      sentAt: msg.sentAt,
      storyText: story.text,
      storyMood: story.mood.label,
    );
  }

  @override
  Future<void> reportStory(String storyId, String reason) async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    if (reason.trim().isNotEmpty) {
      _validateCleanText(reason.trim());
    }
    final reporters = _reportsByStory.putIfAbsent(storyId, () => <String>{});
    reporters.add(uid);
    if (reporters.length >= 3) {
      final idx = _store.indexWhere((s) => s.id == storyId);
      if (idx != -1) {
        _store[idx] = _store[idx].copyWith(isHidden: true);
        _revision.value++;
      }
    }
  }

  @override
  void reset() {
    _store.clear();
    _viewsByStory.clear();
    _reactionsByStory.clear();
    _reportsByStory.clear();
    _revision.value++;
  }
}

class _StoredStory {
  const _StoredStory({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorEmoji,
    required this.authorCollege,
    required this.authorYear,
    required this.authorVerified,
    required this.text,
    required this.gradient,
    required this.mood,
    required this.audience,
    required this.createdAt,
    required this.expiresAt,
    this.authorHandle,
    this.authorAvatarUrl,
    this.isHidden = false,
  });

  final String id;
  final String authorId;
  final String authorName;
  final String? authorHandle;
  final String authorEmoji;
  final String? authorAvatarUrl;
  final String authorCollege;
  final String authorYear;
  final bool authorVerified;
  final String text;
  final StoryGradient gradient;
  final StoryMood mood;
  final StoryAudience audience;
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool isHidden;

  _StoredStory copyWith({bool? isHidden}) => _StoredStory(
    id: id,
    authorId: authorId,
    authorName: authorName,
    authorHandle: authorHandle,
    authorEmoji: authorEmoji,
    authorAvatarUrl: authorAvatarUrl,
    authorCollege: authorCollege,
    authorYear: authorYear,
    authorVerified: authorVerified,
    text: text,
    gradient: gradient,
    mood: mood,
    audience: audience,
    createdAt: createdAt,
    expiresAt: expiresAt,
    isHidden: isHidden ?? this.isHidden,
  );
}

/// Shared story grouping helper used by both offline & live Supabase services.
class StoryServiceHelpers {
  const StoryServiceHelpers._();

  static List<StoryAuthorGroup> groupStories(
    List<CampusStory> flatStories, {
    required String currentUserId,
  }) {
    final grouped = <String, List<CampusStory>>{};
    for (final story in flatStories) {
      if (story.isExpired) continue;
      grouped.putIfAbsent(story.authorId, () => <CampusStory>[]).add(story);
    }

    final result = <StoryAuthorGroup>[];
    for (final entry in grouped.entries) {
      final list = entry.value
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      final first = list.first;
      result.add(
        StoryAuthorGroup(
          authorId: first.authorId,
          authorName: first.authorName,
          authorHandle: first.authorHandle,
          authorEmoji: first.authorEmoji,
          authorAvatarUrl: first.authorAvatarUrl,
          authorCollege: first.authorCollege,
          authorVerified: first.authorVerified,
          isOwn: first.authorId == currentUserId,
          stories: List<CampusStory>.unmodifiable(list),
        ),
      );
    }

    result.sort((a, b) {
      if (a.isOwn != b.isOwn) return a.isOwn ? -1 : 1;
      if (a.hasUnseen != b.hasUnseen) return a.hasUnseen ? -1 : 1;
      return b.stories.last.createdAt.compareTo(a.stories.last.createdAt);
    });
    return result;
  }
}

/// Live Supabase Postgres implementation of Phase 2 campus stories.
class SupabaseStoryService implements StoryService {
  const SupabaseStoryService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  static final Map<String, String?> _myReactionsCache = <String, String?>{};

  static void resetCache() {
    _myReactionsCache.clear();
    _revision.value++;
  }

  @override
  ValueListenable<int> get changes => _revision;

  CampusStory _fromRow(Map<String, dynamic> row) {
    final countsRaw = row['reaction_counts'];
    final reactionCounts = <String, int>{};
    if (countsRaw is Map) {
      for (final e in countsRaw.entries) {
        final v = (e.value as num?)?.toInt() ?? 0;
        if (v > 0) reactionCounts[e.key.toString()] = v;
      }
    }
    final id = row['id'].toString();
    final myReaction = row['my_reaction']?.toString();
    _myReactionsCache[id] = myReaction;

    return CampusStory(
      id: id,
      authorId: row['author_id'].toString(),
      authorName: row['author_name']?.toString() ?? 'Student',
      authorHandle: row['author_handle']?.toString(),
      authorEmoji: row['author_emoji']?.toString() ?? '🪩',
      authorAvatarUrl: row['author_avatar_url']?.toString(),
      authorCollege: row['author_college']?.toString() ?? 'Campus',
      authorYear: row['author_year']?.toString() ?? '1st',
      authorVerified: row['author_verified'] == true,
      text: row['text']?.toString() ?? '',
      gradient: StoryGradient.parse(row['gradient_id']?.toString()),
      mood: StoryMood.parse(row['mood_tag']?.toString()),
      audience: StoryAudience.parse(row['audience']?.toString()),
      createdAt:
          DateTime.tryParse(row['created_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      expiresAt:
          DateTime.tryParse(row['expires_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now().add(const Duration(hours: 24)),
      hasViewed: row['has_viewed'] == true,
      myReaction: myReaction,
      viewCount: (row['view_count'] as num?)?.toInt() ?? 0,
      reactionCounts: reactionCounts,
    );
  }

  @override
  Future<List<StoryAuthorGroup>> getStoryFeed({
    required String currentUserId,
  }) async {
    await SupabaseBlockService.ensureSynced();
    final res = await SupabaseConfig.client.rpc('get_story_feed');
    if (res is! List) return const [];
    final blocked = const BlockService();
    final items = res
        .whereType<Map>()
        .map((r) => _fromRow(Map<String, dynamic>.from(r)))
        .where((s) => !blocked.isBlocked(s.authorId))
        .toList();
    return StoryServiceHelpers.groupStories(items, currentUserId: currentUserId);
  }

  @override
  Future<List<CampusStory>> getUserStories(
    String userId, {
    required String currentUserId,
  }) async {
    await SupabaseBlockService.ensureSynced();
    if (userId != currentUserId && const BlockService().isBlocked(userId)) {
      return const [];
    }
    final res = await SupabaseConfig.client.rpc(
      'get_story_feed',
      params: <String, dynamic>{'p_author_id': userId},
    );
    if (res is! List) return const [];
    return res
        .whereType<Map>()
        .map((r) => _fromRow(Map<String, dynamic>.from(r)))
        .where((s) => !s.isExpired)
        .toList();
  }

  @override
  Future<CampusStory> createStory({
    required String text,
    required StoryGradient gradient,
    required StoryMood mood,
    required StoryAudience audience,
  }) async {
    final res = await SupabaseConfig.client.rpc(
      'create_story',
      params: <String, dynamic>{
        'p_text': text.trim(),
        'p_gradient_id': gradient.dbId,
        'p_mood_tag': mood.label,
        'p_audience': audience.dbValue,
      },
    );
    final row = res is List && res.isNotEmpty && res.first is Map
        ? Map<String, dynamic>.from(res.first as Map)
        : <String, dynamic>{};
    final createdId = row['id']?.toString() ?? '';
    _revision.value++;

    final uid = SupabaseConfig.currentUserId ?? '';
    if (createdId.isNotEmpty && uid.isNotEmpty) {
      final mine = await getUserStories(uid, currentUserId: uid);
      final match = mine.where((s) => s.id == createdId).firstOrNull;
      if (match != null) return match;
    }

    return CampusStory(
      id: createdId,
      authorId: uid,
      authorName: 'You',
      authorEmoji: '🪩',
      authorCollege: '',
      authorYear: '1st',
      authorVerified: true,
      text: row['text']?.toString() ?? text.trim(),
      gradient: gradient,
      mood: mood,
      audience: audience,
      createdAt:
          DateTime.tryParse(row['created_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      expiresAt:
          DateTime.tryParse(row['expires_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now().add(const Duration(hours: 24)),
      hasViewed: true,
    );
  }

  @override
  Future<void> deleteStory(String storyId) async {
    await SupabaseConfig.client.rpc(
      'delete_story',
      params: <String, dynamic>{'p_story_id': storyId},
    );
    _revision.value++;
  }

  @override
  Future<void> recordView(String storyId) async {
    await SupabaseConfig.client.rpc(
      'record_story_view',
      params: <String, dynamic>{'p_story_id': storyId},
    );
    _revision.value++;
  }

  @override
  Future<List<StoryViewer>> getViewers(String storyId) async {
    final res = await SupabaseConfig.client.rpc(
      'get_story_viewers',
      params: <String, dynamic>{'p_story_id': storyId},
    );
    if (res is! List) return const [];
    final blocked = const BlockService();
    return res
        .whereType<Map>()
        .map((r) {
          final m = Map<String, dynamic>.from(r);
          return StoryViewer(
            viewerId: m['viewer_id'].toString(),
            name: m['name']?.toString() ?? 'Student',
            handle: m['handle']?.toString(),
            emojiAvatar: m['emoji_avatar']?.toString() ?? '🪩',
            avatarUrl: m['avatar_url']?.toString(),
            reactionEmoji: m['reaction_emoji']?.toString(),
            viewedAt:
                DateTime.tryParse(m['viewed_at']?.toString() ?? '')?.toLocal() ??
                DateTime.now(),
          );
        })
        .where((v) => !blocked.isBlocked(v.viewerId))
        .toList();
  }

  @override
  Future<String?> reactToStory(String storyId, String emoji) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) throw StateError('Not authenticated');
    if (_myReactionsCache[storyId] == emoji) {
      await SupabaseConfig.client
          .from('story_reactions')
          .delete()
          .eq('story_id', storyId)
          .eq('user_id', uid);
      _myReactionsCache[storyId] = null;
      _revision.value++;
      return null;
    }

    final res = await SupabaseConfig.client.rpc(
      'react_to_story',
      params: <String, dynamic>{'p_story_id': storyId, 'p_emoji': emoji},
    );
    final saved = res?.toString();
    _myReactionsCache[storyId] = saved;
    _revision.value++;
    return saved;
  }

  @override
  Future<StoryReplyResult> replyToStory({
    required CampusStory story,
    required String text,
  }) async {
    final res = await SupabaseConfig.client.rpc(
      'reply_to_story',
      params: <String, dynamic>{'p_story_id': story.id, 'p_text': text.trim()},
    );
    final row = res is List && res.isNotEmpty && res.first is Map
        ? Map<String, dynamic>.from(res.first as Map)
        : <String, dynamic>{};
    _revision.value++;
    return StoryReplyResult(
      conversationId: row['conversation_id'].toString(),
      messageId: row['message_id']?.toString() ?? '',
      sentAt:
          DateTime.tryParse(row['sent_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      storyText: row['story_text']?.toString() ?? story.text,
      storyMood: row['story_mood']?.toString() ?? story.mood.label,
    );
  }

  @override
  Future<void> reportStory(String storyId, String reason) async {
    await SupabaseConfig.client.rpc(
      'submit_moderation_report',
      params: <String, dynamic>{
        'p_target_type': 'story',
        'p_target_id': storyId,
        'p_reason': reason.trim(),
      },
    );
    _revision.value++;
  }

  @override
  void reset() {
    resetCache();
  }
}
