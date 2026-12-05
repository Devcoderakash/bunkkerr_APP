import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/conversation.dart';
import '../models/message.dart';
import '../models/student.dart';
import 'block_service.dart';
import 'supabase_config.dart';
import 'supabase_mappers.dart';
import 'match_service.dart';

/// Contract for one-to-one buddy chats, messages, and unread counts.
// TODO: Replace with Supabase Realtime later
abstract interface class ChatService {
  const factory ChatService() = _ChatServiceProxy;

  String get currentUserSenderId;
  ValueListenable<int> get changes;
  int get totalUnreadCount;

  Future<List<Conversation>> getConversations();
  Future<List<Message>> getMessages(String conversationId);
  Future<Message> sendMessage(
    String conversationId,
    String text, {
    String? replyStoryId,
    String? replyStoryText,
    String? replyStoryMood,
  });
  Future<Conversation> startConversationWith(Student student);
  Future<void> markAsRead(String conversationId);
  Future<void> removeConversation(String conversationId);
  Future<void> removeConversationByStudentId(String studentId);
  Future<Message?> simulateAutoReply(String conversationId);
  void reset();
}

class _DummyChatService implements ChatService {
  const _DummyChatService();

  static const String _currentUserSenderId = 'me';
  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  static final Random _random = Random();
  static const BlockService _blockService = BlockService();

  static const List<String> _autoReplies = [
    'For sure, see you soon 😄',
    'Sounds good, pinging you in 10 mins 👍',
    'Let us grab coffee and chat ☕',
    'Bet, drop the exact spot!',
    'Count me in 🔥',
  ];

  static final List<Conversation> _conversations = _buildInitialConversations();
  static final Map<String, List<Message>> _messagesByConversation =
      _buildInitialMessages();

  static List<Conversation> _buildInitialConversations() {
    final students = MatchService.dummyStudents;
    final now = DateTime.now();

    return [
      Conversation(
        id: 'conv-1',
        student: students[3],
        lastMessage: 'Yep, let us meet outside the library at 2 PM.',
        lastMessageAt: now.subtract(const Duration(minutes: 2)),
        unreadCount: 2,
      ),
      Conversation(
        id: 'conv-2',
        student: students[0],
        lastMessage: 'Still on for snacks after 3rd period? 🥟',
        lastMessageAt: now.subtract(const Duration(minutes: 28)),
        unreadCount: 1,
      ),
      Conversation(
        id: 'conv-3',
        student: students[6],
        lastMessage: 'Come by the coffee kiosk near block C',
        lastMessageAt: now.subtract(const Duration(hours: 3)),
        unreadCount: 0,
      ),
      Conversation(
        id: 'conv-4',
        student: students[1],
        lastMessage: 'Yesterday hangout plan was elite 😎',
        lastMessageAt: now.subtract(const Duration(days: 1, hours: 2)),
        unreadCount: 0,
      ),
    ];
  }

