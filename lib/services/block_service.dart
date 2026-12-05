import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/student.dart';
import 'chat_service.dart';
import 'supabase_config.dart';
import 'supabase_mappers.dart';

/// Contract for blocking/unblocking students and exposing safety tips.
// TODO: Replace with Supabase later
abstract interface class BlockService {
  const factory BlockService() = _BlockServiceProxy;

  /// Notifies listeners when the blocked users list changes.
  ValueListenable<int> get changes;

  /// Current number of blocked students.
  int get blockedCount;

  /// Safety tips shown to students in the Safety bottom sheet.
  List<String> get safetyTips;

  Future<void> blockUser(Student student);
  Future<void> unblockUser(String studentId);
  Future<List<Student>> getBlockedUsers();
  bool isBlocked(String studentId);
  void clearBlocked();
}

class _DummyBlockService implements BlockService {
  const _DummyBlockService();

  static final Map<String, Student> _blockedUsers = <String, Student>{};
  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);

  static const List<String> _safetyTips = [
    'Always meet new buddies in public campus spots like the canteen or library.',
    'Never share personal details like phone number, hostel room, or home address.',
    'Tell a trusted friend before meeting someone for the first time.',
    'Use Report right away if a message or profile feels uncomfortable.',
    'Trust your instincts — you can Block anyone anytime.',
  ];

  @override
  ValueListenable<int> get changes => _revision;

  @override
  int get blockedCount => _blockedUsers.length;

  @override
  List<String> get safetyTips => _safetyTips;

  @override
  Future<void> blockUser(Student student) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _blockedUsers[student.id] = student;
    _revision.value++;
  }

  @override
  Future<void> unblockUser(String studentId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _blockedUsers.remove(studentId);
    _revision.value++;
  }

  @override
  Future<List<Student>> getBlockedUsers() async {
    await Future.delayed(const Duration(milliseconds: 250));
    return _blockedUsers.values.toList();
  }

  @override
  bool isBlocked(String studentId) => _blockedUsers.containsKey(studentId);

  @override
  void clearBlocked() {
    _blockedUsers.clear();
    _revision.value++;
  }
}

class _BlockServiceProxy implements BlockService {
  const _BlockServiceProxy();

  BlockService get _delegate => SupabaseConfig.isEnabled
      ? const SupabaseBlockService()
      : const _DummyBlockService();

  @override
  ValueListenable<int> get changes => _delegate.changes;

  @override
  int get blockedCount => _delegate.blockedCount;

  @override
  List<String> get safetyTips => _delegate.safetyTips;

  @override
  Future<void> blockUser(Student student) => _delegate.blockUser(student);

  @override
  Future<void> unblockUser(String studentId) =>
      _delegate.unblockUser(studentId);

  @override
  Future<List<Student>> getBlockedUsers() => _delegate.getBlockedUsers();

  @override
  bool isBlocked(String studentId) => _delegate.isBlocked(studentId);

  @override
  void clearBlocked() => _delegate.clearBlocked();
}

/// Live Supabase Postgres `blocked_users` service with RLS filtering.
class SupabaseBlockService implements BlockService {
  const SupabaseBlockService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  static final Set<String> _blockedIds = <String>{};
  static String? _syncedUid;

  static void resetCache() {
    _blockedIds.clear();
    _syncedUid = null;
    _revision.value++;
  }

  /// Ensures blocked IDs are loaded from Supabase once per signed-in session.
  static Future<void> ensureSynced() async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return;
    if (_syncedUid == uid) return;
    try {
      await const SupabaseBlockService().getBlockedUsers();
    } catch (_) {
      // Allow UI flows to continue if transient network error occurs.
    }
  }

  @override
  ValueListenable<int> get changes => _revision;

  @override
  int get blockedCount => _blockedIds.length;

  @override
  List<String> get safetyTips => const _DummyBlockService().safetyTips;

  @override
  Future<void> blockUser(Student student) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null || student.id == uid) return;

    // `blocked_users` omits UPDATE grants, so plain INSERT with 23505 handling
    // keeps duplicate blocks idempotent without needing DO UPDATE privilege.
    try {
      await SupabaseConfig.client.from('blocked_users').insert(<String, dynamic>{
        'blocker_id': uid,
        'blocked_id': student.id,
      });
    } on PostgrestException catch (error) {
      if (error.code != '23505') rethrow;
    }
    _blockedIds.add(student.id);
    await const ChatService().removeConversationByStudentId(student.id);
    _revision.value++;
  }

  @override
  Future<void> unblockUser(String studentId) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return;

    await SupabaseConfig.client
        .from('blocked_users')
        .delete()
        .eq('blocker_id', uid)
        .eq('blocked_id', studentId);
    _blockedIds.remove(studentId);
    _revision.value++;
  }

  @override
  Future<List<Student>> getBlockedUsers() async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return const [];

    final rows = await SupabaseConfig.client.rpc('get_my_blocked_profiles');
    if (rows is! List) return const [];

    final blocked = rows
        .whereType<Map<String, dynamic>>()
        .map(SupabaseMappers.studentFromProfile)
        .toList();

    _blockedIds
      ..clear()
      ..addAll(blocked.map((s) => s.id));
    _syncedUid = uid;
    return blocked;
  }

  @override
  bool isBlocked(String studentId) => _blockedIds.contains(studentId);

  @override
  void clearBlocked() {
    resetCache();
  }
}
