import 'package:flutter/foundation.dart';

import '../models/meetup_plan.dart';
import 'auth_service.dart';
import 'block_service.dart';
import 'engagement_service.dart';
import 'supabase_config.dart';

/// Contract for Phase 3 real-world meetup plans, join requests, group chat, and lifecycle.
abstract interface class MeetupPlanService {
  const factory MeetupPlanService() = _MeetupPlanServiceProxy;

  ValueListenable<int> get changes;

  Future<List<MeetupPlan>> getPlans({
    MeetupCategory? category,
    PlanWhenFilter when = PlanWhenFilter.all,
    DateTime? specificDate,
    String? area,
    bool? freeOnly,
    bool collegeOnly = false,
    bool girlsOnly = false,
    String? query,
  });

  Future<String> createPlan({
    required String title,
    required MeetupCategory category,
    required String description,
    required String venueName,
    required String area,
    required DateTime planDate,
    required String planTime,
    required DateTime startsAt,
    int maxParticipants = 4,
    String costEstimate = 'Free',
    bool isFree = true,
    PlanAudience audience = PlanAudience.college,
    String? branchFilter,
    String? yearFilter,
    bool requireApproval = true,
  });

  Future<List<PlanParticipant>> getParticipantsAndRequests(String planId);
  Future<PlanJoinStatus> requestJoin(String planId, {String message = ''});
  Future<PlanJoinStatus> respondToJoinRequest(
    String planId,
    String userId, {
    required bool accept,
  });
  Future<void> cancelJoinRequest(String planId);
  Future<void> leavePlan(String planId);
  Future<void> removeParticipant(String planId, String userId);
  Future<void> cancelPlan(String planId);
  Future<void> manualCheckIn(String planId);
  Future<void> confirmWeMet(String planId);

  Future<List<PlanChatMessage>> getMessages(String planId);
  Future<PlanChatMessage> sendMessage(String planId, String text);
  void reset();
}

class _MeetupPlanServiceProxy implements MeetupPlanService {
  const _MeetupPlanServiceProxy();

  MeetupPlanService get _delegate => SupabaseConfig.isEnabled
      ? const SupabaseMeetupPlanService()
      : const _DummyMeetupPlanService();

  @override
  ValueListenable<int> get changes => _delegate.changes;

  @override
  Future<List<MeetupPlan>> getPlans({
    MeetupCategory? category,
    PlanWhenFilter when = PlanWhenFilter.all,
    DateTime? specificDate,
    String? area,
    bool? freeOnly,
    bool collegeOnly = false,
    bool girlsOnly = false,
    String? query,
  }) => _delegate.getPlans(
    category: category,
    when: when,
    specificDate: specificDate,
    area: area,
    freeOnly: freeOnly,
    collegeOnly: collegeOnly,
    girlsOnly: girlsOnly,
    query: query,
  );

  @override
  Future<String> createPlan({
    required String title,
    required MeetupCategory category,
    required String description,
    required String venueName,
    required String area,
    required DateTime planDate,
    required String planTime,
    required DateTime startsAt,
    int maxParticipants = 4,
    String costEstimate = 'Free',
    bool isFree = true,
    PlanAudience audience = PlanAudience.college,
    String? branchFilter,
    String? yearFilter,
    bool requireApproval = true,
  }) => _delegate.createPlan(
    title: title,
    category: category,
    description: description,
    venueName: venueName,
    area: area,
    planDate: planDate,
    planTime: planTime,
    startsAt: startsAt,
    maxParticipants: maxParticipants,
    costEstimate: costEstimate,
    isFree: isFree,
    audience: audience,
    branchFilter: branchFilter,
    yearFilter: yearFilter,
    requireApproval: requireApproval,
  );

  @override
  Future<List<PlanParticipant>> getParticipantsAndRequests(String planId) =>
      _delegate.getParticipantsAndRequests(planId);

  @override
  Future<PlanJoinStatus> requestJoin(String planId, {String message = ''}) =>
      _delegate.requestJoin(planId, message: message);

  @override
  Future<PlanJoinStatus> respondToJoinRequest(
    String planId,
    String userId, {
    required bool accept,
  }) => _delegate.respondToJoinRequest(planId, userId, accept: accept);

  @override
  Future<void> cancelJoinRequest(String planId) =>
      _delegate.cancelJoinRequest(planId);

