import 'senior.dart';
import 'senior_topic.dart';

/// Answer written by a verified senior mentor, returned by `get_answers`.
class Answer {
  const Answer({
    required this.id,
    this.questionId = '',
    required this.senior,
    required this.text,
    required this.createdAt,
    required this.upvotes,
    this.isUpvotedByMe = false,
  });

  final String id;
  final String questionId;
  final Senior senior;
  final String text;
  final DateTime createdAt;
  final int upvotes;
  final bool isUpvotedByMe;

  factory Answer.fromMap(Map<String, dynamic> map) {
    final parsedDate = DateTime.tryParse(map['created_at']?.toString() ?? '');
    final rawTopics = map['mentor_topics'];
    final topics = rawTopics is List
        ? rawTopics.map((e) => SeniorTopic.fromName(e.toString())).toList()
        : const <SeniorTopic>[];
    final senior = Senior(
      id: (map['author_id'] ?? map['mentor_id'] ?? '').toString(),
      name: map['mentor_name']?.toString() ?? 'Senior',
      emojiAvatar: map['mentor_emoji']?.toString() ?? '🎓',
      avatarUrl: map['mentor_avatar_url']?.toString(),
      college: map['mentor_college']?.toString() ?? 'Campus',
      branch: map['mentor_branch']?.toString() ?? 'General',
      year: map['mentor_year']?.toString() ?? '4th',
      gender: map['mentor_gender']?.toString() ?? 'Prefer not to say',
      bio: map['mentor_bio']?.toString() ?? '',
      topics: topics,
      isVerified: map['mentor_is_verified'] == true,
      helpedCount: (map['mentor_helped_count'] as num?)?.toInt() ?? 0,
      availability: map['mentor_availability']?.toString() ?? 'Weekdays',
      isAvailableNow: map['mentor_is_available_now'] == true,
    );

    return Answer(
      id: map['id']?.toString() ?? '',
      questionId: map['question_id']?.toString() ?? '',
      senior: senior,
      text: (map['body'] ?? map['text'] ?? '').toString(),
      createdAt: parsedDate?.toLocal() ?? DateTime.now(),
      upvotes: (map['upvotes_count'] ?? map['upvotes']) is num
          ? ((map['upvotes_count'] ?? map['upvotes']) as num).toInt()
          : 0,
      isUpvotedByMe: map['is_upvoted'] == true,
    );
  }

  Answer copyWith({
    String? id,
    String? questionId,
    Senior? senior,
    String? text,
    DateTime? createdAt,
    int? upvotes,
    bool? isUpvotedByMe,
  }) {
    return Answer(
      id: id ?? this.id,
      questionId: questionId ?? this.questionId,
      senior: senior ?? this.senior,
      text: text ?? this.text,
      createdAt: createdAt ?? this.createdAt,
      upvotes: upvotes ?? this.upvotes,
      isUpvotedByMe: isUpvotedByMe ?? this.isUpvotedByMe,
    );
  }
}
