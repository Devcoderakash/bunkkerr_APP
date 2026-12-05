import 'senior.dart';

/// Status of a 1-on-1 chat request between a student and a senior mentor.
enum MentorRequestStatus {
  pending,
  accepted,
  declined;

  static MentorRequestStatus fromName(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    for (final s in MentorRequestStatus.values) {
      if (s.name == normalized) return s;
    }
    return MentorRequestStatus.pending;
  }
}

/// Perspective of a mentor request returned by `get_my_requests`.
enum MentorRequestDirection {
  outgoing,
  incoming;

  static MentorRequestDirection fromName(String? raw) {
    return raw?.trim().toLowerCase() == 'incoming'
        ? MentorRequestDirection.incoming
        : MentorRequestDirection.outgoing;
  }
}

/// 1-on-1 chat request record (outgoing or incoming).
class MentorRequest {
  const MentorRequest({
    required this.id,
    this.juniorId = '',
    this.mentorId = '',
    required this.senior,
    required this.message,
    required this.status,
    this.direction = MentorRequestDirection.outgoing,
    this.conversationId,
    required this.createdAt,
    this.respondedAt,
  });

  final String id;
  final String juniorId;
  final String mentorId;
  final Senior senior;
  final String message;
  final MentorRequestStatus status;
  final MentorRequestDirection direction;
  final String? conversationId;
  final DateTime createdAt;
  final DateTime? respondedAt;

  String get otherName => senior.name;
  String get otherEmoji => senior.emojiAvatar;
  String get otherYear => senior.year;
  String? get otherAvatarUrl => senior.avatarUrl;
  String get otherUserId => senior.id;

  factory MentorRequest.fromMap(Map<String, dynamic> map) {
    final created = DateTime.tryParse(map['created_at']?.toString() ?? '');
    final responded = DateTime.tryParse(map['responded_at']?.toString() ?? '');
    final otherId = (map['other_user_id'] ?? map['mentor_id'] ?? '').toString();
    final otherSenior = Senior(
      id: otherId,
      name: map['other_name']?.toString() ?? 'Student',
      emojiAvatar: map['other_emoji']?.toString() ?? '🎓',
      avatarUrl: map['other_avatar_url']?.toString(),
      college: 'Campus',
      branch: '',
      year: map['other_year']?.toString() ?? '3rd',
      gender: 'Prefer not to say',
      bio: '',
      topics: const [],
      isVerified: true,
      helpedCount: 0,
      availability: '',
      isAvailableNow: false,
    );

    return MentorRequest(
      id: map['id']?.toString() ?? '',
      juniorId: map['junior_id']?.toString() ?? '',
      mentorId: map['mentor_id']?.toString() ?? '',
      senior: otherSenior,
      message: map['message']?.toString() ?? '',
      status: MentorRequestStatus.fromName(map['status']?.toString()),
      direction: MentorRequestDirection.fromName(map['direction']?.toString()),
      conversationId: map['conversation_id']?.toString(),
      createdAt: created?.toLocal() ?? DateTime.now(),
      respondedAt: responded?.toLocal(),
    );
  }

  MentorRequest copyWith({
    String? id,
    String? juniorId,
    String? mentorId,
    Senior? senior,
    String? message,
    MentorRequestStatus? status,
    MentorRequestDirection? direction,
    String? conversationId,
    DateTime? createdAt,
    DateTime? respondedAt,
  }) {
    return MentorRequest(
      id: id ?? this.id,
      juniorId: juniorId ?? this.juniorId,
      mentorId: mentorId ?? this.mentorId,
      senior: senior ?? this.senior,
      message: message ?? this.message,
      status: status ?? this.status,
      direction: direction ?? this.direction,
      conversationId: conversationId ?? this.conversationId,
      createdAt: createdAt ?? this.createdAt,
      respondedAt: respondedAt ?? this.respondedAt,
    );
  }
}
