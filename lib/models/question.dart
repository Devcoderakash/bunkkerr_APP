import 'answer.dart';
import 'senior_topic.dart';

/// Campus Q&A question returned by `get_questions`.
class Question {
  const Question({
    required this.id,
    this.authorId = '',
    required this.authorName,
    required this.authorEmoji,
    required this.topic,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.upvotes,
    this.answersCount,
    required this.answers,
    this.isUpvotedByMe = false,
  });

  final String id;
  final String authorId;
  final String authorName;
  final String authorEmoji;
  final SeniorTopic topic;
  final String title;
  final String body;
  final DateTime createdAt;
  final int upvotes;
  final int? answersCount;
  final List<Answer> answers;
  final bool isUpvotedByMe;

  int get resolvedAnswersCount => answersCount ?? answers.length;

  factory Question.fromMap(Map<String, dynamic> map) {
    final parsedDate = DateTime.tryParse(map['created_at']?.toString() ?? '');
    return Question(
      id: map['id']?.toString() ?? '',
      authorId: map['author_id']?.toString() ?? '',
      authorName: map['author_name']?.toString() ?? 'Student',
      authorEmoji: map['author_emoji']?.toString() ?? '😎',
      topic: SeniorTopic.fromName(map['topic']?.toString()),
      title: map['title']?.toString() ?? '',
      body: map['body']?.toString() ?? '',
      createdAt: parsedDate?.toLocal() ?? DateTime.now(),
      upvotes: (map['upvotes_count'] ?? map['upvotes'] as num?) is num
          ? ((map['upvotes_count'] ?? map['upvotes']) as num).toInt()
          : 0,
      answersCount: (map['answers_count'] as num?)?.toInt(),
      answers: const [],
      isUpvotedByMe: map['is_upvoted'] == true,
    );
  }

  Question copyWith({
    String? id,
    String? authorId,
    String? authorName,
    String? authorEmoji,
    SeniorTopic? topic,
    String? title,
    String? body,
    DateTime? createdAt,
    int? upvotes,
    int? answersCount,
    List<Answer>? answers,
    bool? isUpvotedByMe,
  }) {
    return Question(
      id: id ?? this.id,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorEmoji: authorEmoji ?? this.authorEmoji,
      topic: topic ?? this.topic,
      title: title ?? this.title,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      upvotes: upvotes ?? this.upvotes,
      answersCount: answersCount ?? this.answersCount,
      answers: answers ?? this.answers,
      isUpvotedByMe: isUpvotedByMe ?? this.isUpvotedByMe,
    );
  }
}
