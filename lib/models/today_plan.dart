import 'plan_type.dart';

/// Represents the user's selected plan for today.
class TodayPlan {
  const TodayPlan({required this.planType, this.note, required this.createdAt});

  final PlanType planType;
  final String? note;
  final DateTime createdAt;
}
