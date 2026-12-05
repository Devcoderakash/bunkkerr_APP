import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/plan_type.dart';
import '../models/student.dart';
import 'block_service.dart';
import 'supabase_config.dart';
import 'supabase_mappers.dart';

/// Lifecycle status of a campus buddy request.
enum BuddyRequestStatus {
  pending,
  accepted,
  rejected;

  static BuddyRequestStatus parse(String? raw) {
    return BuddyRequestStatus.values.firstWhere(
      (s) => s.name == raw,
      orElse: () => BuddyRequestStatus.pending,
    );
  }
}

/// Whether the connection request was sent to or by the signed-in student.
enum ConnectionDirection { incoming, outgoing }

/// Unified buddy connection / request entry paired with the other student's profile.
class ConnectionEntry {
  const ConnectionEntry({
    required this.student,
    required this.status,
    required this.direction,
    required this.createdAt,
  });

  final Student student;
  final BuddyRequestStatus status;
  final ConnectionDirection direction;
  final DateTime createdAt;

  bool get isConnected => status == BuddyRequestStatus.accepted;
  bool get isIncomingPending =>
      direction == ConnectionDirection.incoming &&
      status == BuddyRequestStatus.pending;
  bool get isOutgoingPending =>
      direction == ConnectionDirection.outgoing &&
      status == BuddyRequestStatus.pending;
}

/// Incoming buddy request paired with the sender's student profile.
class BuddyRequestItem {
  const BuddyRequestItem({
    required this.student,
    required this.status,
    required this.createdAt,
  });

  final Student student;
  final BuddyRequestStatus status;
  final DateTime createdAt;
}

/// Contract for fetching same-plan campus matches and managing buddy requests.
abstract interface class MatchService {
  const factory MatchService() = _MatchServiceProxy;

  /// Sample student pool shared with other dummy services.
  static List<Student> get dummyStudents => _DummyMatchService._dummyStudents;

  Future<List<Student>> getMatches(
    PlanType plan, {
    bool girlsOnly = false,
    String? currentUserGender,
  });

  Future<void> sendBuddyRequest(String studentId);
  Future<void> cancelBuddyRequest(String studentId);
  bool isRequested(String studentId);
  BuddyRequestStatus? requestStatus(String studentId);
  Future<List<BuddyRequestItem>> getIncomingRequests();
  Future<List<ConnectionEntry>> getConnections();
  Future<void> respondToRequest(String senderId, {required bool accept});
  Future<void> removeConnection(String studentId);
  int get requestedCount;
  ValueListenable<int> get changes;
  Map<PlanType, int> getPlanCounts();
  void clearRequests();
}

class _DummyMatchService implements MatchService {
  const _DummyMatchService();

  static final Map<String, BuddyRequestStatus> _requestedStudentStatuses =
      <String, BuddyRequestStatus>{};
  static final Map<String, BuddyRequestStatus> _incomingStatuses =
      <String, BuddyRequestStatus>{};
  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  static const BlockService _blockService = BlockService();

