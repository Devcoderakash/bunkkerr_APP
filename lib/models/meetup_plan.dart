import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Phase 3 discovery categories for real campus & city meetup plans.
enum MeetupCategory {
  cafeFood('cafe_food', 'Cafe / Food', '🧋', CandyTone.peach),
  movies('movies', 'Movies', '🎬', CandyTone.pink),
  cityExplore('city_explore', 'City Explore', '🧭', CandyTone.sky),
  events('events', 'Events', '🪩', CandyTone.lavender),
  hackathons('hackathons', 'Hackathons', '👾', CandyTone.lavender),
  study('study', 'Study', '🎧', CandyTone.mint),
  sportsGaming('sports_gaming', 'Sports / Gaming', '⚡', CandyTone.peach),
  other('other', 'Other', '✨', CandyTone.sky);

  const MeetupCategory(this.dbKey, this.label, this.emoji, this.tone);

  final String dbKey;
  final String label;
  final String emoji;
  final CandyTone tone;

  static MeetupCategory parse(String? raw) {
    final norm = raw?.trim().toLowerCase();
    return MeetupCategory.values.firstWhere(
      (c) => c.dbKey == norm,
      orElse: () => MeetupCategory.other,
    );
  }
}

enum PlanAudience {
  college('college', 'My College', Icons.school_rounded),
  followers('followers', 'Followers', Icons.people_rounded),
  buddies('buddies', 'Buddies', Icons.handshake_rounded),
  girlsOnly('girls_only', 'Girls Only', Icons.verified_user_rounded);

  const PlanAudience(this.dbKey, this.label, this.icon);

  final String dbKey;
  final String label;
  final IconData icon;

  static PlanAudience parse(String? raw) {
    return PlanAudience.values.firstWhere(
      (a) => a.dbKey == raw?.trim().toLowerCase(),
      orElse: () => PlanAudience.college,
    );
  }
}

enum PlanStatus {
  open,
  full,
  cancelled,
  completed,
  expired;

  static PlanStatus parse(String? raw) {
    return PlanStatus.values.firstWhere(
      (s) => s.name == raw?.trim().toLowerCase(),
      orElse: () => PlanStatus.open,
    );
  }

  String get label => switch (this) {
    PlanStatus.open => 'Open',
    PlanStatus.full => 'Full',
    PlanStatus.cancelled => 'Cancelled',
    PlanStatus.completed => 'Completed',
    PlanStatus.expired => 'Expired',
  };

  bool get isClosed =>
      this == PlanStatus.cancelled ||
      this == PlanStatus.completed ||
      this == PlanStatus.expired;
}

enum PlanJoinStatus {
  none,
  pending,
  accepted,
  declined,
  left,
  removed;

  static PlanJoinStatus parse(String? raw) {
    return PlanJoinStatus.values.firstWhere(
      (s) => s.name == raw?.trim().toLowerCase(),
      orElse: () => PlanJoinStatus.none,
    );
  }
}

enum PlanWhenFilter { all, today, tomorrow, weekend, date }

class MeetupPlan {
  const MeetupPlan({
    required this.id,
    required this.hostId,
    required this.hostName,
    required this.hostEmoji,
    required this.hostCollege,
    required this.hostVerified,
    required this.title,
    required this.category,
    required this.description,
    required this.venueName,
    required this.area,
    required this.planDate,
    required this.planTime,
    required this.startsAt,
    required this.maxParticipants,
    required this.acceptedCount,
    required this.costEstimate,
    required this.isFree,
    required this.audience,
    required this.requireApproval,
    required this.status,
    required this.myJoinStatus,
    required this.createdAt,
    this.hostHandle,
    this.hostAvatarUrl,
    this.pendingCount = 0,
    this.branchFilter,
    this.yearFilter,
  });

  final String id;
  final String hostId;
  final String hostName;
  final String? hostHandle;
  final String hostEmoji;
  final String? hostAvatarUrl;
  final String hostCollege;
  final bool hostVerified;
  final String title;
  final MeetupCategory category;
  final String description;
  final String venueName;
  final String area;
  final DateTime planDate;
  final String planTime;
  final DateTime startsAt;
  final int maxParticipants;
  final int acceptedCount;
  final int pendingCount;
  final String costEstimate;
  final bool isFree;
  final PlanAudience audience;
  final String? branchFilter;
  final String? yearFilter;
  final bool requireApproval;
  final PlanStatus status;
  final PlanJoinStatus myJoinStatus;
  final DateTime createdAt;

  int get spotsRemaining => (maxParticipants - acceptedCount).clamp(0, maxParticipants);
  bool isHost(String uid) => hostId == uid;
  bool isMember(String uid) =>
      hostId == uid || myJoinStatus == PlanJoinStatus.accepted;
}

class PlanParticipant {
  const PlanParticipant({
    required this.userId,
    required this.name,
    required this.emojiAvatar,
    required this.college,
    required this.year,
    required this.isVerified,
    required this.status,
    required this.createdAt,
    this.handle,
    this.avatarUrl,
    this.branch,
    this.message = '',
    this.checkedInAt,
    this.confirmedMet = false,
  });

  final String userId;
  final String name;
  final String? handle;
  final String emojiAvatar;
  final String? avatarUrl;
  final String college;
  final String year;
  final String? branch;
  final bool isVerified;
  final PlanJoinStatus status;
  final String message;
  final DateTime? checkedInAt;
  final bool confirmedMet;
  final DateTime createdAt;
}

class PlanChatMessage {
  const PlanChatMessage({
    required this.id,
    required this.senderName,
    required this.kind,
    required this.text,
    required this.sentAt,
    this.senderId,
  });

  final String id;
  final String? senderId;
  final String senderName;
  final String kind;
  final String text;
  final DateTime sentAt;

  bool get isSystem => kind == 'system';
}
