import 'package:flutter/foundation.dart';

import '../models/community_models.dart';
import '../models/event.dart';
import '../models/event_category.dart';
import 'auth_service.dart';
import 'block_service.dart';
import 'supabase_config.dart';

/// Unified Phase 3 community service:
/// Organizer Event Submissions & Reminders, Hackathon Team Finder, Crews (3-6), & Circle Check-ins.
abstract interface class CommunityService {
  const factory CommunityService() = _CommunityServiceProxy;

  ValueListenable<int> get changes;

  // Organizer Event Submissions & Reminders
  Future<String> submitEvent({
    required String title,
    required String description,
    required String category,
    required String venue,
    required DateTime dateTime,
    required String organizer,
    String? registrationUrl,
    String? posterUrl,
    bool isFree = true,
    int price = 0,
    bool isGirlsOnly = false,
  });
  Future<List<Event>> getApprovedSubmittedEvents();
  Future<Set<String>> getMyReminderKeys();
  Future<bool> toggleEventReminder(String eventKey, DateTime eventDate);

  // Hackathon Team Finder
  Future<List<HackathonTeamRequest>> getHackathonTeams();
  Future<String> createHackathonTeam({
    required String hackathonName,
    required List<String> skillsNeeded,
    required int teamSize,
    required String description,
    required String contactMethod,
  });
  Future<void> applyHackathonTeam(String requestId, {String note = ''});
  Future<void> respondHackathonApplicant(
    String requestId,
    String applicantId, {
    required bool accept,
  });

  // Crews (3-6 private friend groups)
  Future<List<CrewSummary>> getMyCrews();
  Future<String> createCrew({
    required String name,
    required String avatarEmoji,
    required String weeklyChallenge,
  });
  Future<void> inviteToCrew(String crewId, String userId);
  Future<void> respondCrewInvite(String crewId, {required bool accept});
  Future<void> removeCrewMember(String crewId, String userId);
  Future<CrewDetail> getCrewDetail(String crewId);
  Future<void> sendCrewMessage(String crewId, String text);

  // Privacy-first Manual Circle Check-ins (zero GPS)
  Future<CircleCheckin?> getMyCheckin();
  Future<void> upsertCheckin({
    required CircleLocation location,
    String? note,
    CheckinVisibility visibility = CheckinVisibility.nobody,
    String? crewId,
    bool ghostMode = false,
    int durationHours = 2,
  });
  Future<void> clearMyCheckin();
  Future<List<CircleCheckin>> getCircleCheckins();
  Future<void> sendJoinPing(String targetUserId, {String message = 'Join me?'});
  Future<List<CheckinJoinPing>> getIncomingJoinPings();
  Future<void> respondJoinPing(String pingId, {required bool accept});

  void reset();
}

class _CommunityServiceProxy implements CommunityService {
  const _CommunityServiceProxy();

  CommunityService get _delegate => SupabaseConfig.isEnabled
      ? const SupabaseCommunityService()
      : const _DummyCommunityService();

  @override
  ValueListenable<int> get changes => _delegate.changes;

  @override
  Future<String> submitEvent({
    required String title,
    required String description,
    required String category,
    required String venue,
    required DateTime dateTime,
    required String organizer,
    String? registrationUrl,
    String? posterUrl,
    bool isFree = true,
    int price = 0,
    bool isGirlsOnly = false,
  }) => _delegate.submitEvent(
    title: title,
    description: description,
    category: category,
    venue: venue,
    dateTime: dateTime,
    organizer: organizer,
    registrationUrl: registrationUrl,
    posterUrl: posterUrl,
    isFree: isFree,
    price: price,
    isGirlsOnly: isGirlsOnly,
  );

  @override
  Future<List<Event>> getApprovedSubmittedEvents() =>
      _delegate.getApprovedSubmittedEvents();

  @override
  Future<Set<String>> getMyReminderKeys() => _delegate.getMyReminderKeys();

  @override
  Future<bool> toggleEventReminder(String eventKey, DateTime eventDate) =>
      _delegate.toggleEventReminder(eventKey, eventDate);

  @override
  Future<List<HackathonTeamRequest>> getHackathonTeams() =>
      _delegate.getHackathonTeams();

  @override
  Future<String> createHackathonTeam({
    required String hackathonName,
    required List<String> skillsNeeded,
    required int teamSize,
    required String description,
    required String contactMethod,
  }) => _delegate.createHackathonTeam(
    hackathonName: hackathonName,
    skillsNeeded: skillsNeeded,
    teamSize: teamSize,
    description: description,
    contactMethod: contactMethod,
  );

  @override
  Future<void> applyHackathonTeam(String requestId, {String note = ''}) =>
      _delegate.applyHackathonTeam(requestId, note: note);

