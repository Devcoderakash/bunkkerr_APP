/// Kudos types recognized across verified Bunkkerrs peers.
enum KudosType {
  legend('legend', 'Legend', '🔥', 'Came through big time'),
  savedMe('saved_me', 'Saved Me', '🛟', 'Clutch rescue on campus'),
  greatNotes('great_notes', 'Great Notes', '📝', 'Exam-saving study material'),
  greatCompany('great_company', 'Great Company', '✨', 'Easygoing, zero awkwardness'),
  helpfulSenior('helpful_senior', 'Helpful Senior', '🎓', 'Warm guidance & honest advice');

  const KudosType(this.key, this.label, this.emoji, this.tagline);

  final String key;
  final String label;
  final String emoji;
  final String tagline;

  static KudosType fromKey(String raw) {
    for (final t in KudosType.values) {
      if (t.key == raw) return t;
    }
    return KudosType.greatCompany;
  }
}

class AuraLedgerEntry {
  const AuraLedgerEntry({
    required this.id,
    required this.actionKey,
    required this.points,
    required this.awardedDate,
    required this.createdAt,
  });

  final String id;
  final String actionKey;
  final int points;
  final DateTime awardedDate;
  final DateTime createdAt;

  String get actionLabel => switch (actionKey) {
    'daily_vibe' => 'Daily vibe check-in',
    'confirmed_meetup' => 'Confirmed meetup ("We met")',
    'helpful_answer_upvote' => 'Helpful answer upvote',
    'received_kudos' => 'Received campus kudos',
    'verified_event' => 'Verified event attendance',
    'story_participation' => 'Story participation',
    _ => 'Campus activity',
  };

