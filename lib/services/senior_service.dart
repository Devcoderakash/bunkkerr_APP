import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/answer.dart';
import '../models/mentor_request.dart';
import '../models/mentor_status.dart';
import '../models/question.dart';
import '../models/senior.dart';
import '../models/senior_topic.dart';
import '../theme/app_strings.dart';
import 'supabase_config.dart';

/// Safety validation error for client-side or server-side content rules.
class SeniorSafetyException implements Exception {
  const SeniorSafetyException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Friendly mapped service exception for Ask a Senior RPC failures.
class SeniorServiceException implements Exception {
  const SeniorServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Vote toggle outcome returned by `toggle_vote`.
class SeniorVoteResult {
  const SeniorVoteResult({required this.upvotes, required this.isUpvoted});

  final int upvotes;
  final bool isUpvoted;
}

/// Real Supabase backend service for Ask a Senior (mentors, Q&A, requests, moderation).
class SeniorService {
  const SeniorService();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  static RealtimeChannel? _requestsChannel;
  static String? _subscribedUid;
  static final Set<StreamController<List<MentorRequest>>> _streamControllers =
      <StreamController<List<MentorRequest>>>{};

  static const List<String> _bannedWords = [
    'idiot',
    'stupid',
    'loser',
    'dumb',
    'scam',
    'hate',
    'trash',
    'abuse',
  ];

  // Matches 10+ digit numbers allowing spaces, dots, dashes, parens, and optional leading +.
  static final RegExp _phoneRegex = RegExp(r'(\+?\d[\d\s\.\-\(\)]{8,}\d)');

  ValueListenable<int> get changes => _revision;

  /// Fast client-side check for immediate feedback; server `assert_clean_text` is authoritative.
  static String? validateSafety(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;

    for (final match in _phoneRegex.allMatches(trimmed)) {
      final digits = match.group(0)!.replaceAll(RegExp(r'\D'), '');
      if (digits.length >= 10) {
        return AppStrings.phoneNumberBlockedError;
      }
    }

    final lower = trimmed.toLowerCase();
    for (final word in _bannedWords) {
      if (RegExp('\\b${RegExp.escape(word)}\\b').hasMatch(lower)) {
        return AppStrings.bannedWordError;
      }
    }
    return null;
  }