  @override
  Future<void> leavePlan(String planId) => _delegate.leavePlan(planId);

  @override
  Future<void> removeParticipant(String planId, String userId) =>
      _delegate.removeParticipant(planId, userId);

  @override
  Future<void> cancelPlan(String planId) => _delegate.cancelPlan(planId);

  @override
  Future<void> manualCheckIn(String planId) => _delegate.manualCheckIn(planId);

  @override
  Future<void> confirmWeMet(String planId) => _delegate.confirmWeMet(planId);

  @override
  Future<List<PlanChatMessage>> getMessages(String planId) =>
      _delegate.getMessages(planId);

  @override
  Future<PlanChatMessage> sendMessage(String planId, String text) =>
      _delegate.sendMessage(planId, text);

  @override
  void reset() => _delegate.reset();
}

/// Offline / test double with zero fake plans by default & full validation rules.
class _DummyMeetupPlanService implements MeetupPlanService {
  const _DummyMeetupPlanService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  static final List<MeetupPlan> _plans = <MeetupPlan>[];
  static final Map<String, List<PlanParticipant>> _participantsByPlan =
      <String, List<PlanParticipant>>{};
  static final Map<String, List<PlanChatMessage>> _messagesByPlan =
      <String, List<PlanChatMessage>>{};

  static final RegExp _privateVenuePattern = RegExp(
    r'\b(flat|apartment|apt|bhk|bedroom|house\s*no|pg\s*room|private\s*room|residence|villa|home\s*address|my\s*place|my\s*room)\b',
    caseSensitive: false,
  );

  @override
  ValueListenable<int> get changes => _revision;

  void _syncExpired() {
    final now = DateTime.now();
    for (var i = 0; i < _plans.length; i++) {
      final p = _plans[i];
      if ((p.status == PlanStatus.open || p.status == PlanStatus.full) &&
          p.startsAt.isBefore(now.subtract(const Duration(hours: 3)))) {
        _plans[i] = _copyPlan(p, status: PlanStatus.expired);
      }
    }
  }

  MeetupPlan _copyPlan(
    MeetupPlan p, {
    int? acceptedCount,
    int? pendingCount,
    PlanStatus? status,
    PlanJoinStatus? myJoinStatus,
  }) {
    return MeetupPlan(
      id: p.id,
      hostId: p.hostId,
      hostName: p.hostName,
      hostHandle: p.hostHandle,
      hostEmoji: p.hostEmoji,
      hostAvatarUrl: p.hostAvatarUrl,
      hostCollege: p.hostCollege,
      hostVerified: p.hostVerified,
      title: p.title,
      category: p.category,
      description: p.description,
      venueName: p.venueName,
      area: p.area,
      planDate: p.planDate,
      planTime: p.planTime,
      startsAt: p.startsAt,
      maxParticipants: p.maxParticipants,
      acceptedCount: acceptedCount ?? p.acceptedCount,
      pendingCount: pendingCount ?? p.pendingCount,
      costEstimate: p.costEstimate,
      isFree: p.isFree,
      audience: p.audience,
      branchFilter: p.branchFilter,
      yearFilter: p.yearFilter,
      requireApproval: p.requireApproval,
      status: status ?? p.status,
      myJoinStatus: myJoinStatus ?? p.myJoinStatus,
      createdAt: p.createdAt,
    );
  }

