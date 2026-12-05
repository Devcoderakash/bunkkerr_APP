import 'senior_topic.dart';

/// Application status of the signed-in user's mentor profile.
enum MentorStatus {
  none,
  pending,
  approved,
  rejected;

  static MentorStatus fromName(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    for (final status in MentorStatus.values) {
      if (status.name == normalized) return status;
    }
    return MentorStatus.none;
  }
}

/// Signed-in user's own `mentor_profiles` state from Supabase.
class MyMentorProfile {
  const MyMentorProfile({
    required this.status,
    this.branch = '',
    this.topics = const [],
    this.bio = '',
    this.availability = 'Weekdays',
    this.isAvailableNow = false,
  });

  final MentorStatus status;
  final String branch;
  final List<SeniorTopic> topics;
  final String bio;
  final String availability;
  final bool isAvailableNow;

  factory MyMentorProfile.fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      return const MyMentorProfile(status: MentorStatus.none);
    }
    final rawTopics = map['topics'];
    final parsedTopics = rawTopics is List
        ? rawTopics.map((e) => SeniorTopic.fromName(e.toString())).toList()
        : const <SeniorTopic>[];
    return MyMentorProfile(
      status: MentorStatus.fromName(map['status']?.toString()),
      branch: map['branch']?.toString() ?? '',
      topics: parsedTopics,
      bio: map['bio']?.toString() ?? '',
      availability: map['availability']?.toString() ?? 'Weekdays',
      isAvailableNow: map['is_available_now'] == true,
    );
  }
}
