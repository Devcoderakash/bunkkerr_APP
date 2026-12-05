enum SafeWalkStatus {
  active('active', 'Walking now'),
  arrived('arrived', 'Arrived safely'),
  missedAlertSent('missed_alert_sent', 'Check-in missed • Alert sent'),
  cancelled('cancelled', 'Cancelled'),
  reviewed('reviewed', 'Reviewed');

  const SafeWalkStatus(this.key, this.label);
  final String key;
  final String label;

  static SafeWalkStatus fromKey(String raw) {
    for (final s in SafeWalkStatus.values) {
      if (s.key == raw) return s;
    }
    return SafeWalkStatus.active;
  }
}

class SafeWalkSession {
  const SafeWalkSession({
    required this.id,
    required this.walkerId,
    required this.trustedBuddyId,
    required this.peerName,
    required this.peerEmoji,
    required this.destination,
    required this.expectedArrivalAt,
    required this.status,
    this.alertSentAt,
    this.completedAt,
    required this.createdAt,
    this.isIncomingWatch = false,
  });

  final String id;
  final String walkerId;
  final String trustedBuddyId;
  final String peerName;
  final String peerEmoji;
  final String destination;
  final DateTime expectedArrivalAt;
  final SafeWalkStatus status;
  final DateTime? alertSentAt;
  final DateTime? completedAt;
  final DateTime createdAt;
  final bool isIncomingWatch;

  bool get isOverdue =>
      status == SafeWalkStatus.active &&
      DateTime.now().isAfter(expectedArrivalAt);

  factory SafeWalkSession.fromJson(
    Map<String, dynamic> json, {
    bool isIncomingWatch = false,
  }) {
    return SafeWalkSession(
      id: (json['id'] ?? '').toString(),
      walkerId: (json['walker_id'] ?? '').toString(),
      trustedBuddyId: (json['trusted_buddy_id'] ?? '').toString(),
      peerName: (isIncomingWatch
              ? (json['walker_name'] ?? 'Buddy')
              : (json['buddy_name'] ?? 'Trusted buddy'))
          .toString(),
      peerEmoji: (isIncomingWatch
              ? (json['walker_emoji'] ?? '🚶')
              : (json['buddy_emoji'] ?? '🛡️'))
          .toString(),
      destination: (json['destination'] ?? '').toString(),
      expectedArrivalAt:
          DateTime.tryParse((json['expected_arrival_at'] ?? '').toString()) ??
          DateTime.now(),
      status: SafeWalkStatus.fromKey((json['status'] ?? 'active').toString()),
      alertSentAt: DateTime.tryParse((json['alert_sent_at'] ?? '').toString()),
      completedAt: DateTime.tryParse((json['completed_at'] ?? '').toString()),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
      isIncomingWatch: isIncomingWatch,
    );
  }
}

class SosTrustedContact {
  const SosTrustedContact({
    required this.id,
    this.contactUserId,
    required this.contactName,
    this.contactPhone,
    required this.createdAt,
  });

  final String id;
  final String? contactUserId;
  final String contactName;
  final String? contactPhone;
  final DateTime createdAt;

