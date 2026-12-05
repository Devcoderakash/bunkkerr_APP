import '../theme/app_theme.dart';

/// Current campus vibe states supported across Home and Vibe Match.
enum StudentVibeType {
  studying('studying', 'Studying', '🎧', CandyTone.lavender),
  chilling('chilling', 'Chilling', '🪩', CandyTone.mint),
  exploring('exploring', 'Exploring', '🧭', CandyTone.sky),
  hungry('hungry', 'Hungry', '🧋', CandyTone.peach),
  bored('bored', 'Bored', '🫠', CandyTone.pink),
  lookingForCompany('looking_for_company', 'Looking for company', '👋', CandyTone.lavender);

  const StudentVibeType(this.dbKey, this.label, this.emoji, this.tone);

  final String dbKey;
  final String label;
  final String emoji;
  final CandyTone tone;

  static StudentVibeType? tryParse(String? raw) {
    final norm = raw?.trim().toLowerCase();
    if (norm == null || norm.isEmpty) return null;
    for (final v in StudentVibeType.values) {
      if (v.dbKey == norm) return v;
    }
    return null;
  }
}

/// Single active vibe selected by the signed-in student.
class UserVibe {
  const UserVibe({
    required this.vibe,
    required this.updatedAt,
    this.note,
  });

  final StudentVibeType vibe;
  final String? note;
  final DateTime updatedAt;
}

/// Real server-scored Vibe Match recommendation with concrete shared-signal explanations.
class VibeMatchSuggestion {
  const VibeMatchSuggestion({
    required this.id,
    required this.name,
    required this.emojiAvatar,
    required this.college,
    required this.year,
    required this.isVerified,
    required this.mutualCount,
    required this.sharedInterests,
    required this.matchReasons,
    required this.matchScore,
    this.handle,
    this.avatarUrl,
    this.branch,
    this.currentVibe,
    this.vibeNote,
  });

  final String id;
  final String? handle;
  final String name;
  final String emojiAvatar;
  final String? avatarUrl;
  final String college;
  final String year;
  final String? branch;
  final bool isVerified;
  final StudentVibeType? currentVibe;
  final String? vibeNote;
  final int mutualCount;
  final List<String> sharedInterests;
  final List<String> matchReasons;
  final int matchScore;

  String get primaryReason => matchReasons.isNotEmpty
      ? matchReasons.first
      : 'Verified student on your campus';
}