  static const List<Student> _dummyStudents = [
    Student(
      id: 'st-01',
      name: 'Riya Malhotra',
      college: 'Miranda House, DU',
      year: '2nd',
      gender: 'Female',
      bio: 'Mass bunk regular, always down for dumplings and campus walks.',
      emojiAvatar: '🦋',
      planType: PlanType.bunk,
      planNote: 'After 3rd period',
      isVerified: true,
      mutualInterests: ['Momos', 'Indie Music', 'Thrift'],
    ),
    Student(
      id: 'st-02',
      name: 'Kabir Mehta',
      college: 'NMIMS Mumbai',
      year: '3rd',
      gender: 'Male',
      bio: 'Attendance is hovering at 75.2%, living on the edge.',
      emojiAvatar: '🎧',
      planType: PlanType.bunk,
      planNote: 'Heading to Marine Drive',
      isVerified: true,
      mutualInterests: ['Football', 'Cold Coffee', 'F1'],
    ),
    Student(
      id: 'st-03',
      name: 'Tara Nair',
      college: 'Christ University',
      year: '1st',
      gender: 'Female',
      bio: 'Looking for chill seniors or batchmates to explore Koramangala.',
      emojiAvatar: '🌸',
      planType: PlanType.bunk,
      isVerified: false,
      mutualInterests: ['Photography', 'Iced Latte'],
    ),
    Student(
      id: 'st-04',
      name: 'Ananya Verma',
      college: 'SRCC, DU',
      year: '2nd',
      gender: 'Female',
      bio: 'Need an accountability partner for mid-sems prep.',
      emojiAvatar: '✨',
      planType: PlanType.study,
      planNote: 'After 3rd period',
      isVerified: true,
      mutualInterests: ['DSA', 'Lo-fi', 'Filter Coffee'],
    ),
    Student(
      id: 'st-05',
      name: 'Rohan Kulkarni',
      college: 'VIT Vellore',
      year: '4th',
      gender: 'Male',
      bio: 'Placement prep — happy to swap system design notes.',
      emojiAvatar: '💻',
      planType: PlanType.study,
      planNote: 'SJT 4th floor',
      isVerified: true,
      mutualInterests: ['Flutter', 'Hackathons', 'Chai'],
    ),
    Student(
      id: 'st-06',
      name: 'Meera Iyer',
      college: 'Ashoka University',
      year: '3rd',
      gender: 'Female',
      bio: 'Pomodoro sprints for 2 hours, then an iced tea break.',
      emojiAvatar: '📖',
      planType: PlanType.study,
      isVerified: false,
      mutualInterests: ['Podcasts', 'Design', 'Reading'],
    ),
    Student(
      id: 'st-07',
      name: 'Ishita Sen',
      college: 'Jadavpur University',
      year: '2nd',
      gender: 'Female',
      bio: 'Canteen hangouts and noodles > a sleepy 2 PM lecture.',
      emojiAvatar: '🍜',
      planType: PlanType.canteen,
      planNote: 'Near coffee stall',
      isVerified: true,
      mutualInterests: ['Chai', 'Standup', 'Guitar'],
    ),
    Student(
      id: 'st-08',
      name: 'Siddharth Rao',
      college: 'BITS Pilani',
      year: '1st',
      gender: 'Male',
      bio: 'First-year trying to meet folks over snacks and chai.',
      emojiAvatar: '☕',
      planType: PlanType.canteen,
      planNote: 'By the main gate',
      isVerified: false,
      mutualInterests: ['Valorant', 'Cricket', 'Memes'],
    ),
    Student(
      id: 'st-09',
      name: 'Sam Kapoor',
      college: 'Symbiosis Pune',
      year: '3rd',
      gender: 'Other',
      bio: 'Good vibes, spicy bun maska, and zero stress today.',
      emojiAvatar: '🌈',
      planType: PlanType.canteen,
      isVerified: true,
      mutualInterests: ['Sketching', 'Indie Music', 'Chai'],
    ),
    Student(
      id: 'st-10',
      name: 'Zara Khan',
      college: 'Jamia Millia Islamia',
      year: '2nd',
      gender: 'Female',
      bio: 'Chill spot on the main lawn for sunset and music.',
      emojiAvatar: '🌙',
      planType: PlanType.chill,
      planNote: 'Meet at the main lawn',
      isVerified: true,
      mutualInterests: ['Poetry', 'Indie Music', 'Photography'],
    ),
    Student(
      id: 'st-11',
      name: 'Devansh Joshi',
      college: 'IIT Delhi',
      year: '4th',
      gender: 'Male',
      bio: 'Last sem energy — just coasting and campus coffee.',
      emojiAvatar: '🛹',
      planType: PlanType.chill,
      isVerified: true,
      mutualInterests: ['Skateboarding', 'F1', 'FIFA'],
    ),
    Student(
      id: 'st-12',
      name: 'Nisha Patel',
      college: 'Nirma University',
      year: '1st',
      gender: 'Female',
      bio: '2-hour free slot, anyone down for UNO?',
      emojiAvatar: '🃏',
      planType: PlanType.chill,
      planNote: 'After 1 PM',
      isVerified: false,
      mutualInterests: ['Board Games', 'Cold Coffee'],
    ),
    Student(
      id: 'st-13',
      name: 'Kavya Nair',
      college: 'NIT Trichy',
      year: '3rd',
      gender: 'Female',
      bio: 'AC library + silent focus mode till 6 PM.',
      emojiAvatar: '🤫',
      planType: PlanType.library,
      planNote: '2nd floor quiet zone',
      isVerified: true,
      mutualInterests: ['Reading', 'UI/UX', 'Lo-fi'],
    ),
    Student(
      id: 'st-14',
      name: 'Vikram Singh',
      college: 'DTU',
      year: '2nd',
      gender: 'Male',
      bio: 'Need quiet focus company so I stop scrolling Reels.',
      emojiAvatar: '🧠',
      planType: PlanType.library,
      isVerified: false,
      mutualInterests: ['DSA', 'Chess', 'Podcasts'],
    ),
    Student(
      id: 'st-15',
      name: 'Priya Menon',
      college: 'St. Xavier\'s Mumbai',
      year: '4th',
      gender: 'Female',
      bio: 'Thesis research day — silent buddy welcome!',
      emojiAvatar: '📚',
      planType: PlanType.library,
      planNote: 'After 3rd period',
      isVerified: true,
      mutualInterests: ['Psychology', 'Filter Coffee', 'Books'],
    ),
  ];

