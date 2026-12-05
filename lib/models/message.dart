/// Represents a single message inside a one-to-one chat conversation.
class Message {
  const Message({
    required this.id,
    required this.senderId,
    required this.text,
    required this.sentAt,
    required this.isRead,
    this.replyStoryId,
    this.replyStoryText,
    this.replyStoryMood,
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime sentAt;
  final bool isRead;
  final String? replyStoryId;
  final String? replyStoryText;
  final String? replyStoryMood;

  bool get hasStoryReply =>
      replyStoryText != null && replyStoryText!.trim().isNotEmpty;

  Message copyWith({
    String? id,
    String? senderId,
    String? text,
    DateTime? sentAt,
    bool? isRead,
    String? replyStoryId,
    String? replyStoryText,
    String? replyStoryMood,
  }) {
    return Message(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      text: text ?? this.text,
      sentAt: sentAt ?? this.sentAt,
      isRead: isRead ?? this.isRead,
      replyStoryId: replyStoryId ?? this.replyStoryId,
      replyStoryText: replyStoryText ?? this.replyStoryText,
      replyStoryMood: replyStoryMood ?? this.replyStoryMood,
    );
  }
}