  factory AuraLedgerEntry.fromJson(Map<String, dynamic> json) {
    return AuraLedgerEntry(
      id: (json['id'] ?? '').toString(),
      actionKey: (json['action_key'] ?? '').toString(),
      points: (json['points'] as num?)?.toInt() ?? 0,
      awardedDate:
          DateTime.tryParse((json['awarded_date'] ?? '').toString()) ??
          DateTime.now(),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class AuraSummary {
  const AuraSummary({
    required this.totalAura,
    required this.weeklyAura,
    required this.showAuraNumber,
    required this.campusTitle,
    required this.titleEmoji,
    required this.titleSubtitle,
    this.recentEntries = const [],
    this.kudosCounts = const {},
  });

  final int totalAura;
  final int weeklyAura;
  final bool showAuraNumber;
  final String campusTitle;
  final String titleEmoji;
  final String titleSubtitle;
  final List<AuraLedgerEntry> recentEntries;
  final Map<KudosType, int> kudosCounts;

  int get totalKudos => kudosCounts.values.fold(0, (a, b) => a + b);

  factory AuraSummary.fromJson(Map<String, dynamic> json) {
    final rawEntries = (json['recent_entries'] as List<dynamic>? ?? const []);
    final rawKudos = (json['kudos_counts'] as Map<String, dynamic>? ?? const {});
    final kudos = <KudosType, int>{};
    for (final entry in rawKudos.entries) {
      kudos[KudosType.fromKey(entry.key)] = (entry.value as num?)?.toInt() ?? 0;
    }
    return AuraSummary(
      totalAura: (json['total_aura'] as num?)?.toInt() ?? 0,
      weeklyAura: (json['weekly_aura'] as num?)?.toInt() ?? 0,
      showAuraNumber: json['show_aura_number'] as bool? ?? true,
      campusTitle: (json['campus_title'] ?? 'Backbencher').toString(),
      titleEmoji: (json['title_emoji'] ?? '🎒').toString(),
      titleSubtitle: (json['title_subtitle'] ?? '').toString(),
      recentEntries: rawEntries
          .whereType<Map<String, dynamic>>()
          .map(AuraLedgerEntry.fromJson)
          .toList(),
      kudosCounts: kudos,
    );
  }
}

class KudosItem {
  const KudosItem({
    required this.id,
    required this.type,
    required this.note,
    required this.senderName,
    required this.senderEmoji,
    required this.createdAt,
  });

  final String id;
  final KudosType type;
  final String note;
  final String senderName;
  final String senderEmoji;
  final DateTime createdAt;

  factory KudosItem.fromJson(Map<String, dynamic> json) {
    return KudosItem(
      id: (json['id'] ?? '').toString(),
      type: KudosType.fromKey((json['kudos_type'] ?? '').toString()),
      note: (json['note'] ?? '').toString(),
      senderName: (json['sender_name'] ?? 'Student').toString(),
      senderEmoji: (json['sender_emoji'] ?? '✨').toString(),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class UserAuraKudos {
  const UserAuraKudos({
    required this.userId,
    required this.showAuraNumber,
    required this.totalAura,
    required this.campusTitle,
    required this.titleEmoji,
    required this.titleSubtitle,
    this.kudosCounts = const {},
    this.recentKudos = const [],
  });

  final String userId;
  final bool showAuraNumber;
  final int? totalAura;
  final String campusTitle;
  final String titleEmoji;
  final String titleSubtitle;
  final Map<KudosType, int> kudosCounts;
  final List<KudosItem> recentKudos;

  int get totalKudos => kudosCounts.values.fold(0, (a, b) => a + b);

  factory UserAuraKudos.fromJson(Map<String, dynamic> json) {
    final rawCounts =
        (json['kudos_counts'] as Map<String, dynamic>? ?? const {});
    final counts = <KudosType, int>{};
    for (final e in rawCounts.entries) {
      counts[KudosType.fromKey(e.key)] = (e.value as num?)?.toInt() ?? 0;
    }
    final rawRecent = (json['recent_kudos'] as List<dynamic>? ?? const []);
    return UserAuraKudos(
      userId: (json['user_id'] ?? '').toString(),
      showAuraNumber: json['show_aura_number'] as bool? ?? true,
      totalAura: (json['total_aura'] as num?)?.toInt(),
      campusTitle: (json['campus_title'] ?? 'Backbencher').toString(),
      titleEmoji: (json['title_emoji'] ?? '🎒').toString(),
      titleSubtitle: (json['title_subtitle'] ?? '').toString(),
      kudosCounts: counts,
      recentKudos: rawRecent
          .whereType<Map<String, dynamic>>()
          .map(KudosItem.fromJson)
          .toList(),
    );
  }
}

class StreakSummary {
  const StreakSummary({
    required this.vibeStreak,
    required this.buddyStreak,
    required this.crewStreak,
    required this.todayVibeDone,
    required this.canRecoverVibeStreak,
    required this.recoveryUsedThisMonth,
  });

  final int vibeStreak;
  final int buddyStreak;
  final int crewStreak;
  final bool todayVibeDone;
  final bool canRecoverVibeStreak;
  final bool recoveryUsedThisMonth;

  factory StreakSummary.fromJson(Map<String, dynamic> json) {
    return StreakSummary(
      vibeStreak: (json['vibe_streak'] as num?)?.toInt() ?? 0,
      buddyStreak: (json['buddy_streak'] as num?)?.toInt() ?? 0,
      crewStreak: (json['crew_streak'] as num?)?.toInt() ?? 0,
      todayVibeDone: json['today_vibe_done'] as bool? ?? false,
      canRecoverVibeStreak: json['can_recover_vibe_streak'] as bool? ?? false,
      recoveryUsedThisMonth: json['recovery_used_this_month'] as bool? ?? false,
    );
  }
}

class FriendLeaderboardEntry {
  const FriendLeaderboardEntry({
    required this.userId,
    required this.name,
    this.handle,
    required this.emojiAvatar,
    this.avatarUrl,
    required this.weeklyScore,
    required this.isSelf,
  });

  final String userId;
  final String name;
  final String? handle;
  final String emojiAvatar;
  final String? avatarUrl;
  final int weeklyScore;
  final bool isSelf;

  factory FriendLeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return FriendLeaderboardEntry(
      userId: (json['user_id'] ?? '').toString(),
      name: (json['name'] ?? 'Student').toString(),
      handle: json['handle'] as String?,
      emojiAvatar: (json['emoji_avatar'] ?? '😎').toString(),
      avatarUrl: json['avatar_url'] as String?,
      weeklyScore: (json['weekly_score'] as num?)?.toInt() ?? 0,
      isSelf: json['is_self'] as bool? ?? false,
    );
  }
}

class CrewLeaderboardEntry {
  const CrewLeaderboardEntry({
    required this.crewId,
    required this.name,
    required this.avatarEmoji,
    required this.memberCount,
    required this.weeklyScore,
  });

  final String crewId;
  final String name;
  final String avatarEmoji;
  final int memberCount;
  final int weeklyScore;

  factory CrewLeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return CrewLeaderboardEntry(
      crewId: (json['crew_id'] ?? '').toString(),
      name: (json['name'] ?? 'Crew').toString(),
      avatarEmoji: (json['avatar_emoji'] ?? '🪩').toString(),
      memberCount: (json['member_count'] as num?)?.toInt() ?? 0,
      weeklyScore: (json['weekly_score'] as num?)?.toInt() ?? 0,
    );
  }
}

class LeaderboardsData {
  const LeaderboardsData({
    this.friends = const [],
    this.crews = const [],
  });

  final List<FriendLeaderboardEntry> friends;
  final List<CrewLeaderboardEntry> crews;

  factory LeaderboardsData.fromJson(Map<String, dynamic> json) {
    return LeaderboardsData(
      friends: (json['friends'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(FriendLeaderboardEntry.fromJson)
          .toList(),
      crews: (json['crews'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(CrewLeaderboardEntry.fromJson)
          .toList(),
    );
  }
}

class DailyDropReply {
  const DailyDropReply({
    required this.id,
    required this.text,
    required this.isAnonymous,
    required this.displayName,
    required this.displayEmoji,
    required this.createdAt,
  });

  final String id;
  final String text;
  final bool isAnonymous;
  final String displayName;
  final String displayEmoji;
  final DateTime createdAt;

  factory DailyDropReply.fromJson(Map<String, dynamic> json) {
    return DailyDropReply(
      id: (json['id'] ?? '').toString(),
      text: (json['response_text'] ?? '').toString(),
      isAnonymous: json['is_anonymous'] as bool? ?? true,
      displayName: (json['display_name'] ?? 'Anonymous Student').toString(),
      displayEmoji: (json['display_emoji'] ?? '🎭').toString(),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class DailyDropState {
  const DailyDropState({
    required this.promptText,
    required this.responseCount,
    this.myResponse,
    this.myIsAnonymous = true,
    this.recentResponses = const [],
  });

  final String promptText;
  final int responseCount;
  final String? myResponse;
  final bool myIsAnonymous;
  final List<DailyDropReply> recentResponses;

  bool get hasResponded => myResponse != null && myResponse!.isNotEmpty;

  factory DailyDropState.fromJson(Map<String, dynamic> json) {
    return DailyDropState(
      promptText: (json['prompt_text'] ?? "What's your vibe today?").toString(),
      responseCount: (json['response_count'] as num?)?.toInt() ?? 0,
      myResponse: json['my_response'] as String?,
      myIsAnonymous: json['my_is_anonymous'] as bool? ?? true,
      recentResponses: (json['recent_responses'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(DailyDropReply.fromJson)
          .toList(),
    );
  }
}

class WeeklyRecapData {
  const WeeklyRecapData({
    required this.weekStart,
    required this.weekEnd,
    required this.storiesPosted,
    required this.plansJoined,
    required this.plansHosted,
    required this.eventsAttended,
    required this.newConnections,
    required this.kudosReceived,
    required this.auraEarned,
    required this.vibeStreak,
    required this.buddyStreak,
    required this.campusTitle,
    required this.titleEmoji,
  });

  final DateTime weekStart;
  final DateTime weekEnd;
  final int storiesPosted;
  final int plansJoined;
  final int plansHosted;
  final int eventsAttended;
  final int newConnections;
  final int kudosReceived;
  final int auraEarned;
  final int vibeStreak;
  final int buddyStreak;
  final String campusTitle;
  final String titleEmoji;

  bool get hasAnyActivity =>
      storiesPosted > 0 ||
      plansJoined > 0 ||
      plansHosted > 0 ||
      eventsAttended > 0 ||
      newConnections > 0 ||
      kudosReceived > 0 ||
      auraEarned > 0;

  factory WeeklyRecapData.fromJson(Map<String, dynamic> json) {
    return WeeklyRecapData(
      weekStart:
          DateTime.tryParse((json['week_start'] ?? '').toString()) ??
          DateTime.now().subtract(const Duration(days: 6)),
      weekEnd:
          DateTime.tryParse((json['week_end'] ?? '').toString()) ??
          DateTime.now(),
      storiesPosted: (json['stories_posted'] as num?)?.toInt() ?? 0,
      plansJoined: (json['plans_joined'] as num?)?.toInt() ?? 0,
      plansHosted: (json['plans_hosted'] as num?)?.toInt() ?? 0,
      eventsAttended: (json['events_attended'] as num?)?.toInt() ?? 0,
      newConnections: (json['new_connections'] as num?)?.toInt() ?? 0,
      kudosReceived: (json['kudos_received'] as num?)?.toInt() ?? 0,
      auraEarned: (json['aura_earned'] as num?)?.toInt() ?? 0,
      vibeStreak: (json['vibe_streak'] as num?)?.toInt() ?? 0,
      buddyStreak: (json['buddy_streak'] as num?)?.toInt() ?? 0,
      campusTitle: (json['campus_title'] ?? 'Backbencher').toString(),
      titleEmoji: (json['title_emoji'] ?? '🎒').toString(),
    );
  }
}