  @override
  Future<List<Student>> getMatches(
    PlanType plan, {
    bool girlsOnly = false,
    String? currentUserGender,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));

    final allowGirlsOnly =
        girlsOnly && currentUserGender?.toLowerCase() == 'female';

    return _dummyStudents.where((student) {
      if (_blockService.isBlocked(student.id)) return false;
      if (student.planType != plan) return false;
      if (allowGirlsOnly && student.gender.toLowerCase() != 'female') {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<void> sendBuddyRequest(String studentId) async {
    if (_requestedStudentStatuses.containsKey(studentId)) return;
    await Future.delayed(const Duration(milliseconds: 500));
    _requestedStudentStatuses.putIfAbsent(
      studentId,
      () => BuddyRequestStatus.pending,
    );
    _revision.value++;
  }

  @override
  Future<void> cancelBuddyRequest(String studentId) async {
    await Future.delayed(const Duration(milliseconds: 250));
    if (_requestedStudentStatuses.remove(studentId) != null) {
      _revision.value++;
    }
  }

  @override
  bool isRequested(String studentId) =>
      _requestedStudentStatuses.containsKey(studentId);

  @override
  BuddyRequestStatus? requestStatus(String studentId) =>
      _requestedStudentStatuses[studentId];

  @override
  Future<List<BuddyRequestItem>> getIncomingRequests() async {
    return _incomingStatuses.entries
        .where((entry) => entry.value == BuddyRequestStatus.pending)
        .map((entry) {
          final student = _dummyStudents.firstWhere(
            (s) => s.id == entry.key,
            orElse: () => _dummyStudents.first,
          );
          return BuddyRequestItem(
            student: student,
            status: entry.value,
            createdAt: DateTime.now(),
          );
        })
        .where((item) => !_blockService.isBlocked(item.student.id))
        .toList();
  }

  @override
  Future<void> respondToRequest(String senderId, {required bool accept}) async {
    await Future.delayed(const Duration(milliseconds: 250));
    _incomingStatuses[senderId] = accept
        ? BuddyRequestStatus.accepted
        : BuddyRequestStatus.rejected;
    if (accept) {
      _requestedStudentStatuses[senderId] = BuddyRequestStatus.accepted;
    }
    _revision.value++;
  }

  @override
  Future<List<ConnectionEntry>> getConnections() async {
    await Future.delayed(const Duration(milliseconds: 220));
    final byId = <String, ConnectionEntry>{};

    for (final entry in _incomingStatuses.entries) {
      if (entry.value == BuddyRequestStatus.rejected) continue;
      if (_blockService.isBlocked(entry.key)) continue;
      final student = _dummyStudents.firstWhere(
        (s) => s.id == entry.key,
        orElse: () => Student(
          id: entry.key,
          name: 'Campus Buddy',
          college: 'Campus',
          year: '1st',
          gender: 'Other',
          bio: '',
          emojiAvatar: '✨',
          planType: PlanType.chill,
          isVerified: false,
          mutualInterests: const [],
        ),
      );
      byId[entry.key] = ConnectionEntry(
        student: student,
        status: entry.value,
        direction: ConnectionDirection.incoming,
        createdAt: DateTime.now(),
      );
    }

    for (final entry in _requestedStudentStatuses.entries) {
      if (entry.value == BuddyRequestStatus.rejected) continue;
      if (_blockService.isBlocked(entry.key)) continue;
      if (byId.containsKey(entry.key) &&
          entry.value != BuddyRequestStatus.accepted) {
        continue;
      }
      final student = _dummyStudents.firstWhere(
        (s) => s.id == entry.key,
        orElse: () => Student(
          id: entry.key,
          name: 'Campus Buddy',
          college: 'Campus',
          year: '1st',
          gender: 'Other',
          bio: '',
          emojiAvatar: '✨',
          planType: PlanType.chill,
          isVerified: false,
          mutualInterests: const [],
        ),
      );
      byId[entry.key] = ConnectionEntry(
        student: student,
        status: entry.value,
        direction: ConnectionDirection.outgoing,
        createdAt: DateTime.now(),
      );
    }

    return byId.values.toList();
  }

  @override
  Future<void> removeConnection(String studentId) async {
    await Future.delayed(const Duration(milliseconds: 220));
    final removedSent = _requestedStudentStatuses.remove(studentId) != null;
    final removedIn = _incomingStatuses.remove(studentId) != null;
    if (removedSent || removedIn) {
      _revision.value++;
    }
  }

  @override
  int get requestedCount => _requestedStudentStatuses.values
      .where((s) => s != BuddyRequestStatus.rejected)
      .length;

  @override
  ValueListenable<int> get changes => _revision;

  @override
  Map<PlanType, int> getPlanCounts() {
    final counts = {for (final type in PlanType.values) type: 0};
    for (final student in _dummyStudents) {
      if (_blockService.isBlocked(student.id)) continue;
      counts[student.planType] = (counts[student.planType] ?? 0) + 1;
    }
    return counts;
  }

  @override
  void clearRequests() {
    _requestedStudentStatuses.clear();
    _incomingStatuses.clear();
    _revision.value++;
  }
}

class _MatchServiceProxy implements MatchService {
  const _MatchServiceProxy();

  MatchService get _delegate => SupabaseConfig.isEnabled
      ? const SupabaseMatchService()
      : const _DummyMatchService();

  @override
  ValueListenable<int> get changes => _delegate.changes;

  @override
  int get requestedCount => _delegate.requestedCount;

  @override
  bool isRequested(String studentId) => _delegate.isRequested(studentId);

  @override
  BuddyRequestStatus? requestStatus(String studentId) =>
      _delegate.requestStatus(studentId);

  @override
  Future<List<Student>> getMatches(
    PlanType plan, {
    bool girlsOnly = false,
    String? currentUserGender,
  }) => _delegate.getMatches(
    plan,
    girlsOnly: girlsOnly,
    currentUserGender: currentUserGender,
  );

  @override
  Future<void> sendBuddyRequest(String studentId) =>
      _delegate.sendBuddyRequest(studentId);

  @override
  Future<void> cancelBuddyRequest(String studentId) =>
      _delegate.cancelBuddyRequest(studentId);

  @override
  Future<List<BuddyRequestItem>> getIncomingRequests() =>
      _delegate.getIncomingRequests();

  @override
  Future<List<ConnectionEntry>> getConnections() => _delegate.getConnections();

  @override
  Future<void> respondToRequest(String senderId, {required bool accept}) =>
      _delegate.respondToRequest(senderId, accept: accept);

  @override
  Future<void> removeConnection(String studentId) =>
      _delegate.removeConnection(studentId);

  @override
  Map<PlanType, int> getPlanCounts() => _delegate.getPlanCounts();

  @override
  void clearRequests() => _delegate.clearRequests();
}

/// Live Supabase Postgres `daily_plans` + `buddy_requests` matching service.
class SupabaseMatchService implements MatchService {
  const SupabaseMatchService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  static final Map<String, BuddyRequestStatus> _requestedStatuses =
      <String, BuddyRequestStatus>{};
  static Map<PlanType, int> _cachedCounts = <PlanType, int>{
    for (final p in PlanType.values) p: 0,
  };

  static void resetCache() {
    _requestedStatuses.clear();
    _cachedCounts = <PlanType, int>{for (final p in PlanType.values) p: 0};
    _revision.value++;
  }

  static Future<void> syncOverview() async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return;

    try {
      final rows = await SupabaseConfig.client.rpc('get_daily_plan_counts');
      final counts = <PlanType, int>{for (final p in PlanType.values) p: 0};
      if (rows is List) {
        for (final row in rows) {
          if (row is! Map) continue;
          final plan = SupabaseMappers.parsePlanType(
            row['plan_type']?.toString(),
          );
          counts[plan] = (row['student_count'] as num?)?.toInt() ?? 0;
        }
      }
      _cachedCounts = counts;

      final reqRows = await SupabaseConfig.client
          .from('buddy_requests')
          .select('sender_id, receiver_id, status')
          .or('sender_id.eq.$uid,receiver_id.eq.$uid');
      _requestedStatuses.clear();
      for (final r in reqRows) {
        final senderId = r['sender_id'].toString();
        final receiverId = r['receiver_id'].toString();
        final status = BuddyRequestStatus.parse(r['status']?.toString());
        if (senderId == uid) {
          _requestedStatuses[receiverId] = status;
        } else if (status == BuddyRequestStatus.accepted) {
          _requestedStatuses[senderId] = BuddyRequestStatus.accepted;
        }
      }

      _revision.value++;
    } catch (_) {
      // Keep previous cached counts on transient errors.
    }
  }

  @override
  ValueListenable<int> get changes => _revision;

  @override
  int get requestedCount => _requestedStatuses.values
      .where((s) => s != BuddyRequestStatus.rejected)
      .length;

  @override
  bool isRequested(String studentId) =>
      _requestedStatuses.containsKey(studentId);

  @override
  BuddyRequestStatus? requestStatus(String studentId) =>
      _requestedStatuses[studentId];

  @override
  Future<List<Student>> getMatches(
    PlanType plan, {
    bool girlsOnly = false,
    String? currentUserGender,
  }) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return const [];

    await Future.wait([syncOverview(), SupabaseBlockService.ensureSynced()]);

    final rows = await SupabaseConfig.client.rpc(
      'get_daily_plan_matches',
      params: <String, dynamic>{'p_plan_type': plan.name},
    );

    final isFemaleUser = currentUserGender?.toLowerCase() == 'female';
    final students = <Student>[];
    final blocked = const BlockService();

    if (rows is List) {
      for (final raw in rows) {
        if (raw is! Map) continue;
        final profileRaw = Map<String, dynamic>.from(raw);
        final student = SupabaseMappers.studentFromProfile(
          profileRaw,
          planType: plan,
          planNote: profileRaw['plan_note']?.toString(),
        );
        if (blocked.isBlocked(student.id)) continue;
        if (girlsOnly &&
            isFemaleUser &&
            student.gender.toLowerCase() != 'female') {
          continue;
        }
        students.add(student);
      }
    }

    return students;
  }

  @override
  Future<void> sendBuddyRequest(String studentId) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) throw StateError('User must be signed in.');
    if (studentId == uid || _requestedStatuses.containsKey(studentId)) return;