  @override
  Future<void> respondHackathonApplicant(
    String requestId,
    String applicantId, {
    required bool accept,
  }) =>
      _delegate.respondHackathonApplicant(requestId, applicantId, accept: accept);

  @override
  Future<List<CrewSummary>> getMyCrews() => _delegate.getMyCrews();

  @override
  Future<String> createCrew({
    required String name,
    required String avatarEmoji,
    required String weeklyChallenge,
  }) => _delegate.createCrew(
    name: name,
    avatarEmoji: avatarEmoji,
    weeklyChallenge: weeklyChallenge,
  );

  @override
  Future<void> inviteToCrew(String crewId, String userId) =>
      _delegate.inviteToCrew(crewId, userId);

  @override
  Future<void> respondCrewInvite(String crewId, {required bool accept}) =>
      _delegate.respondCrewInvite(crewId, accept: accept);

  @override
  Future<void> removeCrewMember(String crewId, String userId) =>
      _delegate.removeCrewMember(crewId, userId);

  @override
  Future<CrewDetail> getCrewDetail(String crewId) =>
      _delegate.getCrewDetail(crewId);

  @override
  Future<void> sendCrewMessage(String crewId, String text) =>
      _delegate.sendCrewMessage(crewId, text);

  @override
  Future<CircleCheckin?> getMyCheckin() => _delegate.getMyCheckin();

  @override
  Future<void> upsertCheckin({
    required CircleLocation location,
    String? note,
    CheckinVisibility visibility = CheckinVisibility.nobody,
    String? crewId,
    bool ghostMode = false,
    int durationHours = 2,
  }) => _delegate.upsertCheckin(
    location: location,
    note: note,
    visibility: visibility,
    crewId: crewId,
    ghostMode: ghostMode,
    durationHours: durationHours,
  );

  @override
  Future<void> clearMyCheckin() => _delegate.clearMyCheckin();

  @override
  Future<List<CircleCheckin>> getCircleCheckins() =>
      _delegate.getCircleCheckins();

  @override
  Future<void> sendJoinPing(
    String targetUserId, {
    String message = 'Join me?',
  }) => _delegate.sendJoinPing(targetUserId, message: message);

  @override
  Future<List<CheckinJoinPing>> getIncomingJoinPings() =>
      _delegate.getIncomingJoinPings();

  @override
  Future<void> respondJoinPing(String pingId, {required bool accept}) =>
      _delegate.respondJoinPing(pingId, accept: accept);

  @override
  void reset() => _delegate.reset();
}

/// Offline / test double with zero fake pre-seeded records.
class _DummyCommunityService implements CommunityService {
  const _DummyCommunityService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  static final Set<String> _reminders = <String>{};
  static final List<HackathonTeamRequest> _teams = <HackathonTeamRequest>[];
  static final List<_CrewRecord> _crews = <_CrewRecord>[];
  static final Map<String, CircleCheckin> _checkins = <String, CircleCheckin>{};
  static final List<CheckinJoinPing> _pings = <CheckinJoinPing>[];

  @override
  ValueListenable<int> get changes => _revision;

  @override
  Future<String> submitEvent({
    required String title,
    required String description,
    required String category,
    required String venue,
    required DateTime dateTime,
    required String organizer,
    String? registrationUrl,
    String? posterUrl,
    bool isFree = true,
    int price = 0,
    bool isGirlsOnly = false,
  }) async {
    final me = AuthService.offlineUser;
    if (me == null || !me.isApproved) throw StateError('not_verified');
    if (dateTime.isBefore(DateTime.now().subtract(const Duration(minutes: 15)))) {
      throw StateError('event_date_past');
    }
    return 'sub-${DateTime.now().microsecondsSinceEpoch}';
  }

  @override
  Future<List<Event>> getApprovedSubmittedEvents() async => const [];

  @override
  Future<Set<String>> getMyReminderKeys() async => Set<String>.from(_reminders);

  @override
  Future<bool> toggleEventReminder(String eventKey, DateTime eventDate) async {
    final added = !_reminders.contains(eventKey);
    if (added) {
      _reminders.add(eventKey);
    } else {
      _reminders.remove(eventKey);
    }
    _revision.value++;
    return added;
  }

  @override
  Future<List<HackathonTeamRequest>> getHackathonTeams() async =>
      List<HackathonTeamRequest>.unmodifiable(_teams);

  @override
  Future<String> createHackathonTeam({
    required String hackathonName,
    required List<String> skillsNeeded,
    required int teamSize,
    required String description,
    required String contactMethod,
  }) async {
    final me = AuthService.offlineUser;
    if (me == null || !me.isApproved) throw StateError('not_verified');
    if (teamSize < 2 || teamSize > 8) throw StateError('invalid_team_size');
    final now = DateTime.now();
    final id = 'hack-${now.microsecondsSinceEpoch}';
    _teams.insert(
      0,
      HackathonTeamRequest(
        id: id,
        creatorId: me.id,
        creatorName: me.name,
        creatorHandle: me.handle,
        creatorEmoji: me.emojiAvatar,
        creatorCollege: me.college,
        creatorYear: me.year,
        creatorSkills: me.interests,
        hackathonName: hackathonName.trim(),
        skillsNeeded: skillsNeeded,
        teamSize: teamSize,
        description: description.trim(),
        contactMethod: contactMethod.trim(),
        myJoinStatus: 'none',
        applicants: const [],
        createdAt: now,
      ),
    );
    _revision.value++;
    return id;
  }

