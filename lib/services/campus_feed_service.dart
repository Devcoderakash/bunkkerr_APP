import 'package:flutter/foundation.dart';

import 'supabase_config.dart';
import 'supabase_mappers.dart';

/// Dummy session data for daily quests and open campus jams on Home.
// TODO: Replace with Supabase later
class DailyQuest {
  const DailyQuest({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.emoji,
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final String emoji;
  final bool isCompleted;

  DailyQuest copyWith({bool? isCompleted}) {
    return DailyQuest(
      id: id,
      title: title,
      subtitle: subtitle,
      emoji: emoji,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

/// Dummy live study/hangout session shown in the "Open jams" Home section.
// TODO: Replace with Supabase later
class OpenJam {
  const OpenJam({
    required this.id,
    required this.title,
    required this.timeLabel,
    required this.spotsLeft,
    required this.participantAvatars,
    this.isJoined = false,
  });

  final String id;
  final String title;
  final String timeLabel;
  final int spotsLeft;
  final List<String> participantAvatars;
  final bool isJoined;

  OpenJam copyWith({int? spotsLeft, bool? isJoined}) {
    return OpenJam(
      id: id,
      title: title,
      timeLabel: timeLabel,
      spotsLeft: spotsLeft ?? this.spotsLeft,
      participantAvatars: participantAvatars,
      isJoined: isJoined ?? this.isJoined,
    );
  }
}

/// Contract for Home bento extras (streak boost, daily quest, and open jams).
// TODO: Replace with Supabase later
abstract interface class CampusFeedService {
  const factory CampusFeedService() = _CampusFeedServiceProxy;

  ValueListenable<int> get changes;
  int get bonusStreakDays;

  Future<DailyQuest> getTodayQuest();
  Future<DailyQuest> completeTodayQuest();
  Future<List<OpenJam>> getOpenJams();
  Future<OpenJam> createOpenJam({
    required String title,
    required String timeLabel,
    int spotsLeft = 4,
    String creatorAvatar = '🪩',
  });
  Future<OpenJam> toggleJoinJam(String jamId);
  void reset();
}

class _DummyCampusFeedService implements CampusFeedService {
  const _DummyCampusFeedService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);

  static const List<DailyQuest> _questRotation = [
    DailyQuest(
      id: 'q-1',
      title: 'Say hi to 1 new person',
      subtitle: '+1 day streak',
      emoji: '⚡',
    ),
    DailyQuest(
      id: 'q-2',
      title: 'Check out 1 campus event',
      subtitle: '+1 day streak',
      emoji: '🪩',
    ),
  ];

  static bool _questDone = false;
  static int _bonusStreak = 0;

  static final List<OpenJam> _jams = _buildInitialJams();

  static List<OpenJam> _buildInitialJams() {
    return [
      const OpenJam(
        id: 'jam-1',
        title: 'DSA grind, Library 2nd floor',
        timeLabel: 'Now • 4:30 PM',
        spotsLeft: 3,
        participantAvatars: ['✨', '👾', '🎧'],
      ),
      const OpenJam(
        id: 'jam-2',
        title: 'Iced coffee & UI critique',
        timeLabel: '5:00 PM • Main Canteen',
        spotsLeft: 4,
        participantAvatars: ['🧋', '🦋'],
      ),
      const OpenJam(
        id: 'jam-3',
        title: 'Sunset acoustic jam on the quad',
        timeLabel: '6:15 PM • Central Lawn',
        spotsLeft: 5,
        participantAvatars: ['🎧', '🌙', '🪩', '🫧'],
      ),
    ];
  }

  @override
  ValueListenable<int> get changes => _revision;

  @override
  int get bonusStreakDays => _bonusStreak;

  @override
  Future<DailyQuest> getTodayQuest() async {
    await Future.delayed(const Duration(milliseconds: 180));
    final dayIndex = DateTime.now().day % _questRotation.length;
    return _questRotation[dayIndex].copyWith(isCompleted: _questDone);
  }

  @override
  Future<DailyQuest> completeTodayQuest() async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (!_questDone) {
      _questDone = true;
      _bonusStreak += 1;
      _revision.value++;
    }
    final dayIndex = DateTime.now().day % _questRotation.length;
    return _questRotation[dayIndex].copyWith(isCompleted: true);
  }

  @override
  Future<List<OpenJam>> getOpenJams() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return List<OpenJam>.unmodifiable(_jams);
  }

  @override
  Future<OpenJam> createOpenJam({
    required String title,
    required String timeLabel,
    int spotsLeft = 4,
    String creatorAvatar = '🪩',
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final cleanTitle = title.trim();
    final cleanTime = timeLabel.trim();
    final created = OpenJam(
      id: 'jam-${DateTime.now().microsecondsSinceEpoch}',
      title: cleanTitle,
      timeLabel: cleanTime,
      spotsLeft: spotsLeft.clamp(1, 20),
      participantAvatars: [creatorAvatar.trim().isEmpty ? '🪩' : creatorAvatar],
      isJoined: true,
    );
    _jams.insert(0, created);
    _revision.value++;
    return created;
  }

  @override
  Future<OpenJam> toggleJoinJam(String jamId) async {
    await Future.delayed(const Duration(milliseconds: 180));
    final idx = _jams.indexWhere((j) => j.id == jamId);
    if (idx == -1) throw StateError('Jam not found');

    final current = _jams[idx];
    final nextJoined = !current.isJoined;
    final nextSpots = nextJoined
        ? (current.spotsLeft - 1).clamp(0, 99)
        : current.spotsLeft + 1;
    final updated = current.copyWith(
      isJoined: nextJoined,
      spotsLeft: nextSpots,
    );
    _jams[idx] = updated;
    _revision.value++;
    return updated;
  }

  @override
  void reset() {
    _questDone = false;
    _bonusStreak = 0;
    _jams
      ..clear()
      ..addAll(_buildInitialJams());
    _revision.value++;
  }
}

class _CampusFeedServiceProxy implements CampusFeedService {
  const _CampusFeedServiceProxy();

  CampusFeedService get _delegate => SupabaseConfig.isEnabled
      ? const SupabaseCampusFeedService()
      : const _DummyCampusFeedService();

  @override
  ValueListenable<int> get changes => _delegate.changes;

  @override
  int get bonusStreakDays => _delegate.bonusStreakDays;

  @override
  Future<DailyQuest> getTodayQuest() => _delegate.getTodayQuest();

  @override
  Future<DailyQuest> completeTodayQuest() => _delegate.completeTodayQuest();

  @override
  Future<List<OpenJam>> getOpenJams() => _delegate.getOpenJams();

  @override
  Future<OpenJam> createOpenJam({
    required String title,
    required String timeLabel,
    int spotsLeft = 4,
    String creatorAvatar = '🪩',
  }) => _delegate.createOpenJam(
    title: title,
    timeLabel: timeLabel,
    spotsLeft: spotsLeft,
    creatorAvatar: creatorAvatar,
  );

  @override
  Future<OpenJam> toggleJoinJam(String jamId) => _delegate.toggleJoinJam(jamId);

  @override
  void reset() => _delegate.reset();
}

/// Live Supabase Postgres service for Daily Quests (`profiles`) & `open_jams`.
class SupabaseCampusFeedService implements CampusFeedService {
  const SupabaseCampusFeedService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  static int _cachedBonusStreakDays = 0;

  static void resetCache() {
    _cachedBonusStreakDays = 0;
    _revision.value++;
  }

  static const _quests = <DailyQuest>[
    DailyQuest(
      id: 'q-hi',
      title: 'Say hi to 1 new person',
      subtitle: '+1 day streak',
      emoji: '⚡',
    ),
    DailyQuest(
      id: 'q-event',
      title: 'Check out 1 campus event',
      subtitle: '+1 day streak',
      emoji: '🪩',
    ),
    DailyQuest(
      id: 'q-vibe',
      title: 'Drop your vibe before noon',
      subtitle: '+1 day streak',
      emoji: '⚡',
    ),
  ];

  DailyQuest _baseQuestForToday() {
    final dayIndex = DateTime.now().day % _quests.length;
    return _quests[dayIndex];
  }

  @override
  ValueListenable<int> get changes => _revision;

  @override
  int get bonusStreakDays => _cachedBonusStreakDays;

  @override
  Future<DailyQuest> getTodayQuest() async {
    final uid = SupabaseConfig.currentUserId;
    final base = _baseQuestForToday();
    if (uid == null) return base;

    final row = await SupabaseConfig.client
        .from('profiles')
        .select('bonus_streak_days, last_quest_date')
        .eq('id', uid)
        .maybeSingle();

    if (row == null) return base;
    final lastQuestDate = row['last_quest_date']?.toString();
    final today = SupabaseMappers.todayIsoDate();
    final yesterday = SupabaseMappers.isoDateOffset(-1);
    final isActive = lastQuestDate == today || lastQuestDate == yesterday;
    _cachedBonusStreakDays = isActive
        ? ((row['bonus_streak_days'] as num?)?.toInt() ?? 0)
        : 0;
    final completedToday = lastQuestDate == today;
    return base.copyWith(isCompleted: completedToday);
  }

  @override
  Future<DailyQuest> completeTodayQuest() async {
    final base = _baseQuestForToday();
    final result = await SupabaseConfig.client.rpc(
      'complete_daily_quest',
      params: <String, dynamic>{
        'p_tz_offset_minutes': DateTime.now().timeZoneOffset.inMinutes,
      },
    );
    if (result is num) {
      _cachedBonusStreakDays = result.toInt();
    }
    _revision.value++;
    return base.copyWith(isCompleted: true);
  }

  @override
  Future<List<OpenJam>> getOpenJams() async {
    final uid = SupabaseConfig.currentUserId;
    final rows = await SupabaseConfig.client
        .from('open_jams')
        .select()
        .order('created_at', ascending: false);

    final joinedIds = <String>{};
    if (uid != null) {
      final joinedRows = await SupabaseConfig.client
          .from('jam_participants')
          .select('jam_id')
          .eq('user_id', uid);
      joinedIds.addAll(joinedRows.map((r) => r['jam_id'].toString()));
    }

    return rows.map((row) {
      final id = row['id'].toString();
      return OpenJam(
        id: id,
        title: row['title']?.toString() ?? '',
        timeLabel: row['time_label']?.toString() ?? '',
        spotsLeft: (row['spots_left'] as num?)?.toInt() ?? 0,
        participantAvatars: SupabaseMappers.parseStringList(
          row['participant_avatars'],
        ),
        isJoined: joinedIds.contains(id),
      );
    }).toList();
  }

  @override
  Future<OpenJam> createOpenJam({
    required String title,
    required String timeLabel,
    int spotsLeft = 4,
    String creatorAvatar = '🪩',
  }) async {
    final jamId = await SupabaseConfig.client.rpc(
      'create_open_jam',
      params: <String, dynamic>{
        'p_title': title.trim(),
        'p_time_label': timeLabel.trim(),
        'p_spots_left': spotsLeft.clamp(1, 20),
      },
    );
    final createdId = jamId.toString();
    final jams = await getOpenJams();
    _revision.value++;
    final index = jams.indexWhere((j) => j.id == createdId);
    if (index == -1) {
      throw StateError('Jam not found');
    }
    return jams[index];
  }

  @override
  Future<OpenJam> toggleJoinJam(String jamId) async {
    await SupabaseConfig.client.rpc(
      'toggle_jam_join',
      params: <String, dynamic>{'p_jam_id': jamId},
    );
    final jams = await getOpenJams();
    _revision.value++;
    final index = jams.indexWhere((j) => j.id == jamId);
    if (index == -1) {
      throw StateError('Jam not found');
    }
    return jams[index];
  }

  @override
  void reset() {
    resetCache();
  }
}