  /// Maps raw PostgREST / Postgres / network exceptions into friendly English messages.
  static String mapServerError(Object error) {
    if (error is SeniorSafetyException) return error.message;
    if (error is SeniorServiceException) return error.message;

    final raw = error is PostgrestException
        ? '${error.code ?? ''} ${error.message} ${error.details ?? ''}'
        : error.toString();
    final lower = raw.toLowerCase();

    if (lower.contains('not_verified')) {
      return AppStrings.notVerifiedError;
    }
    if (lower.contains('phone_number')) {
      return AppStrings.phoneNumberBlockedError;
    }
    if (lower.contains('disrespectful')) {
      return AppStrings.bannedWordError;
    }
    if (lower.contains('rate_limited')) {
      return AppStrings.rateLimitedError;
    }
    if (lower.contains('blocked')) {
      return AppStrings.blockedActionError;
    }
    if (lower.contains('not_a_mentor')) {
      return AppStrings.notAMentorError;
    }
    if (lower.contains('not_eligible')) {
      return AppStrings.mentoringOpensThirdYear;
    }
    if (lower.contains('23505') || lower.contains('duplicate key')) {
      return AppStrings.duplicateRequestError;
    }
    if (lower.contains('socketexception') ||
        lower.contains('clientexception') ||
        lower.contains('timeoutexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('connection') ||
        lower.contains('network') ||
        lower.contains('xmlhttprequest') ||
        lower.contains('not authenticated')) {
      return AppStrings.seniorNetworkError;
    }
    return AppStrings.seniorNetworkError;
  }

  /// Resets active realtime subscriptions on logout.
  static Future<void> resetCache() async {
    _subscribedUid = null;
    final channel = _requestsChannel;
    _requestsChannel = null;
    if (channel != null && SupabaseConfig.isEnabled) {
      try {
        await SupabaseConfig.client.removeChannel(channel);
      } catch (_) {
        // Ignore cleanup errors during sign out.
      }
    }
    for (final controller in _streamControllers.toList()) {
      if (!controller.isClosed) {
        controller.add(const <MentorRequest>[]);
      }
    }
    _revision.value++;
  }

  void _ensureRequestsRealtime() {
    if (!SupabaseConfig.isEnabled) return;
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return;
    if (_requestsChannel != null && _subscribedUid == uid) return;

    final prev = _requestsChannel;
    if (prev != null) {
      SupabaseConfig.client.removeChannel(prev);
    }

    _subscribedUid = uid;
    _requestsChannel = SupabaseConfig.client
        .channel('bunkkerrs:mentor_requests:$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'mentor_requests',
          callback: (_) => _emitRealtimeRequests(),
        )
        .subscribe();
  }

  Future<void> _emitRealtimeRequests() async {
    _revision.value++;
    if (_streamControllers.isEmpty) return;
    try {
      final list = await getMyRequests();
      for (final controller in _streamControllers.toList()) {
        if (!controller.isClosed) {
          controller.add(list);
        }
      }
    } catch (_) {
      // Keep stream alive across transient network glitches.
    }
  }

  /// Live stream of the current user's outgoing & incoming mentor requests.
  Stream<List<MentorRequest>> watchMyRequests() {
    late final StreamController<List<MentorRequest>> controller;
    controller = StreamController<List<MentorRequest>>.broadcast(
      onListen: () {
        _streamControllers.add(controller);
        _ensureRequestsRealtime();
        getMyRequests()
            .then((list) {
              if (!controller.isClosed) {
                controller.add(list);
              }
            })
            .catchError((Object err) {
              if (!controller.isClosed) {
                controller.addError(
                  SeniorServiceException(mapServerError(err)),
                );
              }
            });
      },
      onCancel: () {
        _streamControllers.remove(controller);
        controller.close();
      },
    );
    return controller.stream;
  }

  /// Lists approved mentors filtered by optional topic, female-only flag, and search query.
  Future<List<Senior>> getSeniors({
    SeniorTopic? topic,
    bool femaleOnly = false,
    String? query,
  }) async {
    if (!SupabaseConfig.isEnabled || SupabaseConfig.currentUserId == null) {
      return const [];
    }
    try {
      final cleanQuery = query?.trim();
      final result = await SupabaseConfig.client.rpc(
        'get_seniors',
        params: <String, dynamic>{
          'p_topic': topic?.name,
          'p_female_only': femaleOnly,
          'p_query': (cleanQuery == null || cleanQuery.isEmpty)
              ? null
              : cleanQuery,
        },
      );
      if (result is! List) return const [];
      return result
          .whereType<Map>()
          .map((row) => Senior.fromMap(Map<String, dynamic>.from(row)))
          .toList();
    } catch (error) {
      throw SeniorServiceException(mapServerError(error));
    }
  }

  /// Fetches a single approved mentor profile.
  Future<Senior?> getSenior(String id) async {
    if (!SupabaseConfig.isEnabled || SupabaseConfig.currentUserId == null) {
      return null;
    }
    try {
      final result = await SupabaseConfig.client.rpc(
        'get_senior',
        params: <String, dynamic>{'p_id': id},
      );
      if (result is List && result.isNotEmpty && result.first is Map) {
        return Senior.fromMap(Map<String, dynamic>.from(result.first as Map));
      }
      if (result is Map) {
        return Senior.fromMap(Map<String, dynamic>.from(result));
      }
      return null;
    } catch (error) {
      throw SeniorServiceException(mapServerError(error));
    }
  }

  /// Sends a 1-on-1 request to an approved mentor; returns the created request ID.
  Future<String> sendMentorRequest(String mentorId, String message) async {
    final trimmed = message.trim();
    if (trimmed.isEmpty || trimmed.length > 150) {
      throw const SeniorServiceException(
        'Message must be 1 to 150 characters.',
      );
    }
    final localError = validateSafety(trimmed);
    if (localError != null) {
      throw SeniorSafetyException(localError);
    }
    if (!SupabaseConfig.isEnabled || SupabaseConfig.currentUserId == null) {
      throw const SeniorServiceException(AppStrings.seniorNetworkError);
    }

    try {
      final result = await SupabaseConfig.client.rpc(
        'send_mentor_request',
        params: <String, dynamic>{'p_mentor': mentorId, 'p_message': trimmed},
      );
      await _emitRealtimeRequests();
      return result.toString();
    } catch (error) {
      final mapped = mapServerError(error);
      if (mapped == AppStrings.bannedWordError ||
          mapped == AppStrings.phoneNumberBlockedError) {
        throw SeniorSafetyException(mapped);
      }
      throw SeniorServiceException(mapped);
    }
  }

  /// Accepts or declines an incoming mentor request. Returns conversationId when accepted.
  Future<String?> respondToRequest(String requestId, bool accept) async {
    if (!SupabaseConfig.isEnabled || SupabaseConfig.currentUserId == null) {
      throw const SeniorServiceException(AppStrings.seniorNetworkError);
    }
    try {
      final result = await SupabaseConfig.client.rpc(
        'respond_mentor_request',
        params: <String, dynamic>{'p_id': requestId, 'p_accept': accept},
      );
      await _emitRealtimeRequests();
      if (result == null) return null;
      final str = result.toString().trim();
      return str.isEmpty ? null : str;
    } catch (error) {
      throw SeniorServiceException(mapServerError(error));
    }
  }

  /// Lists my outgoing and incoming requests (excluding blocked users).
  Future<List<MentorRequest>> getMyRequests() async {
    if (!SupabaseConfig.isEnabled || SupabaseConfig.currentUserId == null) {
      return const [];
    }
    try {
      _ensureRequestsRealtime();
      final result = await SupabaseConfig.client.rpc('get_my_requests');
      if (result is! List) return const [];
      return result
          .whereType<Map>()
          .map((row) => MentorRequest.fromMap(Map<String, dynamic>.from(row)))
          .toList();
    } catch (error) {
      throw SeniorServiceException(mapServerError(error));
    }
  }

  /// Applies (or updates application) to become a campus mentor.
  Future<MentorStatus> applyAsMentor({
    required String branch,
    required List<SeniorTopic> topics,
    required String bio,
    required String availability,
  }) async {
    final trimmedBranch = branch.trim();
    final trimmedBio = bio.trim();
    final trimmedAvailability = availability.trim();

    if (trimmedBranch.isEmpty || trimmedBranch.length > 60) {
      throw const SeniorServiceException('Branch must be 1 to 60 characters.');
    }
    if (topics.isEmpty || topics.length > 4) {
      throw const SeniorServiceException('Pick between 1 and 4 topics.');
    }
    if (trimmedBio.isEmpty || trimmedBio.length > 150) {
      throw const SeniorServiceException('Bio must be 1 to 150 characters.');
    }
    if (trimmedAvailability.isEmpty || trimmedAvailability.length > 60) {
      throw const SeniorServiceException(
        'Availability must be 1 to 60 characters.',
      );
    }

    final safetyError =
        validateSafety(trimmedBio) ??
        validateSafety(trimmedBranch) ??
        validateSafety(trimmedAvailability);
    if (safetyError != null) {
      throw SeniorSafetyException(safetyError);
    }
    if (!SupabaseConfig.isEnabled || SupabaseConfig.currentUserId == null) {
      throw const SeniorServiceException(AppStrings.seniorNetworkError);
    }

    try {
      final result = await SupabaseConfig.client.rpc(
        'apply_as_mentor',
        params: <String, dynamic>{
          'p_branch': trimmedBranch,
          'p_topics': topics.take(4).map((t) => t.name).toList(),
          'p_bio': trimmedBio,
          'p_availability': trimmedAvailability,
        },
      );
      _revision.value++;
      return MentorStatus.fromName(result?.toString());
    } catch (error) {
      final mapped = mapServerError(error);
      if (mapped == AppStrings.bannedWordError ||
          mapped == AppStrings.phoneNumberBlockedError) {
        throw SeniorSafetyException(mapped);
      }
      throw SeniorServiceException(mapped);
    }
  }

  /// Updates an approved mentor's live availability status and optional window.
  Future<void> updateAvailability({
    required bool isAvailableNow,
    String? availability,
  }) async {
    final cleanAvail = availability?.trim();
    if (cleanAvail != null && cleanAvail.isNotEmpty) {
      if (cleanAvail.length > 60) {
        throw const SeniorServiceException(
          'Availability must be up to 60 characters.',
        );
      }
      final safetyError = validateSafety(cleanAvail);
      if (safetyError != null) {
        throw SeniorSafetyException(safetyError);
      }
    }
    if (!SupabaseConfig.isEnabled || SupabaseConfig.currentUserId == null) {
      throw const SeniorServiceException(AppStrings.seniorNetworkError);
    }

    try {
      await SupabaseConfig.client.rpc(
        'update_mentor_availability',
        params: <String, dynamic>{
          'p_available_now': isAvailableNow,
          'p_availability': (cleanAvail == null || cleanAvail.isEmpty)
              ? null
              : cleanAvail,
        },
      );
      _revision.value++;
    } catch (error) {
      throw SeniorServiceException(mapServerError(error));
    }
  }

  /// Reads ONLY the signed-in user's own `mentor_profiles` row via RLS.
  Future<MyMentorProfile> getMyMentorStatus() async {
    if (!SupabaseConfig.isEnabled) {
      return const MyMentorProfile(status: MentorStatus.none);
    }
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) {
      return const MyMentorProfile(status: MentorStatus.none);
    }
    try {
      final row = await SupabaseConfig.client
          .from('mentor_profiles')
          .select('branch, topics, bio, availability, is_available_now, status')
          .eq('user_id', uid)
          .maybeSingle();
      return MyMentorProfile.fromMap(row);
    } catch (error) {
      throw SeniorServiceException(mapServerError(error));
    }
  }