  @override
  Future<List<MeetupPlan>> getPlans({
    MeetupCategory? category,
    PlanWhenFilter when = PlanWhenFilter.all,
    DateTime? specificDate,
    String? area,
    bool? freeOnly,
    bool collegeOnly = false,
    bool girlsOnly = false,
    String? query,
  }) async {
    _syncExpired();
    final me = AuthService.offlineUser;
    final uid = me?.id ?? 'me';
    final blocked = const BlockService();
    final areaQ = area?.trim().toLowerCase() ?? '';
    final q = query?.trim().toLowerCase() ?? '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    return _plans.where((p) {
      if (blocked.isBlocked(p.hostId)) return false;
      if (girlsOnly && me?.gender?.toLowerCase() != 'female') {
        throw StateError('girls_only_ineligible');
      }
      if (p.audience == PlanAudience.girlsOnly &&
          p.hostId != uid &&
          me?.gender?.toLowerCase() != 'female') {
        return false;
      }
      if (p.status.isClosed && !p.isMember(uid)) return false;
      if (category != null && p.category != category) return false;
      if (freeOnly != null && p.isFree != freeOnly) return false;
      if (girlsOnly && p.audience != PlanAudience.girlsOnly) return false;
      if (areaQ.isNotEmpty && !p.area.toLowerCase().contains(areaQ)) {
        return false;
      }
      if (q.isNotEmpty &&
          !p.title.toLowerCase().contains(q) &&
          !p.venueName.toLowerCase().contains(q) &&
          !p.area.toLowerCase().contains(q)) {
        return false;
      }
      if (specificDate != null) {
        final d = DateTime(p.planDate.year, p.planDate.month, p.planDate.day);
        final target = DateTime(
          specificDate.year,
          specificDate.month,
          specificDate.day,
        );
        if (d != target) return false;
      } else {
        final d = DateTime(p.planDate.year, p.planDate.month, p.planDate.day);
        if (when == PlanWhenFilter.today && d != today) return false;
        if (when == PlanWhenFilter.tomorrow && d != tomorrow) return false;
        if (when == PlanWhenFilter.weekend &&
            d.weekday != DateTime.saturday &&
            d.weekday != DateTime.sunday) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  @override
  Future<String> createPlan({
    required String title,
    required MeetupCategory category,
    required String description,
    required String venueName,
    required String area,
    required DateTime planDate,
    required String planTime,
    required DateTime startsAt,
    int maxParticipants = 4,
    String costEstimate = 'Free',
    bool isFree = true,
    PlanAudience audience = PlanAudience.college,
    String? branchFilter,
    String? yearFilter,
    bool requireApproval = true,
  }) async {
    final me = AuthService.offlineUser;
    if (me == null) throw StateError('Not authenticated');
    if (!me.isApproved) throw StateError('not_verified');

    final cleanTitle = title.trim();
    final cleanDesc = description.trim();
    final cleanVenue = venueName.trim();
    final cleanArea = area.trim();

    if (cleanTitle.length < 3 || cleanTitle.length > 80) {
      throw StateError('invalid_plan_title');
    }
    if (cleanDesc.isEmpty || cleanDesc.length > 200) {
      throw StateError('invalid_plan_description');
    }
    if (maxParticipants < 2 || maxParticipants > 8) {
      throw StateError('invalid_max_participants');
    }
    if (_privateVenuePattern.hasMatch('$cleanVenue $cleanArea')) {
      throw StateError('private_venue_not_allowed');
    }
    final now = DateTime.now();
    if (startsAt.isBefore(now.subtract(const Duration(minutes: 15)))) {
      throw StateError('plan_date_past');
    }
    if (audience == PlanAudience.girlsOnly &&
        me.gender?.toLowerCase() != 'female') {
      throw StateError('girls_only_ineligible');
    }

    final duplicate = _plans.any(
      (p) =>
          p.hostId == me.id &&
          p.title.toLowerCase() == cleanTitle.toLowerCase() &&
          p.planDate.year == planDate.year &&
          p.planDate.month == planDate.month &&
          p.planDate.day == planDate.day &&
          !p.status.isClosed,
    );
    if (duplicate) throw StateError('duplicate_plan');

    final id = 'plan-${now.microsecondsSinceEpoch}';
    final created = MeetupPlan(
      id: id,
      hostId: me.id,
      hostName: me.name,
      hostHandle: me.handle,
      hostEmoji: me.emojiAvatar,
      hostAvatarUrl: me.avatarUrl,
      hostCollege: me.college,
      hostVerified: me.isApproved,
      title: cleanTitle,
      category: category,
      description: cleanDesc,
      venueName: cleanVenue,
      area: cleanArea,
      planDate: planDate,
      planTime: planTime.trim(),
      startsAt: startsAt,
      maxParticipants: maxParticipants,
      acceptedCount: 1,
      costEstimate: costEstimate.trim().isEmpty ? 'Free' : costEstimate.trim(),
      isFree: isFree,
      audience: audience,
      branchFilter: branchFilter,
      yearFilter: yearFilter,
      requireApproval: requireApproval,
      status: PlanStatus.open,
      myJoinStatus: PlanJoinStatus.accepted,
      createdAt: now,
    );
    _plans.insert(0, created);
    _participantsByPlan[id] = [
      PlanParticipant(
        userId: me.id,
        name: me.name,
        handle: me.handle,
        emojiAvatar: me.emojiAvatar,
        avatarUrl: me.avatarUrl,
        college: me.college,
        year: me.year,
        branch: me.branch,
        isVerified: me.isApproved,
        status: PlanJoinStatus.accepted,
        createdAt: now,
      ),
    ];
    _messagesByPlan[id] = [
      PlanChatMessage(
        id: 'pm-${now.microsecondsSinceEpoch}',
        senderId: me.id,
        senderName: me.name,
        kind: 'system',
        text: '${me.name} created this plan at $cleanVenue.',
        sentAt: now,
      ),
    ];
    _revision.value++;
    return id;
  }

  @override
  Future<List<PlanParticipant>> getParticipantsAndRequests(
    String planId,
  ) async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    final planIdx = _plans.indexWhere((p) => p.id == planId);
    if (planIdx == -1) return const [];
    final isHost = _plans[planIdx].hostId == uid;
    final list = _participantsByPlan[planId] ?? const [];
    return list
        .where(
          (p) =>
              p.status == PlanJoinStatus.accepted ||
              (p.status == PlanJoinStatus.pending && isHost) ||
              p.userId == uid,
        )
        .toList();
  }

  @override
  Future<PlanJoinStatus> requestJoin(
    String planId, {
    String message = '',
  }) async {
    final me = AuthService.offlineUser;
    if (me == null) throw StateError('Not authenticated');
    final idx = _plans.indexWhere((p) => p.id == planId);
    if (idx == -1) throw StateError('plan_not_found');
    final plan = _plans[idx];
    if (plan.hostId == me.id) throw StateError('cannot_join_own_plan');
    if (plan.status == PlanStatus.full ||
        plan.acceptedCount >= plan.maxParticipants) {
      throw StateError('plan_full');
    }
    if (plan.status.isClosed) throw StateError('plan_closed');

    final list = _participantsByPlan.putIfAbsent(planId, () => []);
    if (list.any(
      (p) => p.userId == me.id && p.status == PlanJoinStatus.removed,
    )) {
      throw StateError('removed_by_host');
    }

    final instant = !plan.requireApproval && plan.audience == PlanAudience.college;
    final next = instant ? PlanJoinStatus.accepted : PlanJoinStatus.pending;
    list.removeWhere((p) => p.userId == me.id);
    list.add(
      PlanParticipant(
        userId: me.id,
        name: me.name,
        handle: me.handle,
        emojiAvatar: me.emojiAvatar,
        college: me.college,
        year: me.year,
        branch: me.branch,
        isVerified: me.isApproved,
        status: next,
        message: message.trim(),
        createdAt: DateTime.now(),
      ),
    );
    if (instant) {
      final newCount = list.where((e) => e.status == PlanJoinStatus.accepted).length;
      _plans[idx] = _copyPlan(
        plan,
        acceptedCount: newCount,
        status: newCount >= plan.maxParticipants ? PlanStatus.full : plan.status,
        myJoinStatus: next,
      );
      _messagesByPlan.putIfAbsent(planId, () => []).add(
        PlanChatMessage(
          id: 'pm-${DateTime.now().microsecondsSinceEpoch}',
          senderName: me.name,
          kind: 'system',
          text: '${me.name} joined the plan.',
          sentAt: DateTime.now(),
        ),
      );
    } else {
      _plans[idx] = _copyPlan(
        plan,
        pendingCount: plan.pendingCount + 1,
        myJoinStatus: next,
      );
    }
    _revision.value++;
    return next;
  }

  @override
  Future<PlanJoinStatus> respondToJoinRequest(
    String planId,
    String userId, {
    required bool accept,
  }) async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    final idx = _plans.indexWhere((p) => p.id == planId);
    if (idx == -1) throw StateError('plan_not_found');
    final plan = _plans[idx];
    if (plan.hostId != uid) throw StateError('forbidden');

    final list = _participantsByPlan[planId] ?? [];
    final pIdx = list.indexWhere((e) => e.userId == userId);
    if (pIdx == -1) return PlanJoinStatus.none;

    if (accept && plan.acceptedCount >= plan.maxParticipants) {
      throw StateError('plan_full');
    }
    final next = accept ? PlanJoinStatus.accepted : PlanJoinStatus.declined;
    final old = list[pIdx];
    list[pIdx] = PlanParticipant(
      userId: old.userId,
      name: old.name,
      handle: old.handle,
      emojiAvatar: old.emojiAvatar,
      college: old.college,
      year: old.year,
      branch: old.branch,
      isVerified: old.isVerified,
      status: next,
      message: old.message,
      createdAt: old.createdAt,
    );

    final accepted = list.where((e) => e.status == PlanJoinStatus.accepted).length;
    final pending = list.where((e) => e.status == PlanJoinStatus.pending).length;
    _plans[idx] = _copyPlan(
      plan,
      acceptedCount: accepted,
      pendingCount: pending,
      status: accepted >= plan.maxParticipants ? PlanStatus.full : PlanStatus.open,
    );
    if (accept) {
      _messagesByPlan.putIfAbsent(planId, () => []).add(
        PlanChatMessage(
          id: 'pm-${DateTime.now().microsecondsSinceEpoch}',
          senderName: old.name,
          kind: 'system',
          text: '${old.name} joined the plan.',
          sentAt: DateTime.now(),
        ),
      );
    }
    _revision.value++;
    return next;
  }

