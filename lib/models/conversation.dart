import 'student.dart';

/// Represents a chat thread between the current user and another [Student].
class Conversation {
  const Conversation({
    required this.id,
    required this.student,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.unreadCount,
  });

  final String id;
  final Student student;
  final String lastMessage;
  final DateTime lastMessageAt;
  final int unreadCount;

  Conversation copyWith({
    String? id,
    Student? student,
    String? lastMessage,
    DateTime? lastMessageAt,
    int? unreadCount,
  }) {
    return Conversation(
      id: id ?? this.id,
      student: student ?? this.student,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}