  /// Posts a new campus Q&A question; returns its UUID.
  Future<String> postQuestion(
    SeniorTopic topic,
    String title,
    String body,
  ) async {
    final trimmedTitle = title.trim();
    final trimmedBody = body.trim();
    if (trimmedTitle.length < 5 || trimmedTitle.length > 80) {
      throw const SeniorServiceException('Title must be 5 to 80 characters.');
    }
    if (trimmedBody.length > 400) {
      throw const SeniorServiceException(
        'Details must be 400 characters or less.',
      );
    }
    final localError =
        validateSafety(trimmedTitle) ?? validateSafety(trimmedBody);
    if (localError != null) {
      throw SeniorSafetyException(localError);
    }
    if (!SupabaseConfig.isEnabled || SupabaseConfig.currentUserId == null) {
      throw const SeniorServiceException(AppStrings.seniorNetworkError);
    }

    try {
      final result = await SupabaseConfig.client.rpc(
        'post_question',
        params: <String, dynamic>{
          'p_topic': topic.name,
          'p_title': trimmedTitle,
          'p_body': trimmedBody,
        },
      );
      _revision.value++;
      return result.toString();
    } catch (error) {
      final mapped = mapServerError(error);
      if (mapped == AppStrings.bannedWordError ||
          mapped == AppStrings.phoneNumberBlockedError) {
        throw SeniorSafetyException(mapped);
      }
      throw SeniorServiceException(mapped);
    }
  }