  factory SosTrustedContact.fromJson(Map<String, dynamic> json) {
    return SosTrustedContact(
      id: (json['id'] ?? '').toString(),
      contactUserId: json['contact_user_id'] as String?,
      contactName: (json['contact_name'] ?? '').toString(),
      contactPhone: json['contact_phone'] as String?,
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class SosAlertRecord {
  const SosAlertRecord({
    required this.id,
    required this.userId,
    required this.status,
    required this.shareLocation,
    this.latitude,
    this.longitude,
    this.note = '',
    required this.triggeredAt,
    this.resolvedAt,
    this.senderName,
  });

  final String id;
  final String userId;
  final String status;
  final bool shareLocation;
  final double? latitude;
  final double? longitude;
  final String note;
  final DateTime triggeredAt;
  final DateTime? resolvedAt;
  final String? senderName;

  bool get isActive => status == 'active';

  factory SosAlertRecord.fromJson(Map<String, dynamic> json) {
    return SosAlertRecord(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? '').toString(),
      status: (json['status'] ?? 'active').toString(),
      shareLocation: json['share_location'] as bool? ?? false,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      note: (json['note'] ?? '').toString(),
      triggeredAt:
          DateTime.tryParse((json['triggered_at'] ?? '').toString()) ??
          DateTime.now(),
      resolvedAt: DateTime.tryParse((json['resolved_at'] ?? '').toString()),
      senderName: json['sender_name'] as String?,
    );
  }
}

class SosState {
  const SosState({
    this.contacts = const [],
    this.myAlerts = const [],
    this.peerAlerts = const [],
  });

  final List<SosTrustedContact> contacts;
  final List<SosAlertRecord> myAlerts;
  final List<SosAlertRecord> peerAlerts;
}

class SafeWalkState {
  const SafeWalkState({
    this.myWalks = const [],
    this.watchingWalks = const [],
  });

  final List<SafeWalkSession> myWalks;
  final List<SafeWalkSession> watchingWalks;

  SafeWalkSession? get activeOwnWalk {
    for (final w in myWalks) {
      if (w.status == SafeWalkStatus.active) return w;
    }
    return null;
  }
}

class NotificationPreferences {
  const NotificationPreferences({
    this.followRequests = true,
    this.followAccepted = true,
    this.buddyRequests = true,
    this.messages = true,
    this.storyReplies = true,
    this.planJoinRequests = true,
    this.planApprovals = true,
    this.planReminders = true,
    this.eventReminders = true,
    this.safeWalkAlerts = true,
    this.sosAlerts = true,
    this.dailyDrop = false,
    this.weeklyRecap = true,
  });

  final bool followRequests;
  final bool followAccepted;
  final bool buddyRequests;
  final bool messages;
  final bool storyReplies;
  final bool planJoinRequests;
  final bool planApprovals;
  final bool planReminders;
  final bool eventReminders;
  final bool safeWalkAlerts;
  final bool sosAlerts;
  final bool dailyDrop;
  final bool weeklyRecap;

  NotificationPreferences copyWith({
    bool? followRequests,
    bool? followAccepted,
    bool? buddyRequests,
    bool? messages,
    bool? storyReplies,
    bool? planJoinRequests,
    bool? planApprovals,
    bool? planReminders,
    bool? eventReminders,
    bool? safeWalkAlerts,
    bool? sosAlerts,
    bool? dailyDrop,
    bool? weeklyRecap,
  }) {
    return NotificationPreferences(
      followRequests: followRequests ?? this.followRequests,
      followAccepted: followAccepted ?? this.followAccepted,
      buddyRequests: buddyRequests ?? this.buddyRequests,
      messages: messages ?? this.messages,
      storyReplies: storyReplies ?? this.storyReplies,
      planJoinRequests: planJoinRequests ?? this.planJoinRequests,
      planApprovals: planApprovals ?? this.planApprovals,
      planReminders: planReminders ?? this.planReminders,
      eventReminders: eventReminders ?? this.eventReminders,
      safeWalkAlerts: safeWalkAlerts ?? this.safeWalkAlerts,
      sosAlerts: sosAlerts ?? this.sosAlerts,
      dailyDrop: dailyDrop ?? this.dailyDrop,
      weeklyRecap: weeklyRecap ?? this.weeklyRecap,
    );
  }

  Map<String, dynamic> toJson() => {
    'follow_requests': followRequests,
    'follow_accepted': followAccepted,
    'buddy_requests': buddyRequests,
    'messages': messages,
    'story_replies': storyReplies,
    'plan_join_requests': planJoinRequests,
    'plan_approvals': planApprovals,
    'plan_reminders': planReminders,
    'event_reminders': eventReminders,
    'safe_walk_alerts': safeWalkAlerts,
    'sos_alerts': sosAlerts,
    'daily_drop': dailyDrop,
    'weekly_recap': weeklyRecap,
  };

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    return NotificationPreferences(
      followRequests: json['follow_requests'] as bool? ?? true,
      followAccepted: json['follow_accepted'] as bool? ?? true,
      buddyRequests: json['buddy_requests'] as bool? ?? true,
      messages: json['messages'] as bool? ?? true,
      storyReplies: json['story_replies'] as bool? ?? true,
      planJoinRequests: json['plan_join_requests'] as bool? ?? true,
      planApprovals: json['plan_approvals'] as bool? ?? true,
      planReminders: json['plan_reminders'] as bool? ?? true,
      eventReminders: json['event_reminders'] as bool? ?? true,
      safeWalkAlerts: json['safe_walk_alerts'] as bool? ?? true,
      sosAlerts: json['sos_alerts'] as bool? ?? true,
      dailyDrop: json['daily_drop'] as bool? ?? false,
      weeklyRecap: json['weekly_recap'] as bool? ?? true,
    );
  }
}