  @override
  Future<void> applyHackathonTeam(String requestId, {String note = ''}) async {
    final me = AuthService.offlineUser;
    if (me == null || !me.isApproved) throw StateError('not_verified');
    final idx = _teams.indexWhere((t) => t.id == requestId);
    if (idx == -1) return;
    final t = _teams[idx];
    if (t.creatorId == me.id) throw StateError('invalid_target');
    _teams[idx] = HackathonTeamRequest(
      id: t.id,
      creatorId: t.creatorId,
      creatorName: t.creatorName,
      creatorHandle: t.creatorHandle,
      creatorEmoji: t.creatorEmoji,
      creatorCollege: t.creatorCollege,
      creatorYear: t.creatorYear,
      creatorSkills: t.creatorSkills,
      hackathonName: t.hackathonName,
      skillsNeeded: t.skillsNeeded,
      teamSize: t.teamSize,
      description: t.description,
      contactMethod: t.contactMethod,
      myJoinStatus: 'pending',
      applicants: [
        ...t.applicants,
        HackathonApplicant(
          applicantId: me.id,
          name: me.name,
          handle: me.handle,
          emojiAvatar: me.emojiAvatar,
          skills: me.interests,
          note: note.trim(),
          status: 'pending',
        ),
      ],
      createdAt: t.createdAt,
    );
    _revision.value++;
  }

  @override
  Future<void> respondHackathonApplicant(
    String requestId,
    String applicantId, {
    required bool accept,
  }) async {
    final idx = _teams.indexWhere((t) => t.id == requestId);
    if (idx == -1) return;
    final t = _teams[idx];
    _teams[idx] = HackathonTeamRequest(
      id: t.id,
      creatorId: t.creatorId,
      creatorName: t.creatorName,
      creatorHandle: t.creatorHandle,
      creatorEmoji: t.creatorEmoji,
      creatorCollege: t.creatorCollege,
      creatorYear: t.creatorYear,
      creatorSkills: t.creatorSkills,
      hackathonName: t.hackathonName,
      skillsNeeded: t.skillsNeeded,
      teamSize: t.teamSize,
      description: t.description,
      contactMethod: t.contactMethod,
      myJoinStatus: t.myJoinStatus,
      applicants: [
        for (final a in t.applicants)
          if (a.applicantId == applicantId)
            HackathonApplicant(
              applicantId: a.applicantId,
              name: a.name,
              handle: a.handle,
              emojiAvatar: a.emojiAvatar,
              skills: a.skills,
              note: a.note,
              status: accept ? 'accepted' : 'declined',
            )
          else
            a,
      ],
      createdAt: t.createdAt,
    );
    _revision.value++;
  }