  static Map<String, List<Message>> _buildInitialMessages() {
    final now = DateTime.now();
    return {
      'conv-1': [
        Message(
          id: 'm1-1',
          senderId: _currentUserSenderId,
          text: 'Hey Ananya! Are your midterm notes ready?',
          sentAt: now.subtract(const Duration(minutes: 15)),
          isRead: true,
        ),
        Message(
          id: 'm1-2',
          senderId: 'st-04',
          text: 'Mostly done, finished the DSA units.',
          sentAt: now.subtract(const Duration(minutes: 10)),
          isRead: true,
        ),
        Message(
          id: 'm1-3',
          senderId: _currentUserSenderId,
          text: 'Heading to the library?',
          sentAt: now.subtract(const Duration(minutes: 5)),
          isRead: true,
        ),
        Message(
          id: 'm1-4',
          senderId: 'st-04',
          text: 'Yep, let us meet outside the library at 2 PM.',
          sentAt: now.subtract(const Duration(minutes: 2)),
          isRead: false,
        ),
      ],
      'conv-2': [
        Message(
          id: 'm2-1',
          senderId: 'st-01',
          text: 'Skipping the stats lecture today?',
          sentAt: now.subtract(const Duration(minutes: 45)),
          isRead: true,
        ),
        Message(
          id: 'm2-2',
          senderId: _currentUserSenderId,
          text: 'Attendance is safe, so yes 🛹',
          sentAt: now.subtract(const Duration(minutes: 34)),
          isRead: true,
        ),
        Message(
          id: 'm2-3',
          senderId: 'st-01',
          text: 'Still on for snacks after 3rd period? 🥟',
          sentAt: now.subtract(const Duration(minutes: 28)),
          isRead: false,
        ),
      ],
      'conv-3': [
        Message(
          id: 'm3-1',
          senderId: 'st-07',
          text: 'Got a free hour right now?',
          sentAt: now.subtract(const Duration(hours: 3, minutes: 20)),
          isRead: true,
        ),
        Message(
          id: 'm3-2',
          senderId: _currentUserSenderId,
          text: 'Just stepped out of class, down for coffee.',
          sentAt: now.subtract(const Duration(hours: 3, minutes: 10)),
          isRead: true,
        ),
        Message(
          id: 'm3-3',
          senderId: 'st-07',
          text: 'Come by the coffee kiosk near block C',
          sentAt: now.subtract(const Duration(hours: 3)),
          isRead: true,
        ),
      ],
      'conv-4': [
        Message(
          id: 'm4-1',
          senderId: 'st-02',
          text: 'My attendance just hit 75.2% 😂',
          sentAt: now.subtract(const Duration(days: 1, hours: 3)),
          isRead: true,
        ),
        Message(
          id: 'm4-2',
          senderId: _currentUserSenderId,
          text: 'Living dangerously haha, skipping again today?',
          sentAt: now.subtract(const Duration(days: 1, hours: 2, minutes: 30)),
          isRead: true,
        ),
        Message(
          id: 'm4-3',
          senderId: 'st-02',
          text: 'Yesterday hangout plan was elite 😎',
          sentAt: now.subtract(const Duration(days: 1, hours: 2)),
          isRead: true,
        ),
      ],
    };
  }

  @override
  String get currentUserSenderId => _currentUserSenderId;

  @override
  ValueListenable<int> get changes => _revision;

  @override
  int get totalUnreadCount {
    return _conversations
        .where((c) => !_blockService.isBlocked(c.student.id))
        .fold<int>(0, (sum, c) => sum + c.unreadCount);
  }

  @override
  Future<List<Conversation>> getConversations() async {
    await Future.delayed(const Duration(milliseconds: 300));
    final visible =
        _conversations
            .where((c) => !_blockService.isBlocked(c.student.id))
            .toList()
          ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
    return visible;
  }

  @override
  Future<List<Message>> getMessages(String conversationId) async {
    await Future.delayed(const Duration(milliseconds: 250));
    return List<Message>.from(
      _messagesByConversation[conversationId] ?? const [],
    );
  }

  @override
  Future<Message> sendMessage(
    String conversationId,
    String text, {
    String? replyStoryId,
    String? replyStoryText,
    String? replyStoryMood,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final trimmed = text.trim();
    final now = DateTime.now();
    final message = Message(
      id: 'msg-${now.microsecondsSinceEpoch}',
      senderId: _currentUserSenderId,
      text: trimmed,
      sentAt: now,
      isRead: true,
      replyStoryId: replyStoryId,
      replyStoryText: replyStoryText,
      replyStoryMood: replyStoryMood,
    );

    final list = _messagesByConversation.putIfAbsent(
      conversationId,
      () => <Message>[],
    );
    list.add(message);

    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx != -1) {
      _conversations[idx] = _conversations[idx].copyWith(
        lastMessage: trimmed,
        lastMessageAt: now,
      );
    }
    _revision.value++;
    return message;
  }

  @override
  Future<Conversation> startConversationWith(Student student) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final existingIdx = _conversations.indexWhere(
      (c) => c.student.id == student.id,
    );
    if (existingIdx != -1) {
      return _conversations[existingIdx];
    }