  @override
  Future<void> cancelJoinRequest(String planId) => leavePlan(planId);

  @override
  Future<void> leavePlan(String planId) async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    final idx = _plans.indexWhere((p) => p.id == planId);
    if (idx == -1) return;
    final plan = _plans[idx];
    if (plan.hostId == uid) throw StateError('host_cannot_leave');

    final list = _participantsByPlan[planId] ?? [];
    list.removeWhere((e) => e.userId == uid);
    final accepted = list.where((e) => e.status == PlanJoinStatus.accepted).length;
    _plans[idx] = _copyPlan(
      plan,
      acceptedCount: accepted,
      status: plan.status == PlanStatus.full ? PlanStatus.open : plan.status,
      myJoinStatus: PlanJoinStatus.left,
    );
    _revision.value++;
  }

  @override
  Future<void> removeParticipant(String planId, String userId) async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    final idx = _plans.indexWhere((p) => p.id == planId);
    if (idx == -1) return;
    final plan = _plans[idx];
    if (plan.hostId != uid) throw StateError('forbidden');
    final list = _participantsByPlan[planId] ?? [];
    final pIdx = list.indexWhere((e) => e.userId == userId);
    if (pIdx != -1) {
      final old = list[pIdx];
      list[pIdx] = PlanParticipant(
        userId: old.userId,
        name: old.name,
        handle: old.handle,
        emojiAvatar: old.emojiAvatar,
        college: old.college,
        year: old.year,
        isVerified: old.isVerified,
        status: PlanJoinStatus.removed,
        createdAt: old.createdAt,
      );
    }
    final accepted = list.where((e) => e.status == PlanJoinStatus.accepted).length;
    _plans[idx] = _copyPlan(
      plan,
      acceptedCount: accepted,
      status: plan.status == PlanStatus.full ? PlanStatus.open : plan.status,
    );
    _revision.value++;
  }

  @override
  Future<void> cancelPlan(String planId) async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    final idx = _plans.indexWhere((p) => p.id == planId);
    if (idx == -1) return;
    if (_plans[idx].hostId != uid) throw StateError('forbidden');
    _plans[idx] = _copyPlan(_plans[idx], status: PlanStatus.cancelled);
    _messagesByPlan.putIfAbsent(planId, () => []).add(
      PlanChatMessage(
        id: 'pm-${DateTime.now().microsecondsSinceEpoch}',
        senderName: 'Host',
        kind: 'system',
        text: 'Plan cancelled by host. Chat is now read-only.',
        sentAt: DateTime.now(),
      ),
    );
    _revision.value++;
  }

  @override
  Future<void> manualCheckIn(String planId) async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    final list = _participantsByPlan[planId] ?? [];
    final pIdx = list.indexWhere(
      (e) => e.userId == uid && e.status == PlanJoinStatus.accepted,
    );
    if (pIdx == -1) throw StateError('not_participant');
    final old = list[pIdx];
    list[pIdx] = PlanParticipant(
      userId: old.userId,
      name: old.name,
      handle: old.handle,
      emojiAvatar: old.emojiAvatar,
      college: old.college,
      year: old.year,
      isVerified: old.isVerified,
      status: old.status,
      checkedInAt: DateTime.now(),
      confirmedMet: old.confirmedMet,
      createdAt: old.createdAt,
    );
    _revision.value++;
  }

  @override
  Future<void> confirmWeMet(String planId) async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    final idx = _plans.indexWhere((p) => p.id == planId);
    if (idx == -1) return;
    final list = _participantsByPlan[planId] ?? [];
    final pIdx = list.indexWhere(
      (e) => e.userId == uid && e.status == PlanJoinStatus.accepted,
    );
    if (pIdx == -1) throw StateError('not_participant');
    final old = list[pIdx];
    list[pIdx] = PlanParticipant(
      userId: old.userId,
      name: old.name,
      handle: old.handle,
      emojiAvatar: old.emojiAvatar,
      college: old.college,
      year: old.year,
      isVerified: old.isVerified,
      status: old.status,
      checkedInAt: old.checkedInAt,
      confirmedMet: true,
      createdAt: old.createdAt,
    );
    final metCount = list
        .where((e) => e.status == PlanJoinStatus.accepted && e.confirmedMet)
        .length;
    if (metCount >= 2) {
      _plans[idx] = _copyPlan(_plans[idx], status: PlanStatus.completed);
    }
    _revision.value++;
    await const EngagementService().recordVerifiedAuraEvent(
      'confirmed_meetup',
      referenceId: planId,
    );
  }

  @override
  Future<List<PlanChatMessage>> getMessages(String planId) async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    final idx = _plans.indexWhere((p) => p.id == planId);
    if (idx == -1 || !_plans[idx].isMember(uid)) {
      throw StateError('forbidden');
    }
    return List<PlanChatMessage>.from(_messagesByPlan[planId] ?? const []);
  }

  @override
  Future<PlanChatMessage> sendMessage(String planId, String text) async {
    final me = AuthService.offlineUser;
    if (me == null) throw StateError('Not authenticated');
    final idx = _plans.indexWhere((p) => p.id == planId);
    if (idx == -1 || !_plans[idx].isMember(me.id)) {
      throw StateError('forbidden');
    }
    if (_plans[idx].status.isClosed) throw StateError('plan_chat_closed');

    final msg = PlanChatMessage(
      id: 'pm-${DateTime.now().microsecondsSinceEpoch}',
      senderId: me.id,
      senderName: me.name,
      kind: 'user',
      text: text.trim(),
      sentAt: DateTime.now(),
    );
    _messagesByPlan.putIfAbsent(planId, () => []).add(msg);
    _revision.value++;
    return msg;
  }

  @override
  void reset() {
    _plans.clear();
    _participantsByPlan.clear();
    _messagesByPlan.clear();
    _revision.value++;
  }
}