  @override
  Future<List<CrewSummary>> getMyCrews() async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    return _crews
        .where((c) => c.members.any((m) => m.userId == uid && m.status != 'declined'))
        .map((c) {
          final meRow = c.members.firstWhere((m) => m.userId == uid);
          return CrewSummary(
            id: c.id,
            name: c.name,
            avatarEmoji: c.avatarEmoji,
            weeklyChallenge: c.weeklyChallenge,
            challengeProgress: 0,
            myRole: meRow.role,
            myStatus: meRow.status,
            memberCount: c.members.where((m) => m.status == 'accepted').length,
            invitedCount: c.members.where((m) => m.status == 'invited').length,
            createdAt: c.createdAt,
          );
        })
        .toList();
  }

  @override
  Future<String> createCrew({
    required String name,
    required String avatarEmoji,
    required String weeklyChallenge,
  }) async {
    final me = AuthService.offlineUser;
    if (me == null || !me.isApproved) throw StateError('not_verified');
    final cleanName = name.trim();
    if (cleanName.length < 2) throw StateError('invalid_crew_name');
    final now = DateTime.now();
    final id = 'crew-${now.microsecondsSinceEpoch}';
    _crews.insert(
      0,
      _CrewRecord(
        id: id,
        name: cleanName,
        avatarEmoji: avatarEmoji.trim().isEmpty ? '🪩' : avatarEmoji.trim(),
        weeklyChallenge: weeklyChallenge.trim(),
        createdAt: now,
        members: [
          CrewMemberInfo(
            userId: me.id,
            name: me.name,
            handle: me.handle,
            emojiAvatar: me.emojiAvatar,
            role: 'owner',
            status: 'accepted',
          ),
        ],
        messages: [
          CrewChatMessage(
            id: 'cm-${now.microsecondsSinceEpoch}',
            senderName: me.name,
            kind: 'system',
            text: '${me.name} created the crew.',
            sentAt: now,
          ),
        ],
      ),
    );
    _revision.value++;
    return id;
  }

  @override
  Future<void> inviteToCrew(String crewId, String userId) async {
    final idx = _crews.indexWhere((c) => c.id == crewId);
    if (idx == -1) throw StateError('forbidden');
    final crew = _crews[idx];
    if (crew.members.where((m) => m.status != 'declined').length >= 6) {
      throw StateError('crew_full');
    }
    crew.members.removeWhere((m) => m.userId == userId);
    crew.members.add(
      CrewMemberInfo(
        userId: userId,
        name: 'Invited Student',
        emojiAvatar: '🪩',
        role: 'member',
        status: 'invited',
      ),
    );
    _revision.value++;
  }

  @override
  Future<void> respondCrewInvite(String crewId, {required bool accept}) async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    final crew = _crews.where((c) => c.id == crewId).firstOrNull;
    if (crew == null) return;
    final mIdx = crew.members.indexWhere((m) => m.userId == uid);
    if (mIdx == -1) return;
    final old = crew.members[mIdx];
    crew.members[mIdx] = CrewMemberInfo(
      userId: old.userId,
      name: old.name,
      handle: old.handle,
      emojiAvatar: old.emojiAvatar,
      role: old.role,
      status: accept ? 'accepted' : 'declined',
    );
    _revision.value++;
  }

  @override
  Future<void> removeCrewMember(String crewId, String userId) async {
    final crew = _crews.where((c) => c.id == crewId).firstOrNull;
    crew?.members.removeWhere((m) => m.userId == userId);
    _revision.value++;
  }

  @override
  Future<CrewDetail> getCrewDetail(String crewId) async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    final crew = _crews.where((c) => c.id == crewId).firstOrNull;
    if (crew == null ||
        !crew.members.any((m) => m.userId == uid && m.status == 'accepted')) {
      throw StateError('forbidden');
    }
    return CrewDetail(
      id: crew.id,
      name: crew.name,
      avatarEmoji: crew.avatarEmoji,
      weeklyChallenge: crew.weeklyChallenge,
      challengeProgress: 0,
      members: List<CrewMemberInfo>.unmodifiable(crew.members),
      messages: List<CrewChatMessage>.unmodifiable(crew.messages),
    );
  }

  @override
  Future<void> sendCrewMessage(String crewId, String text) async {
    final me = AuthService.offlineUser;
    final crew = _crews.where((c) => c.id == crewId).firstOrNull;
    if (me == null ||
        crew == null ||
        !crew.members.any((m) => m.userId == me.id && m.status == 'accepted')) {
      throw StateError('forbidden');
    }
    crew.messages.add(
      CrewChatMessage(
        id: 'cm-${DateTime.now().microsecondsSinceEpoch}',
        senderId: me.id,
        senderName: me.name,
        kind: 'user',
        text: text.trim(),
        sentAt: DateTime.now(),
      ),
    );
    _revision.value++;
  }

  @override
  Future<CircleCheckin?> getMyCheckin() async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    final c = _checkins[uid];
    if (c == null || !c.expiresAt.isAfter(DateTime.now())) return null;
    return c;
  }

  @override
  Future<void> upsertCheckin({
    required CircleLocation location,
    String? note,
    CheckinVisibility visibility = CheckinVisibility.nobody,
    String? crewId,
    bool ghostMode = false,
    int durationHours = 2,
  }) async {
    final me = AuthService.offlineUser;
    if (me == null || !me.isApproved) throw StateError('not_verified');
    final now = DateTime.now();
    _checkins[me.id] = CircleCheckin(
      userId: me.id,
      name: me.name,
      handle: me.handle,
      emojiAvatar: me.emojiAvatar,
      location: location,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      visibility: visibility,
      crewId: crewId,
      ghostMode: ghostMode,
      expiresAt: now.add(Duration(hours: durationHours.clamp(1, 6))),
      updatedAt: now,
    );
    _revision.value++;
  }

  @override
  Future<void> clearMyCheckin() async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    _checkins.remove(uid);
    _revision.value++;
  }

  @override
  Future<List<CircleCheckin>> getCircleCheckins() async {
    final uid = AuthService.offlineUser?.id ?? 'me';
    final now = DateTime.now();
    return _checkins.values
        .where(
          (c) =>
              c.userId != uid &&
              !c.ghostMode &&
              c.visibility != CheckinVisibility.nobody &&
              c.expiresAt.isAfter(now),
        )
        .toList();
  }

  @override
  Future<void> sendJoinPing(
    String targetUserId, {
    String message = 'Join me?',
  }) async {
    final me = AuthService.offlineUser;
    if (me == null) throw StateError('Not authenticated');
    final target = _checkins[targetUserId];
    if (target == null ||
        target.ghostMode ||
        target.visibility == CheckinVisibility.nobody ||
        !target.expiresAt.isAfter(DateTime.now())) {
      throw StateError('checkin_unavailable');
    }
    _pings.add(
      CheckinJoinPing(
        id: 'ping-${DateTime.now().microsecondsSinceEpoch}',
        senderId: me.id,
        senderName: me.name,
        senderHandle: me.handle,
        senderEmoji: me.emojiAvatar,
        message: message.trim(),
        status: 'pending',
        createdAt: DateTime.now(),
      ),
    );
    _revision.value++;
  }

  @override
  Future<List<CheckinJoinPing>> getIncomingJoinPings() async =>
      _pings.where((p) => p.status == 'pending').toList();

  @override
  Future<void> respondJoinPing(String pingId, {required bool accept}) async {
    final idx = _pings.indexWhere((p) => p.id == pingId);
    if (idx != -1) {
      final old = _pings[idx];
      _pings[idx] = CheckinJoinPing(
        id: old.id,
        senderId: old.senderId,
        senderName: old.senderName,
        senderHandle: old.senderHandle,
        senderEmoji: old.senderEmoji,
        message: old.message,
        status: accept ? 'accepted' : 'declined',
        createdAt: old.createdAt,
      );
      _revision.value++;
    }
  }

  @override
  void reset() {
    _reminders.clear();
    _teams.clear();
    _crews.clear();
    _checkins.clear();
    _pings.clear();
    _revision.value++;
  }
}