  /// Fetches visible Q&A questions optionally filtered by topic.
  Future<List<Question>> getQuestions({SeniorTopic? topic}) async {
    if (!SupabaseConfig.isEnabled || SupabaseConfig.currentUserId == null) {
      return const [];
    }
    try {
      final result = await SupabaseConfig.client.rpc(
        'get_questions',
        params: <String, dynamic>{'p_topic': topic?.name, 'p_id': null},
      );
      if (result is! List) return const [];
      return result
          .whereType<Map>()
          .map((row) => Question.fromMap(Map<String, dynamic>.from(row)))
          .toList();
    } catch (error) {
      throw SeniorServiceException(mapServerError(error));
    }
  }

  /// Fetches a single visible Q&A question by id.
  Future<Question?> getQuestion(String id) async {
    if (!SupabaseConfig.isEnabled || SupabaseConfig.currentUserId == null) {
      return null;
    }
    try {
      final result = await SupabaseConfig.client.rpc(
        'get_questions',
        params: <String, dynamic>{'p_topic': null, 'p_id': id},
      );
      if (result is List && result.isNotEmpty && result.first is Map) {
        return Question.fromMap(Map<String, dynamic>.from(result.first as Map));
      }
      if (result is Map) {
        return Question.fromMap(Map<String, dynamic>.from(result));
      }
      return null;
    } catch (error) {
      throw SeniorServiceException(mapServerError(error));
    }
  }

