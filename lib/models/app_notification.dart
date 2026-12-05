/// Category for in-app Bunkkerrs notifications.
enum AppNotificationType {
  chat,
  buddyRequest,
  buddyAccepted,
  followRequest,
  event,
  quest,
  safeWalkAlert,
  sosAlert,
}

/// Represents a single entry in the notification panel or floating bar.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.isRead = false,
    this.conversationId,
    this.studentId,
    this.eventId,
    this.avatarEmoji,
    this.avatarUrl,
  });

  final String id;
  final String title;
  final String body;
  final AppNotificationType type;
  final DateTime createdAt;
  final bool isRead;
  final String? conversationId;
  final String? studentId;
  final String? eventId;
  final String? avatarEmoji;
  final String? avatarUrl;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      type: type,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      conversationId: conversationId,
      studentId: studentId,
      eventId: eventId,
      avatarEmoji: avatarEmoji,
      avatarUrl: avatarUrl,
    );
  }
}