    final created = Conversation(
      id: 'conv-${student.id}-${DateTime.now().microsecondsSinceEpoch}',
      student: student,
      lastMessage: '',
      lastMessageAt: DateTime.now(),
      unreadCount: 0,
    );
    _conversations.insert(0, created);
    _messagesByConversation[created.id] = <Message>[];
    _revision.value++;
    return created;
  }

  @override
  Future<void> markAsRead(String conversationId) async {
    await Future<void>.delayed(Duration.zero);
    var changed = false;

    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx != -1 && _conversations[idx].unreadCount != 0) {
      _conversations[idx] = _conversations[idx].copyWith(unreadCount: 0);
      changed = true;
    }

    final list = _messagesByConversation[conversationId];
    if (list != null) {
      for (var i = 0; i < list.length; i++) {
        if (!list[i].isRead) {
          list[i] = list[i].copyWith(isRead: true);
          changed = true;
        }
      }
    }
    if (changed) {
      _revision.value++;
    }
  }

  @override
  Future<void> removeConversation(String conversationId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _conversations.removeWhere((c) => c.id == conversationId);
    _messagesByConversation.remove(conversationId);
    _revision.value++;
  }

  @override
  Future<void> removeConversationByStudentId(String studentId) async {
    final matching = _conversations
        .where((c) => c.student.id == studentId)
        .map((c) => c.id)
        .toList();
    for (final id in matching) {
      await removeConversation(id);
    }
  }

  @override
  Future<Message?> simulateAutoReply(String conversationId) async {
    await Future.delayed(const Duration(milliseconds: 1500));

    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx == -1) return null;

    final conv = _conversations[idx];
    if (_blockService.isBlocked(conv.student.id)) return null;

    final replyText = _autoReplies[_random.nextInt(_autoReplies.length)];
    final now = DateTime.now();
    final reply = Message(
      id: 'reply-${now.microsecondsSinceEpoch}',
      senderId: conv.student.id,
      text: replyText,
      sentAt: now,
      isRead: true,
    );

    final list = _messagesByConversation.putIfAbsent(
      conversationId,
      () => <Message>[],
    );
    list.add(reply);

    _conversations[idx] = conv.copyWith(
      lastMessage: replyText,
      lastMessageAt: now,
    );
    _revision.value++;
    return reply;
  }

  @override
  void reset() {
    _conversations
      ..clear()
      ..addAll(_buildInitialConversations());
    _messagesByConversation
      ..clear()
      ..addAll(_buildInitialMessages());
    _revision.value++;
  }
}

class _ChatServiceProxy implements ChatService {
  const _ChatServiceProxy();

  ChatService get _delegate => SupabaseConfig.isEnabled
      ? const SupabaseChatService()
      : const _DummyChatService();

  @override
  String get currentUserSenderId => _delegate.currentUserSenderId;

  @override
  ValueListenable<int> get changes => _delegate.changes;

  @override
  int get totalUnreadCount => _delegate.totalUnreadCount;

  @override
  Future<List<Conversation>> getConversations() => _delegate.getConversations();

  @override
  Future<List<Message>> getMessages(String conversationId) =>
      _delegate.getMessages(conversationId);

  @override
  Future<Message> sendMessage(
    String conversationId,
    String text, {
    String? replyStoryId,
    String? replyStoryText,
    String? replyStoryMood,
  }) => _delegate.sendMessage(
    conversationId,
    text,
    replyStoryId: replyStoryId,
    replyStoryText: replyStoryText,
    replyStoryMood: replyStoryMood,
  );

  @override
  Future<Conversation> startConversationWith(Student student) =>
      _delegate.startConversationWith(student);

  @override
  Future<void> markAsRead(String conversationId) =>
      _delegate.markAsRead(conversationId);

  @override
  Future<void> removeConversation(String conversationId) =>
      _delegate.removeConversation(conversationId);

  @override
  Future<void> removeConversationByStudentId(String studentId) =>
      _delegate.removeConversationByStudentId(studentId);

  @override
  Future<Message?> simulateAutoReply(String conversationId) =>
      _delegate.simulateAutoReply(conversationId);

  @override
  void reset() => _delegate.reset();
}

/// Live Supabase Postgres + Realtime `conversations` / `messages` service.
class SupabaseChatService implements ChatService {
  const SupabaseChatService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  static int _totalUnreadCount = 0;
  static RealtimeChannel? _channel;
  static String? _subscribedUid;

  static Future<void> resetCache() async {
    _totalUnreadCount = 0;
    _subscribedUid = null;
    final channel = _channel;
    _channel = null;
    if (channel != null && SupabaseConfig.isEnabled) {
      try {
        await SupabaseConfig.client.removeChannel(channel);
      } catch (_) {
        // Ignore cleanup errors on logout.
      }
    }
    _revision.value++;
  }

