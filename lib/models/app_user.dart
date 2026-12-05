/// Represents a Bunkkerrs student user profile.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.college,
    required this.year,
    this.gender,
    required this.isVerified,
    this.verificationStatus,
    this.verifiedAt,
    this.rejectionReason,
    this.handle,
    this.handleChangedAt,
    this.requireFollowApproval = false,
    this.collegeNormalized,
    this.branch,
    this.bio = '',
    this.emojiAvatar = '🪩',
    this.avatarUrl,
    this.interests = const [],
  });

  final String id;
  final String name;
  final String email;
  final String college;
  final String year;
  final String? gender;
  final bool isVerified;
  final String? verificationStatus;
  final DateTime? verifiedAt;
  final String? rejectionReason;
  final String? handle;
  final DateTime? handleChangedAt;
  final bool requireFollowApproval;
  final String? collegeNormalized;
  final String? branch;
  final String bio;
  final String emojiAvatar;
  final String? avatarUrl;
  final List<String> interests;

  /// Canonical verification status ('unverified', 'pending', 'approved', 'rejected').
  String get effectiveVerificationStatus =>
      verificationStatus ?? (isVerified ? 'approved' : 'unverified');

  bool get isApproved =>
      effectiveVerificationStatus == 'approved' && isVerified;
  bool get isPendingReview => effectiveVerificationStatus == 'pending';
  bool get isRejected => effectiveVerificationStatus == 'rejected';

  /// Returns a copy of this user with updated fields.
  AppUser copyWith({
    String? id,
    String? name,
    String? email,
    String? college,
    String? year,
    String? gender,
    bool clearGender = false,
    bool? isVerified,
    String? verificationStatus,
    DateTime? verifiedAt,
    String? rejectionReason,
    bool clearRejectionReason = false,
    String? handle,
    DateTime? handleChangedAt,
    bool? requireFollowApproval,
    String? collegeNormalized,
    String? branch,
    String? bio,
    String? emojiAvatar,
    String? avatarUrl,
    bool clearAvatarUrl = false,
    List<String>? interests,
  }) {
    return AppUser(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      college: college ?? this.college,
      year: year ?? this.year,
      gender: clearGender ? null : (gender ?? this.gender),
      isVerified: isVerified ?? this.isVerified,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      rejectionReason: clearRejectionReason
          ? null
          : (rejectionReason ?? this.rejectionReason),
      handle: handle ?? this.handle,
      handleChangedAt: handleChangedAt ?? this.handleChangedAt,
      requireFollowApproval:
          requireFollowApproval ?? this.requireFollowApproval,
      collegeNormalized: collegeNormalized ?? this.collegeNormalized,
      branch: branch ?? this.branch,
      bio: bio ?? this.bio,
      emojiAvatar: emojiAvatar ?? this.emojiAvatar,
      avatarUrl: clearAvatarUrl ? null : (avatarUrl ?? this.avatarUrl),
      interests: interests ?? this.interests,
    );
  }
}
