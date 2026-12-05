import 'plan_type.dart';

/// Represents another college student matched for today's plan.
class Student {
  const Student({
    required this.id,
    required this.name,
    required this.college,
    required this.year,
    required this.gender,
    required this.bio,
    required this.emojiAvatar,
    this.avatarUrl,
    required this.planType,
    this.planNote,
    required this.isVerified,
    required this.mutualInterests,
  });

  final String id;
  final String name;
  final String college;
  final String year;
  final String gender;
  final String bio;
  final String emojiAvatar;
  final String? avatarUrl;
  final PlanType planType;
  final String? planNote;
  final bool isVerified;
  final List<String> mutualInterests;
}