  static void _ensureRealtimeSubscribed() {
    if (!SupabaseConfig.isEnabled) return;
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return;
    if (_channel != null && _subscribedUid == uid) return;

    final previous = _channel;
    if (previous != null) {
      SupabaseConfig.client.removeChannel(previous);
    }

    _subscribedUid = uid;
    _channel = SupabaseConfig.client
        .channel('bunkkerrs:chats:$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          callback: (_) => _handleRealtimeBump(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'messages',
          callback: (_) => _handleRealtimeBump(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'conversations',
          callback: (_) => _handleRealtimeBump(),
        )
        .subscribe();
  }

  static Future<void> _handleRealtimeBump() async {
    await _refreshUnreadCount();
    _revision.value++;
  }

  static Future<void> _refreshUnreadCount() async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return;
    try {
      await SupabaseBlockService.ensureSynced();
      final rows = await SupabaseConfig.client
          .from('messages')
          .select('id, conversation_id, conversations!inner(user_a, user_b)')
          .neq('sender_id', uid)
          .eq('is_read', false);
      const blocked = BlockService();
      var unread = 0;
      for (final row in rows) {
        final conv = row['conversations'];
        if (conv is Map<String, dynamic>) {
          final userA = conv['user_a'].toString();
          final userB = conv['user_b'].toString();
          final otherId = userA == uid ? userB : userA;
          if (blocked.isBlocked(otherId)) continue;
        }
        unread += 1;
      }
      _totalUnreadCount = unread;
    } catch (_) {
      // Keep last cached unread count if offline.
    }
  }

  @override
  String get currentUserSenderId => SupabaseConfig.currentUserId ?? 'me';

  @override
  ValueListenable<int> get changes => _revision;

  @override
  int get totalUnreadCount => _totalUnreadCount;

  @override
  Future<List<Conversation>> getConversations() async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return const [];
    _ensureRealtimeSubscribed();
    await SupabaseBlockService.ensureSynced();

    final convRows = await SupabaseConfig.client
        .from('conversations')
        .select()
        .or('user_a.eq.$uid,user_b.eq.$uid')
        .order('last_message_at', ascending: false);

    if (convRows.isEmpty) {
      final prevTotal = _totalUnreadCount;
      _totalUnreadCount = 0;
      if (prevTotal != 0) _revision.value++;
      return const [];
    }

    final convIds = <String>[];
    final otherIds = <String>{};
    for (final row in convRows) {
      convIds.add(row['id'].toString());
      final userA = row['user_a'].toString();
      final userB = row['user_b'].toString();
      otherIds.add(userA == uid ? userB : userA);
    }

    final profileRows = await SupabaseConfig.client.rpc(
      'get_public_profiles_by_ids',
      params: <String, dynamic>{'p_ids': otherIds.toList()},
    );
    final studentById = <String, Student>{
      if (profileRows is List)
        for (final row in profileRows)
          if (row is Map)
            row['id'].toString(): SupabaseMappers.studentFromProfile(
              Map<String, dynamic>.from(row),
            ),
    };

    final unreadRows = await SupabaseConfig.client
        .from('messages')
        .select('conversation_id')
        .inFilter('conversation_id', convIds)
        .neq('sender_id', uid)
        .eq('is_read', false);

    final unreadByConv = <String, int>{};
    for (final row in unreadRows) {
      final cid = row['conversation_id'].toString();
      unreadByConv[cid] = (unreadByConv[cid] ?? 0) + 1;
    }

    final blocked = const BlockService();
    final conversations = <Conversation>[];
    var computedTotalUnread = 0;

    for (final row in convRows) {
      final cid = row['id'].toString();
      final userA = row['user_a'].toString();
      final userB = row['user_b'].toString();
      final otherId = userA == uid ? userB : userA;
      final student = studentById[otherId];
      if (student == null || blocked.isBlocked(otherId)) continue;

      final unread = unreadByConv[cid] ?? 0;
      computedTotalUnread += unread;
      final lastAt = DateTime.tryParse(
        row['last_message_at']?.toString() ?? '',
      );

      conversations.add(
        Conversation(
          id: cid,
          student: student,
          lastMessage: row['last_message']?.toString() ?? '',
          lastMessageAt: lastAt?.toLocal() ?? DateTime.now(),
          unreadCount: unread,
        ),
      );
    }

