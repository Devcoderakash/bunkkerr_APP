import 'package:flutter/material.dart';

/// Mood tags available for 24-hour campus text stories.
enum StoryMood {
  lockedIn('Locked In', '🔥'),
  bored('Bored', '🫠'),
  hungry('Hungry', '🧋'),
  missingClass('Missing Class', '🛹'),
  weekendMode('Weekend Mode', '🪩'),
  exploring('Exploring', '🧭'),
  chilling('Chilling', '✨');

  const StoryMood(this.label, this.emoji);

  final String label;
  final String emoji;

  static StoryMood parse(String? raw) {
    return StoryMood.values.firstWhere(
      (m) => m.label.toLowerCase() == raw?.trim().toLowerCase(),
      orElse: () => StoryMood.chilling,
    );
  }
}

/// Server-enforced audience visibility scopes for stories.
enum StoryAudience {
  college('college', 'My College', Icons.school_rounded),
  followers('followers', 'Followers', Icons.people_rounded),
  buddies('buddies', 'Buddies', Icons.handshake_rounded),
  girlsOnly('girls_only', 'Girls Only', Icons.verified_user_rounded);

  const StoryAudience(this.dbValue, this.label, this.icon);

  final String dbValue;
  final String label;
  final IconData icon;

  static StoryAudience parse(String? raw) {
    return StoryAudience.values.firstWhere(
      (a) => a.dbValue == raw?.trim().toLowerCase(),
      orElse: () => StoryAudience.college,
    );
  }
}

/// Curated full-screen gradient backgrounds for text stories.
enum StoryGradient {
  violetPulse('violet_pulse', 'Violet Pulse', [
    Color(0xFF5B3CE8),
    Color(0xFF8B5CF6),
    Color(0xFF2E1065),
  ]),
  sunsetPeach('sunset_peach', 'Sunset Peach', [
    Color(0xFFF97316),
    Color(0xFFEC4899),
    Color(0xFF701A75),
  ]),
  oceanSky('ocean_sky', 'Ocean Sky', [
    Color(0xFF0284C7),
    Color(0xFF6366F1),
    Color(0xFF1E1B4B),
  ]),
  mintGlow('mint_glow', 'Mint Glow', [
    Color(0xFF0D9488),
    Color(0xFF10B981),
    Color(0xFF064E3B),
  ]),
  berryRose('berry_rose', 'Berry Rose', [
    Color(0xFFBE185D),
    Color(0xFF9333EA),
    Color(0xFF3B0764),
  ]),
  midnightInk('midnight_ink', 'Midnight', [
    Color(0xFF1E1B4B),
    Color(0xFF312E81),
    Color(0xFF0F172A),
  ]);

  const StoryGradient(this.dbId, this.label, this.colors);

  final String dbId;
  final String label;
  final List<Color> colors;

  static StoryGradient parse(String? raw) {
    return StoryGradient.values.firstWhere(
      (g) => g.dbId == raw?.trim().toLowerCase(),
      orElse: () => StoryGradient.violetPulse,
    );
  }
}

/// Supported single-reaction emojis on stories.
const List<String> kStoryReactionEmojis = ['❤️', '😂', '🔥', '😭', '👀', '💜'];

/// A single 24-hour text story item.
class CampusStory {
  const CampusStory({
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
    this.hasViewed = false,
    this.myReaction,
    this.viewCount = 0,
    this.reactionCounts = const <String, int>{},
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
  final bool hasViewed;
  final String? myReaction;
  final int viewCount;
  final Map<String, int> reactionCounts;

  bool get isExpired => !expiresAt.isAfter(DateTime.now());

  CampusStory copyWith({
    bool? hasViewed,
    String? myReaction,
    bool clearMyReaction = false,
    int? viewCount,
    Map<String, int>? reactionCounts,
  }) {
    return CampusStory(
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
      hasViewed: hasViewed ?? this.hasViewed,
      myReaction: clearMyReaction ? null : (myReaction ?? this.myReaction),
      viewCount: viewCount ?? this.viewCount,
      reactionCounts: reactionCounts ?? this.reactionCounts,
    );
  }
}

/// Group of active stories belonging to one student for the Home story row.
class StoryAuthorGroup {
  const StoryAuthorGroup({
    required this.authorId,
    required this.authorName,
    required this.authorEmoji,
    required this.authorCollege,
    required this.authorVerified,
    required this.isOwn,
    required this.stories,
    this.authorHandle,
    this.authorAvatarUrl,
  });

  final String authorId;
  final String authorName;
  final String? authorHandle;
  final String authorEmoji;
  final String? authorAvatarUrl;
  final String authorCollege;
  final bool authorVerified;
  final bool isOwn;
  final List<CampusStory> stories;

  bool get hasUnseen => !isOwn && stories.any((s) => !s.hasViewed);
}

/// Viewer entry visible exclusively to the story author.
class StoryViewer {
  const StoryViewer({
    required this.viewerId,
    required this.name,
    required this.emojiAvatar,
    required this.viewedAt,
    this.handle,
    this.avatarUrl,
    this.reactionEmoji,
  });

  final String viewerId;
  final String name;
  final String? handle;
  final String emojiAvatar;
  final String? avatarUrl;
  final String? reactionEmoji;
  final DateTime viewedAt;
}

/// Result returned when replying to a story into the existing 1-on-1 chat system.
class StoryReplyResult {
  const StoryReplyResult({
    required this.conversationId,
    required this.messageId,
    required this.sentAt,
    required this.storyText,
    required this.storyMood,
  });

  final String conversationId;
  final String messageId;
  final DateTime sentAt;
  final String storyText;
  final String storyMood;
}