  /// Approved mentors post an answer to a question; returns answer UUID.
  Future<String> postAnswer(String questionId, String body) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty || trimmed.length > 1000) {
      throw const SeniorServiceException(
        'Answer must be 1 to 1000 characters.',
      );
    }
    final localError = validateSafety(trimmed);
    if (localError != null) {
      throw SeniorSafetyException(localError);
    }
    if (!SupabaseConfig.isEnabled || SupabaseConfig.currentUserId == null) {
      throw const SeniorServiceException(AppStrings.seniorNetworkError);
    }

    try {
      final result = await SupabaseConfig.client.rpc(
        'post_answer',
        params: <String, dynamic>{'p_question': questionId, 'p_body': trimmed},
      );
      _revision.value++;
      return result.toString();
    } catch (error) {
      final mapped = mapServerError(error);
      if (mapped == AppStrings.bannedWordError ||
          mapped == AppStrings.phoneNumberBlockedError) {
        throw SeniorSafetyException(mapped);
      }
      throw SeniorServiceException(mapped);
    }
  }

  /// Fetches visible answers for a question ordered by upvotes descending.
  Future<List<Answer>> getAnswers(String questionId) async {
    if (!SupabaseConfig.isEnabled || SupabaseConfig.currentUserId == null) {
      return const [];
    }
    try {
      final result = await SupabaseConfig.client.rpc(
        'get_answers',
        params: <String, dynamic>{'p_question': questionId},
      );
      if (result is! List) return const [];
      return result
          .whereType<Map>()
          .map((row) => Answer.fromMap(Map<String, dynamic>.from(row)))
          .toList();
    } catch (error) {
      throw SeniorServiceException(mapServerError(error));
    }
  }

  /// Toggles an upvote on `'question'` or `'answer'`.
  Future<SeniorVoteResult> toggleVote({
    required String type,
    required String id,
  }) async {
    if (!SupabaseConfig.isEnabled || SupabaseConfig.currentUserId == null) {
      throw const SeniorServiceException(AppStrings.seniorNetworkError);
    }
    try {
      final result = await SupabaseConfig.client.rpc(
        'toggle_vote',
        params: <String, dynamic>{'p_type': type, 'p_id': id},
      );
      Map<String, dynamic>? row;
      if (result is List && result.isNotEmpty && result.first is Map) {
        row = Map<String, dynamic>.from(result.first as Map);
      } else if (result is Map) {
        row = Map<String, dynamic>.from(result);
      }
      _revision.value++;
      return SeniorVoteResult(
        upvotes: (row?['upvotes_count'] as num?)?.toInt() ?? 0,
        isUpvoted: row?['is_upvoted'] == true,
      );
    } catch (error) {
      throw SeniorServiceException(mapServerError(error));
    }
  }

  /// Reports a question, answer, or mentor (`type` = `'question' | 'answer' | 'mentor'`).
  Future<void> reportContent({
    required String type,
    required String id,
    String reason = '',
  }) async {
    if (!SupabaseConfig.isEnabled || SupabaseConfig.currentUserId == null) {
      throw const SeniorServiceException(AppStrings.seniorNetworkError);
    }
    try {
      await SupabaseConfig.client.rpc(
        'report_content',
        params: <String, dynamic>{
          'p_type': type,
          'p_id': id,
          'p_reason': reason.trim(),
        },
      );
    } catch (error) {
      throw SeniorServiceException(mapServerError(error));
    }
  }

  /// Bumps revision so screens refresh immediately after a local Block action.
  void notifyChanged() {
    _revision.value++;
  }
}