    final prevTotal = _totalUnreadCount;
    _totalUnreadCount = computedTotalUnread;
    if (prevTotal != computedTotalUnread) {
      _revision.value++;
    }
    return conversations;
  }

  @override
  Future<List<Message>> getMessages(String conversationId) async {
    _ensureRealtimeSubscribed();
    final rows = await SupabaseConfig.client
        .from('messages')
        .select('*, story_reply_metadata(story_id, story_text, story_mood)')
        .eq('conversation_id', conversationId)
        .order('sent_at', ascending: true);

    return rows.map(_messageFromRow).toList();
  }

  @override
  Future<Message> sendMessage(
    String conversationId,
    String text, {
    String? replyStoryId,
    String? replyStoryText,
    String? replyStoryMood,
  }) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) throw StateError('User must be signed in.');

    final row = await SupabaseConfig.client
        .from('messages')
        .insert(<String, dynamic>{
          'conversation_id': conversationId,
          'sender_id': uid,
          'text': text.trim(),
        })
        .select()
        .single();

    _revision.value++;
    return _messageFromRow(row);
  }

  @override
  Future<Conversation> startConversationWith(Student student) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) throw StateError('User must be signed in.');
    _ensureRealtimeSubscribed();

    final convId = (await SupabaseConfig.client.rpc(
      'get_or_create_conversation',
      params: <String, dynamic>{'p_other_user_id': student.id},
    )).toString();

    final row = await SupabaseConfig.client
        .from('conversations')
        .select()
        .eq('id', convId)
        .maybeSingle();

    final lastAt = DateTime.tryParse(row?['last_message_at']?.toString() ?? '');
    _revision.value++;
    return Conversation(
      id: convId,
      student: student,
      lastMessage: row?['last_message']?.toString() ?? '',
      lastMessageAt: lastAt?.toLocal() ?? DateTime.now(),
      unreadCount: 0,
    );
  }

  @override
  Future<void> markAsRead(String conversationId) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return;

    final updated = await SupabaseConfig.client
        .from('messages')
        .update(<String, dynamic>{'is_read': true})
        .eq('conversation_id', conversationId)
        .neq('sender_id', uid)
        .eq('is_read', false)
        .select('id');

    if (updated.isNotEmpty) {
      await _refreshUnreadCount();
      _revision.value++;
    }
  }

  @override
  Future<void> removeConversation(String conversationId) async {
    await SupabaseConfig.client
        .from('conversations')
        .delete()
        .eq('id', conversationId);
    await _refreshUnreadCount();
    _revision.value++;
  }

  @override
  Future<void> removeConversationByStudentId(String studentId) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return;
    final userA = uid.compareTo(studentId) < 0 ? uid : studentId;
    final userB = uid.compareTo(studentId) < 0 ? studentId : uid;

    await SupabaseConfig.client
        .from('conversations')
        .delete()
        .eq('user_a', userA)
        .eq('user_b', userB);
    await _refreshUnreadCount();
    _revision.value++;
  }

  @override
  Future<Message?> simulateAutoReply(String conversationId) async => null;

  @override
  void reset() {
    resetCache();
  }

  Message _messageFromRow(Map<String, dynamic> row) {
    final parsedSent = DateTime.tryParse(row['sent_at']?.toString() ?? '');
    Map<String, dynamic>? replyMeta;
    final rawMeta = row['story_reply_metadata'];
    if (rawMeta is Map) {
      replyMeta = Map<String, dynamic>.from(rawMeta);
    } else if (rawMeta is List && rawMeta.isNotEmpty && rawMeta.first is Map) {
      replyMeta = Map<String, dynamic>.from(rawMeta.first as Map);
    }
    return Message(
      id: row['id'].toString(),
      senderId: row['sender_id'].toString(),
      text: row['text']?.toString() ?? '',
      sentAt: parsedSent?.toLocal() ?? DateTime.now(),
      isRead: row['is_read'] == true,
      replyStoryId: replyMeta?['story_id']?.toString(),
      replyStoryText: replyMeta?['story_text']?.toString(),
      replyStoryMood: replyMeta?['story_mood']?.toString(),
    );
  }
}