class _CrewRecord {
  _CrewRecord({
    required this.id,
    required this.name,
    required this.avatarEmoji,
    required this.weeklyChallenge,
    required this.createdAt,
    required this.members,
    required this.messages,
  });

  final String id;
  final String name;
  final String avatarEmoji;
  final String weeklyChallenge;
  final DateTime createdAt;
  final List<CrewMemberInfo> members;
  final List<CrewChatMessage> messages;
}

/// Live Supabase Postgres implementation of Phase 3 community features.
class SupabaseCommunityService implements CommunityService {
  const SupabaseCommunityService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);

  static void resetCache() {
    _revision.value++;
  }

  @override
  ValueListenable<int> get changes => _revision;

  EventCategory _mapSubmissionCategory(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'hackathon' => EventCategory.hackathon,
      'festival' || 'fest' => EventCategory.fest,
      'workshop' => EventCategory.workshop,
      'competition' || 'sports' => EventCategory.sports,
      'college' || 'club' => EventCategory.club,
      _ => EventCategory.other,
    };
  }

  @override
  Future<String> submitEvent({
    required String title,
    required String description,
    required String category,
    required String venue,
    required DateTime dateTime,
    required String organizer,
    String? registrationUrl,
    String? posterUrl,
    bool isFree = true,
    int price = 0,
    bool isGirlsOnly = false,
  }) async {
    final res = await SupabaseConfig.client.rpc(
      'submit_event_submission',
      params: <String, dynamic>{
        'p_title': title.trim(),
        'p_description': description.trim(),
        'p_category': category.trim().toLowerCase(),
        'p_venue': venue.trim(),
        'p_date_time': dateTime.toUtc().toIso8601String(),
        'p_organizer': organizer.trim(),
        'p_registration_url': registrationUrl?.trim(),
        'p_poster_url': posterUrl?.trim(),
        'p_is_free': isFree,
        'p_price': price,
        'p_is_girls_only': isGirlsOnly,
      },
    );
    _revision.value++;
    return res.toString();
  }

  @override
  Future<List<Event>> getApprovedSubmittedEvents() async {
    final res = await SupabaseConfig.client.rpc('get_approved_event_submissions');
    if (res is! List) return const [];
    final reminderKeys = await getMyReminderKeys().catchError((_) => <String>{});
    return res.whereType<Map>().map((r) {
      final m = Map<String, dynamic>.from(r);
      final id = m['id'].toString();
      return Event(
        id: id,
        title: m['title']?.toString() ?? '',
        description: m['description']?.toString() ?? '',
        category: _mapSubmissionCategory(m['category']?.toString()),
        organizer: m['organizer']?.toString() ?? '',
        venue: m['venue']?.toString() ?? '',
        dateTime:
            DateTime.tryParse(m['date_time']?.toString() ?? '')?.toLocal() ??
            DateTime.now(),
        isOnline: false,
        isFree: m['is_free'] != false,
        price: (m['price'] as num?)?.toInt() ?? 0,
        registeredCount: 0,
        isRegistered: false,
        isSaved: false,
        isGirlsOnly: m['is_girls_only'] == true,
        registrationUrl: m['registration_url']?.toString(),
        posterUrl: m['poster_url']?.toString(),
        hasReminder: reminderKeys.contains(id),
      );
    }).toList();
  }

  @override
  Future<Set<String>> getMyReminderKeys() async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return const {};
    final rows = await SupabaseConfig.client
        .from('event_reminders')
        .select('event_key')
        .eq('user_id', uid);
    return rows.map((r) => r['event_key'].toString()).toSet();
  }

  @override
  Future<bool> toggleEventReminder(String eventKey, DateTime eventDate) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) throw StateError('Not authenticated');
    final existing = await SupabaseConfig.client
        .from('event_reminders')
        .select('event_key')
        .eq('event_key', eventKey)
        .eq('user_id', uid)
        .maybeSingle();

    if (existing != null) {
      await SupabaseConfig.client
          .from('event_reminders')
          .delete()
          .eq('event_key', eventKey)
          .eq('user_id', uid);
      _revision.value++;
      return false;
    }

    await SupabaseConfig.client.from('event_reminders').insert(<String, dynamic>{
      'event_key': eventKey,
      'user_id': uid,
      'remind_at': eventDate.toUtc().toIso8601String(),
    });
    _revision.value++;
    return true;
  }

  @override
  Future<List<HackathonTeamRequest>> getHackathonTeams() async {
    await SupabaseBlockService.ensureSynced();
    final res = await SupabaseConfig.client.rpc('get_hackathon_team_requests');
    if (res is! List) return const [];
    final blocked = const BlockService();
    return res
        .whereType<Map>()
        .map((r) {
          final m = Map<String, dynamic>.from(r);
          final rawApplicants = m['pending_applicants'];
          final applicants = <HackathonApplicant>[];
          if (rawApplicants is List) {
            for (final item in rawApplicants) {
              if (item is Map) {
                final a = Map<String, dynamic>.from(item);
                applicants.add(
                  HackathonApplicant(
                    applicantId: a['applicant_id'].toString(),
                    name: a['name']?.toString() ?? 'Student',
                    handle: a['handle']?.toString(),
                    emojiAvatar: a['emoji_avatar']?.toString() ?? '👾',
                    skills: a['skills'] is List
                        ? (a['skills'] as List).map((e) => e.toString()).toList()
                        : const [],
                    note: a['note']?.toString() ?? '',
                    status: a['status']?.toString() ?? 'pending',
                  ),
                );
              }
            }
          }
          return HackathonTeamRequest(
            id: m['id'].toString(),
            creatorId: m['creator_id'].toString(),
            creatorName: m['creator_name']?.toString() ?? 'Student',
            creatorHandle: m['creator_handle']?.toString(),
            creatorEmoji: m['creator_emoji']?.toString() ?? '👾',
            creatorCollege: m['creator_college']?.toString() ?? 'Campus',
            creatorYear: m['creator_year']?.toString() ?? '1st',
            creatorSkills: m['creator_skills'] is List
                ? (m['creator_skills'] as List)
                      .map((e) => e.toString())
                      .toList()
                : const [],
            hackathonName: m['hackathon_name']?.toString() ?? '',
            skillsNeeded: m['skills_needed'] is List
                ? (m['skills_needed'] as List)
                      .map((e) => e.toString())
                      .toList()
                : const [],
            teamSize: (m['team_size'] as num?)?.toInt() ?? 4,
            description: m['description']?.toString() ?? '',
            contactMethod: m['contact_method']?.toString() ?? 'Bunkkerrs Chat',
            myJoinStatus: m['my_join_status']?.toString() ?? 'none',
            applicants: applicants,
            createdAt:
                DateTime.tryParse(m['created_at']?.toString() ?? '')?.toLocal() ??
                DateTime.now(),
          );
        })
        .where((t) => !blocked.isBlocked(t.creatorId))
        .toList();
  }

  @override
  Future<String> createHackathonTeam({
    required String hackathonName,
    required List<String> skillsNeeded,
    required int teamSize,
    required String description,
    required String contactMethod,
  }) async {
    final res = await SupabaseConfig.client.rpc(
      'create_hackathon_team_request',
      params: <String, dynamic>{
        'p_hackathon_name': hackathonName.trim(),
        'p_skills_needed': skillsNeeded,
        'p_team_size': teamSize.clamp(2, 8),
        'p_description': description.trim(),
        'p_contact_method': contactMethod.trim(),
      },
    );
    _revision.value++;
    return res.toString();
  }

  @override
  Future<void> applyHackathonTeam(String requestId, {String note = ''}) async {
    await SupabaseConfig.client.rpc(
      'apply_hackathon_team',
      params: <String, dynamic>{
        'p_request_id': requestId,
        'p_note': note.trim(),
      },
    );
    _revision.value++;
  }

  @override
  Future<void> respondHackathonApplicant(
    String requestId,
    String applicantId, {
    required bool accept,
  }) async {
    await SupabaseConfig.client.rpc(
      'respond_hackathon_applicant',
      params: <String, dynamic>{
        'p_request_id': requestId,
        'p_applicant_id': applicantId,
        'p_accept': accept,
      },
    );
    _revision.value++;
  }

  @override
  Future<List<CrewSummary>> getMyCrews() async {
    final res = await SupabaseConfig.client.rpc('get_my_crews');
    if (res is! List) return const [];
    return res.whereType<Map>().map((r) {
      final m = Map<String, dynamic>.from(r);
      return CrewSummary(
        id: m['id'].toString(),
        name: m['name']?.toString() ?? '',
        avatarEmoji: m['avatar_emoji']?.toString() ?? '🪩',
        weeklyChallenge: m['weekly_challenge']?.toString() ?? '',
        challengeProgress: (m['challenge_progress'] as num?)?.toInt() ?? 0,
        myRole: m['my_role']?.toString() ?? 'member',
        myStatus: m['my_status']?.toString() ?? 'accepted',
        memberCount: (m['member_count'] as num?)?.toInt() ?? 1,
        invitedCount: (m['invited_count'] as num?)?.toInt() ?? 0,
        createdAt:
            DateTime.tryParse(m['created_at']?.toString() ?? '')?.toLocal() ??
            DateTime.now(),
      );
    }).toList();
  }

  @override
  Future<String> createCrew({
    required String name,
    required String avatarEmoji,
    required String weeklyChallenge,
  }) async {
    final res = await SupabaseConfig.client.rpc(
      'create_crew',
      params: <String, dynamic>{
        'p_name': name.trim(),
        'p_avatar_emoji': avatarEmoji.trim(),
        'p_weekly_challenge': weeklyChallenge.trim(),
      },
    );
    _revision.value++;
    return res.toString();
  }

  @override
  Future<void> inviteToCrew(String crewId, String userId) async {
    await SupabaseConfig.client.rpc(
      'invite_crew_member',
      params: <String, dynamic>{'p_crew_id': crewId, 'p_user_id': userId},
    );
    _revision.value++;
  }

  @override
  Future<void> respondCrewInvite(String crewId, {required bool accept}) async {
    await SupabaseConfig.client.rpc(
      'respond_crew_invite',
      params: <String, dynamic>{'p_crew_id': crewId, 'p_accept': accept},
    );
    _revision.value++;
  }

  @override
  Future<void> removeCrewMember(String crewId, String userId) async {
    await SupabaseConfig.client.rpc(
      'remove_crew_member',
      params: <String, dynamic>{'p_crew_id': crewId, 'p_user_id': userId},
    );
    _revision.value++;
  }

  @override
  Future<CrewDetail> getCrewDetail(String crewId) async {
    final res = await SupabaseConfig.client.rpc(
      'get_crew_detail',
      params: <String, dynamic>{'p_crew_id': crewId},
    );
    final m = res is Map
        ? Map<String, dynamic>.from(res)
        : throw StateError('Crew unavailable');
    final rawMembers = m['members'];
    final members = <CrewMemberInfo>[];
    if (rawMembers is List) {
      for (final item in rawMembers) {
        if (item is Map) {
          final u = Map<String, dynamic>.from(item);
          members.add(
            CrewMemberInfo(
              userId: u['user_id'].toString(),
              name: u['name']?.toString() ?? 'Member',
              handle: u['handle']?.toString(),
              emojiAvatar: u['emoji_avatar']?.toString() ?? '🪩',
              role: u['role']?.toString() ?? 'member',
              status: u['status']?.toString() ?? 'accepted',
            ),
          );
        }
      }
    }
    final rawMsgs = m['messages'];
    final messages = <CrewChatMessage>[];
    if (rawMsgs is List) {
      for (final item in rawMsgs) {
        if (item is Map) {
          final c = Map<String, dynamic>.from(item);
          messages.add(
            CrewChatMessage(
              id: c['id'].toString(),
              senderId: c['sender_id']?.toString(),
              senderName: c['sender_name']?.toString() ?? 'System',
              kind: c['kind']?.toString() ?? 'user',
              text: c['text']?.toString() ?? '',
              sentAt:
                  DateTime.tryParse(c['sent_at']?.toString() ?? '')?.toLocal() ??
                  DateTime.now(),
            ),
          );
        }
      }
    }
    return CrewDetail(
      id: m['id'].toString(),
      name: m['name']?.toString() ?? '',
      avatarEmoji: m['avatar_emoji']?.toString() ?? '🪩',
      weeklyChallenge: m['weekly_challenge']?.toString() ?? '',
      challengeProgress: (m['challenge_progress'] as num?)?.toInt() ?? 0,
      members: members,
      messages: messages,
    );
  }

  @override
  Future<void> sendCrewMessage(String crewId, String text) async {
    await SupabaseConfig.client.rpc(
      'send_crew_message',
      params: <String, dynamic>{'p_crew_id': crewId, 'p_text': text.trim()},
    );
    _revision.value++;
  }

  @override
  Future<CircleCheckin?> getMyCheckin() async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return null;
    final row = await SupabaseConfig.client
        .from('circle_checkins')
        .select()
        .eq('user_id', uid)
        .maybeSingle();
    if (row == null) return null;
    final expiresAt =
        DateTime.tryParse(row['expires_at']?.toString() ?? '')?.toLocal() ??
        DateTime.now();
    if (!expiresAt.isAfter(DateTime.now())) return null;
    return CircleCheckin(
      userId: uid,
      name: 'You',
      emojiAvatar: '📍',
      location: CircleLocation.parse(row['location_type']?.toString()),
      note: row['note']?.toString(),
      visibility: CheckinVisibility.parse(row['visibility']?.toString()),
      crewId: row['crew_id']?.toString(),
      ghostMode: row['ghost_mode'] == true,
      expiresAt: expiresAt,
      updatedAt:
          DateTime.tryParse(row['updated_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  @override
  Future<void> upsertCheckin({
    required CircleLocation location,
    String? note,
    CheckinVisibility visibility = CheckinVisibility.nobody,
    String? crewId,
    bool ghostMode = false,
    int durationHours = 2,
  }) async {
    await SupabaseConfig.client.rpc(
      'upsert_circle_checkin',
      params: <String, dynamic>{
        'p_location_type': location.dbKey,
        'p_note': note?.trim(),
        'p_visibility': visibility.dbKey,
        'p_crew_id': crewId,
        'p_ghost_mode': ghostMode,
        'p_duration_hours': durationHours.clamp(1, 6),
      },
    );
    _revision.value++;
  }

  @override
  Future<void> clearMyCheckin() async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return;
    await SupabaseConfig.client
        .from('circle_checkins')
        .delete()
        .eq('user_id', uid);
    _revision.value++;
  }

  @override
  Future<List<CircleCheckin>> getCircleCheckins() async {
    await SupabaseBlockService.ensureSynced();
    final res = await SupabaseConfig.client.rpc('get_circle_checkins');
    if (res is! List) return const [];
    final blocked = const BlockService();
    return res
        .whereType<Map>()
        .map((r) {
          final m = Map<String, dynamic>.from(r);
          return CircleCheckin(
            userId: m['user_id'].toString(),
            name: m['name']?.toString() ?? 'Buddy',
            handle: m['handle']?.toString(),
            emojiAvatar: m['emoji_avatar']?.toString() ?? '🪩',
            location: CircleLocation.parse(m['location_type']?.toString()),
            note: m['note']?.toString(),
            visibility: CheckinVisibility.parse(m['visibility']?.toString()),
            ghostMode: false,
            expiresAt:
                DateTime.tryParse(m['expires_at']?.toString() ?? '')?.toLocal() ??
                DateTime.now(),
            updatedAt:
                DateTime.tryParse(m['updated_at']?.toString() ?? '')?.toLocal() ??
                DateTime.now(),
          );
        })
        .where((c) => !blocked.isBlocked(c.userId))
        .toList();
  }

  @override
  Future<void> sendJoinPing(
    String targetUserId, {
    String message = 'Join me?',
  }) async {
    await SupabaseConfig.client.rpc(
      'send_checkin_join_ping',
      params: <String, dynamic>{
        'p_target_user_id': targetUserId,
        'p_message': message.trim(),
      },
    );
    _revision.value++;
  }

  @override
  Future<List<CheckinJoinPing>> getIncomingJoinPings() async {
    final res = await SupabaseConfig.client.rpc('get_incoming_checkin_pings');
    if (res is! List) return const [];
    return res.whereType<Map>().map((r) {
      final m = Map<String, dynamic>.from(r);
      return CheckinJoinPing(
        id: m['id'].toString(),
        senderId: m['sender_id'].toString(),
        senderName: m['sender_name']?.toString() ?? 'Friend',
        senderHandle: m['sender_handle']?.toString(),
        senderEmoji: m['sender_emoji']?.toString() ?? '👋',
        message: m['message']?.toString() ?? 'Join me?',
        status: m['status']?.toString() ?? 'pending',
        createdAt:
            DateTime.tryParse(m['created_at']?.toString() ?? '')?.toLocal() ??
            DateTime.now(),
      );
    }).toList();
  }

  @override
  Future<void> respondJoinPing(String pingId, {required bool accept}) async {
    await SupabaseConfig.client.rpc(
      'respond_checkin_ping',
      params: <String, dynamic>{'p_ping_id': pingId, 'p_accept': accept},
    );
    _revision.value++;
  }

  @override
  void reset() {
    resetCache();
  }
}
