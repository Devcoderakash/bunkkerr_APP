// Models for Hackathon Team Finder, Crews (3-6), and Privacy-First Circle Check-ins.

class HackathonApplicant {
  const HackathonApplicant({
    required this.applicantId,
    required this.name,
    required this.emojiAvatar,
    required this.skills,
    required this.note,
    required this.status,
    this.handle,
  });

  final String applicantId;
  final String name;
  final String? handle;
  final String emojiAvatar;
  final List<String> skills;
  final String note;
  final String status;
}

class HackathonTeamRequest {
  const HackathonTeamRequest({
    required this.id,
    required this.creatorId,
    required this.creatorName,
    required this.creatorEmoji,
    required this.creatorCollege,
    required this.creatorYear,
    required this.creatorSkills,
    required this.hackathonName,
    required this.skillsNeeded,
    required this.teamSize,
    required this.description,
    required this.contactMethod,
    required this.myJoinStatus,
    required this.applicants,
    required this.createdAt,
    this.creatorHandle,
  });

  final String id;
  final String creatorId;
  final String creatorName;
  final String? creatorHandle;
  final String creatorEmoji;
  final String creatorCollege;
  final String creatorYear;
  final List<String> creatorSkills;
  final String hackathonName;
  final List<String> skillsNeeded;
  final int teamSize;
  final String description;
  final String contactMethod;
  final String myJoinStatus;
  final List<HackathonApplicant> applicants;
  final DateTime createdAt;
}

class CrewSummary {
  const CrewSummary({
    required this.id,
    required this.name,
    required this.avatarEmoji,
    required this.weeklyChallenge,
    required this.challengeProgress,
    required this.myRole,
    required this.myStatus,
    required this.memberCount,
    required this.invitedCount,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String avatarEmoji;
  final String weeklyChallenge;
  final int challengeProgress;
  final String myRole;
  final String myStatus;
  final int memberCount;
  final int invitedCount;
  final DateTime createdAt;

  bool get isInvited => myStatus == 'invited';
  bool get isReadyGroup => memberCount >= 3 && memberCount <= 6;
}

class CrewMemberInfo {
  const CrewMemberInfo({
    required this.userId,
    required this.name,
    required this.emojiAvatar,
    required this.role,
    required this.status,
    this.handle,
  });

  final String userId;
  final String name;
  final String? handle;
  final String emojiAvatar;
  final String role;
  final String status;
}

class CrewChatMessage {
  const CrewChatMessage({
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

class CrewDetail {
  const CrewDetail({
    required this.id,
    required this.name,
    required this.avatarEmoji,
    required this.weeklyChallenge,
    required this.challengeProgress,
    required this.members,
    required this.messages,
  });

  final String id;
  final String name;
  final String avatarEmoji;
  final String weeklyChallenge;
  final int challengeProgress;
  final List<CrewMemberInfo> members;
  final List<CrewChatMessage> messages;
}

enum CircleLocation {
  library('library', 'Library', '📚'),
  canteen('canteen', 'Canteen', '🧋'),
  classroom('classroom', 'Classroom', '🏫'),
  ground('ground', 'Ground', '🏟️'),
  hostel('hostel', 'Hostel Common', '🛋️'),
  other('other', 'Other', '📍');

  const CircleLocation(this.dbKey, this.label, this.emoji);

  final String dbKey;
  final String label;
  final String emoji;

  static CircleLocation parse(String? raw) {
    return CircleLocation.values.firstWhere(
      (l) => l.dbKey == raw?.trim().toLowerCase(),
      orElse: () => CircleLocation.other,
    );
  }
}

enum CheckinVisibility {
  nobody('nobody', 'Nobody (Private)'),
  buddies('buddies', 'Buddies'),
  crew('crew', 'Selected Crew');

  const CheckinVisibility(this.dbKey, this.label);

  final String dbKey;
  final String label;

  static CheckinVisibility parse(String? raw) {
    return CheckinVisibility.values.firstWhere(
      (v) => v.dbKey == raw?.trim().toLowerCase(),
      orElse: () => CheckinVisibility.nobody,
    );
  }
}

class CircleCheckin {
  const CircleCheckin({
    required this.userId,
    required this.name,
    required this.emojiAvatar,
    required this.location,
    required this.visibility,
    required this.ghostMode,
    required this.expiresAt,
    required this.updatedAt,
    this.handle,
    this.note,
    this.crewId,
  });

  final String userId;
  final String name;
  final String? handle;
  final String emojiAvatar;
  final CircleLocation location;
  final String? note;
  final CheckinVisibility visibility;
  final String? crewId;
  final bool ghostMode;
  final DateTime expiresAt;
  final DateTime updatedAt;
}

class CheckinJoinPing {
  const CheckinJoinPing({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.senderEmoji,
    required this.message,
    required this.status,
    required this.createdAt,
    this.senderHandle,
  });

  final String id;
  final String senderId;
  final String senderName;
  final String? senderHandle;
  final String senderEmoji;
  final String message;
  final String status;
  final DateTime createdAt;
}
