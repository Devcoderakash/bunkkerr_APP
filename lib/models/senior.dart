import 'plan_type.dart';
import 'senior_topic.dart';
import 'student.dart';

/// Verified campus senior mentor profile returned by `get_seniors` / `get_senior`.
class Senior {
  const Senior({
    required this.id,
    required this.name,
    required this.emojiAvatar,
    this.avatarUrl,
    required this.college,
    required this.branch,
    required this.year,
    required this.gender,
    required this.bio,
    required this.topics,
    required this.isVerified,
    required this.helpedCount,
    required this.availability,
    required this.isAvailableNow,
  });

  final String id;
  final String name;
  final String emojiAvatar;
  final String? avatarUrl;
  final String college;
  final String branch;
  final String year;
  final String gender;
  final String bio;
  final List<SeniorTopic> topics;
  final bool isVerified;
  final int helpedCount;
  final String availability;
  final bool isAvailableNow;

  factory Senior.fromMap(Map<String, dynamic> map) {
    final rawTopics = map['topics'];
    final topics = rawTopics is List
        ? rawTopics.map((e) => SeniorTopic.fromName(e.toString())).toList()
        : const <SeniorTopic>[];
    return Senior(
      id: (map['user_id'] ?? map['id'] ?? '').toString(),
      name: map['name']?.toString() ?? 'Senior',
      emojiAvatar: map['emoji_avatar']?.toString() ?? '🎓',
      avatarUrl: map['avatar_url']?.toString(),
      college: map['college']?.toString() ?? 'Campus',
      branch: map['branch']?.toString() ?? 'General',
      year: map['year']?.toString() ?? '4th',
      gender: map['gender']?.toString() ?? 'Prefer not to say',
      bio: map['bio']?.toString() ?? '',
      topics: topics,
      isVerified: map['is_verified'] == true,
      helpedCount: (map['helped_count'] as num?)?.toInt() ?? 0,
      availability: map['availability']?.toString() ?? 'Weekdays',
      isAvailableNow: map['is_available_now'] == true,
    );
  }

  /// Adapts this senior profile into a [Student] for reuse with ChatService & BlockService.
  Student toStudent() {
    return Student(
      id: id,
      name: name,
      college: college,
      year: year,
      gender: gender,
      bio: bio,
      emojiAvatar: emojiAvatar,
      avatarUrl: avatarUrl,
      planType: PlanType.study,
      planNote: availability,
      isVerified: isVerified,
      mutualInterests: topics.map((t) => t.label).toList(),
    );
  }
}
