import '../models/plan_type.dart';
import '../models/today_plan.dart';
import 'match_service.dart';
import 'supabase_config.dart';
import 'supabase_mappers.dart';

/// Contract for managing the logged-in student's "Aaj ka plan".
// TODO: Replace with Supabase later
abstract interface class PlanService {
  const factory PlanService() = _PlanServiceProxy;

  int get streakDays;

  Future<void> savePlan(PlanType type, {String? note});
  Future<TodayPlan?> getTodayPlan();
  Future<void> clearPlan();
}

class _DummyPlanService implements PlanService {
  const _DummyPlanService();

  static TodayPlan? _todayPlan;
  // TODO: Replace with Supabase later
  static const int _dummyStreakDays = 5;

  @override
  int get streakDays => _dummyStreakDays;

  @override
  Future<void> savePlan(PlanType type, {String? note}) async {
    await Future.delayed(const Duration(milliseconds: 500));

    final trimmedNote = note?.trim();
    _todayPlan = TodayPlan(
      planType: type,
      note: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<TodayPlan?> getTodayPlan() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _todayPlan;
  }

  @override
  Future<void> clearPlan() async {
    await Future.delayed(const Duration(milliseconds: 500));
    _todayPlan = null;
  }
}

class _PlanServiceProxy implements PlanService {
  const _PlanServiceProxy();

  PlanService get _delegate => SupabaseConfig.isEnabled
      ? const SupabasePlanService()
      : const _DummyPlanService();

  @override
  int get streakDays => _delegate.streakDays;

  @override
  Future<TodayPlan?> getTodayPlan() => _delegate.getTodayPlan();

  @override
  Future<void> savePlan(PlanType type, {String? note}) =>
      _delegate.savePlan(type, note: note);

  @override
  Future<void> clearPlan() => _delegate.clearPlan();
}

/// Live Supabase Postgres `daily_plans` implementation.
class SupabasePlanService implements PlanService {
  const SupabasePlanService();

  static int _cachedStreakDays = 0;

  static void resetCache() {
    _cachedStreakDays = 0;
  }

  @override
  int get streakDays => _cachedStreakDays;

  @override
  Future<TodayPlan?> getTodayPlan() async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return null;

    final planRow = await SupabaseConfig.client
        .from('daily_plans')
        .select()
        .eq('user_id', uid)
        .eq('plan_date', SupabaseMappers.todayIsoDate())
        .maybeSingle();

    final profileRow = await SupabaseConfig.client
        .from('profiles')
        .select('streak_days, last_plan_date')
        .eq('id', uid)
        .maybeSingle();
    if (profileRow != null) {
      final lastDate = profileRow['last_plan_date']?.toString();
      final today = SupabaseMappers.todayIsoDate();
      final yesterday = SupabaseMappers.isoDateOffset(-1);
      final isActive = lastDate == today || lastDate == yesterday;
      _cachedStreakDays = isActive
          ? ((profileRow['streak_days'] as num?)?.toInt() ?? 0)
          : 0;
    }

    await SupabaseMatchService.syncOverview();

    if (planRow == null) return null;
    final parsedCreated = DateTime.tryParse(
      planRow['created_at']?.toString() ?? '',
    );
    return TodayPlan(
      planType: SupabaseMappers.parsePlanType(planRow['plan_type']?.toString()),
      note: planRow['note']?.toString(),
      createdAt: parsedCreated?.toLocal() ?? DateTime.now(),
    );
  }

  @override
  Future<void> savePlan(PlanType type, {String? note}) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) throw StateError('User must be signed in.');
    final cleanedNote = note?.trim();

    final streakResult = await SupabaseConfig.client.rpc(
      'save_daily_plan',
      params: <String, dynamic>{
        'p_plan_type': type.name,
        'p_note': (cleanedNote != null && cleanedNote.isNotEmpty)
            ? cleanedNote
            : null,
        'p_tz_offset_minutes': DateTime.now().timeZoneOffset.inMinutes,
      },
    );
    if (streakResult is num) {
      _cachedStreakDays = streakResult.toInt();
    }
    await SupabaseMatchService.syncOverview();
  }

  @override
  Future<void> clearPlan() async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return;
    await SupabaseConfig.client
        .from('daily_plans')
        .delete()
        .eq('user_id', uid)
        .eq('plan_date', SupabaseMappers.todayIsoDate());
    await SupabaseMatchService.syncOverview();
  }
}