    // `buddy_requests` grants column-level UPDATE(status) only, so INSERT
    // avoids PostgREST upsert's DO UPDATE privilege check on sender/receiver.
    try {
      await SupabaseConfig.client.from('buddy_requests').insert(<String, dynamic>{
        'sender_id': uid,
        'receiver_id': studentId,
        'status': BuddyRequestStatus.pending.name,
      });
    } on PostgrestException catch (error) {
      if (error.code != '23505') rethrow;
    }
    _requestedStatuses[studentId] = BuddyRequestStatus.pending;
    _revision.value++;
  }

  @override
  Future<void> cancelBuddyRequest(String studentId) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return;

    await SupabaseConfig.client
        .from('buddy_requests')
        .delete()
        .eq('sender_id', uid)
        .eq('receiver_id', studentId);
    _requestedStatuses.remove(studentId);
    _revision.value++;
  }

  @override
  Future<List<BuddyRequestItem>> getIncomingRequests() async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return const [];

    await SupabaseBlockService.ensureSynced();

    final rows = await SupabaseConfig.client
        .from('buddy_requests')
        .select('sender_id, status, created_at')
        .eq('receiver_id', uid)
        .eq('status', BuddyRequestStatus.pending.name)
        .order('created_at', ascending: false);

    if (rows.isEmpty) return const [];

    final senderIds = rows.map((r) => r['sender_id'].toString()).toList();
    final profileRows = await SupabaseConfig.client.rpc(
      'get_public_profiles_by_ids',
      params: <String, dynamic>{'p_ids': senderIds},
    );

    final profileById = <String, Map<String, dynamic>>{
      if (profileRows is List)
        for (final p in profileRows)
          if (p is Map) p['id'].toString(): Map<String, dynamic>.from(p),
    };

    final blocked = const BlockService();
    final items = <BuddyRequestItem>[];
    for (final row in rows) {
      final senderId = row['sender_id'].toString();
      if (blocked.isBlocked(senderId)) continue;
      final profile = profileById[senderId];
      if (profile == null) continue;

      final createdAt =
          DateTime.tryParse(row['created_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now();

      items.add(
        BuddyRequestItem(
          student: SupabaseMappers.studentFromProfile(profile),
          status: BuddyRequestStatus.parse(row['status']?.toString()),
          createdAt: createdAt,
        ),
      );
    }
    return items;
  }

  @override
  Future<void> respondToRequest(String senderId, {required bool accept}) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) throw StateError('User must be signed in.');

    final nextStatus = accept
        ? BuddyRequestStatus.accepted
        : BuddyRequestStatus.rejected;

    await SupabaseConfig.client
        .from('buddy_requests')
        .update(<String, dynamic>{'status': nextStatus.name})
        .eq('sender_id', senderId)
        .eq('receiver_id', uid);

    if (accept) {
      _requestedStatuses[senderId] = BuddyRequestStatus.accepted;
    }
    _revision.value++;
  }

  @override
  Future<List<ConnectionEntry>> getConnections() async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return const [];

    await SupabaseBlockService.ensureSynced();

    final rows = await SupabaseConfig.client
        .from('buddy_requests')
        .select('sender_id, receiver_id, status, created_at')
        .or('sender_id.eq.$uid,receiver_id.eq.$uid')
        .order('created_at', ascending: false);

    if (rows.isEmpty) return const [];

    final otherIds = <String>{};
    for (final row in rows) {
      final status = BuddyRequestStatus.parse(row['status']?.toString());
      if (status == BuddyRequestStatus.rejected) continue;
      final senderId = row['sender_id'].toString();
      final receiverId = row['receiver_id'].toString();
      final otherId = senderId == uid ? receiverId : senderId;
      otherIds.add(otherId);
    }

    if (otherIds.isEmpty) return const [];

    final profileRows = await SupabaseConfig.client.rpc(
      'get_public_profiles_by_ids',
      params: <String, dynamic>{'p_ids': otherIds.toList()},
    );

    final profileById = <String, Map<String, dynamic>>{
      if (profileRows is List)
        for (final p in profileRows)
          if (p is Map) p['id'].toString(): Map<String, dynamic>.from(p),
    };

    final blocked = const BlockService();
    final deduped = <String, ConnectionEntry>{};

    for (final row in rows) {
      final status = BuddyRequestStatus.parse(row['status']?.toString());
      if (status == BuddyRequestStatus.rejected) continue;
      final senderId = row['sender_id'].toString();
      final receiverId = row['receiver_id'].toString();
      final isOutgoing = senderId == uid;
      final otherId = isOutgoing ? receiverId : senderId;
      if (blocked.isBlocked(otherId)) continue;

      final profile = profileById[otherId];
      if (profile == null) continue;

      final createdAt =
          DateTime.tryParse(row['created_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now();
      final candidate = ConnectionEntry(
        student: SupabaseMappers.studentFromProfile(profile),
        status: status,
        direction: isOutgoing
            ? ConnectionDirection.outgoing
            : ConnectionDirection.incoming,
        createdAt: createdAt,
      );

      final existing = deduped[otherId];
      if (existing == null ||
          (!existing.isConnected && candidate.isConnected)) {
        deduped[otherId] = candidate;
      }
    }

    final result = deduped.values.toList()
      ..sort((a, b) {
        if (a.isConnected != b.isConnected) {
          return a.isConnected ? -1 : 1;
        }
        return b.createdAt.compareTo(a.createdAt);
      });
    return result;
  }

  @override
  Future<void> removeConnection(String studentId) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return;

    await SupabaseConfig.client
        .from('buddy_requests')
        .delete()
        .or(
          'and(sender_id.eq.$uid,receiver_id.eq.$studentId),and(sender_id.eq.$studentId,receiver_id.eq.$uid)',
        );
    _requestedStatuses.remove(studentId);
    _revision.value++;
  }

  @override
  Map<PlanType, int> getPlanCounts() => Map<PlanType, int>.from(_cachedCounts);

  @override
  void clearRequests() {
    _requestedStatuses.clear();
    _revision.value++;
  }
}