/// Live Supabase Postgres implementation of Phase 3 meetup plans & group chat.
class SupabaseMeetupPlanService implements MeetupPlanService {
  const SupabaseMeetupPlanService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);

  static void resetCache() {
    _revision.value++;
  }

  @override
  ValueListenable<int> get changes => _revision;

  String _isoDateOnly(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  @override
  Future<List<MeetupPlan>> getPlans({
    MeetupCategory? category,
    PlanWhenFilter when = PlanWhenFilter.all,
    DateTime? specificDate,
    String? area,
    bool? freeOnly,
    bool collegeOnly = false,
    bool girlsOnly = false,
    String? query,
  }) async {
    await SupabaseBlockService.ensureSynced();
    final res = await SupabaseConfig.client.rpc(
      'get_meetup_plans',
      params: <String, dynamic>{
        'p_category': category?.dbKey,
        'p_when': when == PlanWhenFilter.date ? 'all' : when.name,
        if (specificDate != null) 'p_date': _isoDateOnly(specificDate),
        'p_area': area?.trim(),
        'p_free_only': freeOnly,
        'p_college_only': collegeOnly,
        'p_girls_only': girlsOnly,
        'p_query': query?.trim(),
      },
    );
    if (res is! List) return const [];
    final blocked = const BlockService();
    return res
        .whereType<Map>()
        .map((r) {
          final m = Map<String, dynamic>.from(r);
          return MeetupPlan(
            id: m['id'].toString(),
            hostId: m['host_id'].toString(),
            hostName: m['host_name']?.toString() ?? 'Student',
            hostHandle: m['host_handle']?.toString(),
            hostEmoji: m['host_emoji']?.toString() ?? '🪩',
            hostAvatarUrl: m['host_avatar_url']?.toString(),
            hostCollege: m['host_college']?.toString() ?? 'Campus',
            hostVerified: m['host_verified'] == true,
            title: m['title']?.toString() ?? '',
            category: MeetupCategory.parse(m['category']?.toString()),
            description: m['description']?.toString() ?? '',
            venueName: m['venue_name']?.toString() ?? '',
            area: m['area']?.toString() ?? '',
            planDate:
                DateTime.tryParse(m['plan_date']?.toString() ?? '') ??
                DateTime.now(),
            planTime: m['plan_time']?.toString() ?? '',
            startsAt:
                DateTime.tryParse(m['starts_at']?.toString() ?? '')?.toLocal() ??
                DateTime.now(),
            maxParticipants: (m['max_participants'] as num?)?.toInt() ?? 4,
            acceptedCount: (m['accepted_count'] as num?)?.toInt() ?? 1,
            pendingCount: (m['pending_count'] as num?)?.toInt() ?? 0,
            costEstimate: m['cost_estimate']?.toString() ?? 'Free',
            isFree: m['is_free'] != false,
            audience: PlanAudience.parse(m['audience']?.toString()),
            branchFilter: m['branch_filter']?.toString(),
            yearFilter: m['year_filter']?.toString(),
            requireApproval: m['require_approval'] != false,
            status: PlanStatus.parse(m['status']?.toString()),
            myJoinStatus: PlanJoinStatus.parse(m['my_join_status']?.toString()),
            createdAt:
                DateTime.tryParse(m['created_at']?.toString() ?? '')?.toLocal() ??
                DateTime.now(),
          );
        })
        .where((p) => !blocked.isBlocked(p.hostId))
        .toList();
  }

  @override
  Future<String> createPlan({
    required String title,
    required MeetupCategory category,
    required String description,
    required String venueName,
    required String area,
    required DateTime planDate,
    required String planTime,
    required DateTime startsAt,
    int maxParticipants = 4,
    String costEstimate = 'Free',
    bool isFree = true,
    PlanAudience audience = PlanAudience.college,
    String? branchFilter,
    String? yearFilter,
    bool requireApproval = true,
  }) async {
    final res = await SupabaseConfig.client.rpc(
      'create_meetup_plan',
      params: <String, dynamic>{
        'p_title': title.trim(),
        'p_category': category.dbKey,
        'p_description': description.trim(),
        'p_venue_name': venueName.trim(),
        'p_area': area.trim(),
        'p_plan_date': _isoDateOnly(planDate),
        'p_plan_time': planTime.trim(),
        'p_starts_at': startsAt.toUtc().toIso8601String(),
        'p_max_participants': maxParticipants.clamp(2, 8),
        'p_cost_estimate': costEstimate.trim().isEmpty
            ? 'Free'
            : costEstimate.trim(),
        'p_is_free': isFree,
        'p_audience': audience.dbKey,
        'p_branch_filter': branchFilter?.trim(),
        'p_year_filter': yearFilter?.trim(),
        'p_require_approval': requireApproval,
      },
    );
    _revision.value++;
    return res.toString();
  }

  @override
  Future<List<PlanParticipant>> getParticipantsAndRequests(
    String planId,
  ) async {
    final res = await SupabaseConfig.client.rpc(
      'get_plan_participants_and_requests',
      params: <String, dynamic>{'p_plan_id': planId},
    );
    if (res is! List) return const [];
    final blocked = const BlockService();
    return res
        .whereType<Map>()
        .map((r) {
          final m = Map<String, dynamic>.from(r);
          return PlanParticipant(
            userId: m['user_id'].toString(),
            name: m['name']?.toString() ?? 'Student',
            handle: m['handle']?.toString(),
            emojiAvatar: m['emoji_avatar']?.toString() ?? '🪩',
            avatarUrl: m['avatar_url']?.toString(),
            college: m['college']?.toString() ?? 'Campus',
            year: m['year']?.toString() ?? '1st',
            branch: m['branch']?.toString(),
            isVerified: m['is_verified'] == true,
            status: PlanJoinStatus.parse(m['status']?.toString()),
            message: m['message']?.toString() ?? '',
            checkedInAt: DateTime.tryParse(
              m['checked_in_at']?.toString() ?? '',
            )?.toLocal(),
            confirmedMet: m['confirmed_met'] == true,
            createdAt:
                DateTime.tryParse(m['created_at']?.toString() ?? '')?.toLocal() ??
                DateTime.now(),
          );
        })
        .where((p) => !blocked.isBlocked(p.userId))
        .toList();
  }

  @override
  Future<PlanJoinStatus> requestJoin(
    String planId, {
    String message = '',
  }) async {
    final res = await SupabaseConfig.client.rpc(
      'request_join_plan',
      params: <String, dynamic>{
        'p_plan_id': planId,
        'p_message': message.trim(),
      },
    );
    _revision.value++;
    return PlanJoinStatus.parse(res?.toString());
  }

  @override
  Future<PlanJoinStatus> respondToJoinRequest(
    String planId,
    String userId, {
    required bool accept,
  }) async {
    final res = await SupabaseConfig.client.rpc(
      'respond_plan_join',
      params: <String, dynamic>{
        'p_plan_id': planId,
        'p_user_id': userId,
        'p_accept': accept,
      },
    );
    _revision.value++;
    return PlanJoinStatus.parse(res?.toString());
  }

  Future<void> _updateParticipation(
    String planId,
    String action, {
    String? targetUserId,
  }) async {
    await SupabaseConfig.client.rpc(
      'update_plan_participation',
      params: <String, dynamic>{
        'p_plan_id': planId,
        'p_action': action,
        'p_target_user_id': ?targetUserId,
      },
    );
    _revision.value++;
  }

  @override
  Future<void> cancelJoinRequest(String planId) =>
      _updateParticipation(planId, 'cancel_request');

  @override
  Future<void> leavePlan(String planId) => _updateParticipation(planId, 'leave');

  @override
  Future<void> removeParticipant(String planId, String userId) =>
      _updateParticipation(planId, 'remove_participant', targetUserId: userId);

  @override
  Future<void> cancelPlan(String planId) =>
      _updateParticipation(planId, 'cancel_plan');

  @override
  Future<void> manualCheckIn(String planId) =>
      _updateParticipation(planId, 'checkin');

  @override
  Future<void> confirmWeMet(String planId) async {
    await _updateParticipation(planId, 'confirm_met');
    await const EngagementService().recordVerifiedAuraEvent(
      'confirmed_meetup',
      referenceId: planId,
    );
  }

  @override
  Future<List<PlanChatMessage>> getMessages(String planId) async {
    final res = await SupabaseConfig.client.rpc(
      'get_plan_messages',
      params: <String, dynamic>{'p_plan_id': planId},
    );
    if (res is! List) return const [];
    return res.whereType<Map>().map((r) {
      final m = Map<String, dynamic>.from(r);
      return PlanChatMessage(
        id: m['id'].toString(),
        senderId: m['sender_id']?.toString(),
        senderName: m['sender_name']?.toString() ?? 'System',
        kind: m['kind']?.toString() ?? 'user',
        text: m['text']?.toString() ?? '',
        sentAt:
            DateTime.tryParse(m['sent_at']?.toString() ?? '')?.toLocal() ??
            DateTime.now(),
      );
    }).toList();
  }

  @override
  Future<PlanChatMessage> sendMessage(String planId, String text) async {
    final res = await SupabaseConfig.client.rpc(
      'send_plan_message',
      params: <String, dynamic>{'p_plan_id': planId, 'p_text': text.trim()},
    );
    final row = res is List && res.isNotEmpty && res.first is Map
        ? Map<String, dynamic>.from(res.first as Map)
        : <String, dynamic>{};
    _revision.value++;
    return PlanChatMessage(
      id: row['id']?.toString() ?? '',
      senderId: row['sender_id']?.toString(),
      senderName: row['sender_name']?.toString() ?? 'You',
      kind: row['kind']?.toString() ?? 'user',
      text: row['text']?.toString() ?? text.trim(),
      sentAt:
          DateTime.tryParse(row['sent_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  @override
  void reset() {
    resetCache();
  }
}
