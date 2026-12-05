import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:bunkkerrs/models/answer.dart';
import 'package:bunkkerrs/models/app_user.dart';
import 'package:bunkkerrs/models/mentor_request.dart';
import 'package:bunkkerrs/models/mentor_status.dart';
import 'package:bunkkerrs/models/question.dart';
import 'package:bunkkerrs/models/senior.dart';
import 'package:bunkkerrs/models/senior_topic.dart';
import 'package:bunkkerrs/screens/ask_question_screen.dart';
import 'package:bunkkerrs/screens/become_mentor_screen.dart';
import 'package:bunkkerrs/screens/chat_screen.dart';
import 'package:bunkkerrs/screens/mentor_inbox_screen.dart';
import 'package:bunkkerrs/screens/my_requests_screen.dart';
import 'package:bunkkerrs/screens/question_detail_screen.dart';
import 'package:bunkkerrs/screens/senior_profile_screen.dart';
import 'package:bunkkerrs/screens/seniors_screen.dart';
import 'package:bunkkerrs/services/block_service.dart';
import 'package:bunkkerrs/services/chat_service.dart';
import 'package:bunkkerrs/services/senior_service.dart';
import 'package:bunkkerrs/theme/app_strings.dart';
import 'package:bunkkerrs/theme/app_theme.dart';
import 'package:bunkkerrs/widgets/home/seniors_guidance_banner.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  const femaleJunior = AppUser(
    id: 'u-female-1',
    name: 'Ananya',
    email: 'ananya@college.edu',
    college: 'BTech Campus',
    year: '2nd',
    gender: 'Female',
    isVerified: true,
  );

  const maleJunior = AppUser(
    id: 'u-male-2',
    name: 'Rohan',
    email: 'rohan@college.edu',
    college: 'BTech Campus',
    year: '2nd',
    gender: 'Male',
    isVerified: true,
  );

  const eligibleSeniorUser = AppUser(
    id: 'u-senior-3',
    name: 'Aarav',
    email: 'aarav@college.edu',
    college: 'BTech Campus',
    year: '3rd',
    gender: 'Male',
    isVerified: true,
  );

  const blockService = BlockService();
  const chatService = ChatService();

  setUp(() {
    blockService.clearBlocked();
  });

  tearDown(() {
    blockService.clearBlocked();
  });

  group('SeniorService validation, error mapping & model fromMap tests', () {
    test('validateSafety catches phone numbers and banned words', () {
      expect(
        SeniorService.validateSafety('Call me on +91 98765-43210'),
        AppStrings.phoneNumberBlockedError,
      );
      expect(
        SeniorService.validateSafety('Ping 98765.43210 asap'),
        AppStrings.phoneNumberBlockedError,
      );
      expect(
        SeniorService.validateSafety('Total idiot reply'),
        AppStrings.bannedWordError,
      );
      expect(SeniorService.validateSafety('Need resume tips for SWE'), isNull);
    });

    test('mapServerError maps every documented SQL/Postgres error code', () {
      expect(
        SeniorService.mapServerError(
          const PostgrestException(message: 'phone_number'),
        ),
        AppStrings.phoneNumberBlockedError,
      );
      expect(
        SeniorService.mapServerError(
          const PostgrestException(message: 'disrespectful'),
        ),
        AppStrings.bannedWordError,
      );
      expect(
        SeniorService.mapServerError(
          const PostgrestException(message: 'rate_limited'),
        ),
        AppStrings.rateLimitedError,
      );
      expect(
        SeniorService.mapServerError(
          const PostgrestException(message: 'blocked'),
        ),
        AppStrings.blockedActionError,
      );
      expect(
        SeniorService.mapServerError(
          const PostgrestException(message: 'not_a_mentor'),
        ),
        AppStrings.notAMentorError,
      );
      expect(
        SeniorService.mapServerError(
          const PostgrestException(message: 'not_eligible'),
        ),
        AppStrings.mentoringOpensThirdYear,
      );
      expect(
        SeniorService.mapServerError(
          const PostgrestException(
            message: 'duplicate key value violates unique constraint',
            code: '23505',
          ),
        ),
        AppStrings.duplicateRequestError,
      );
      expect(
        SeniorService.mapServerError(const SocketException('offline')),
        AppStrings.seniorNetworkError,
      );
    });

    test('fromMap factories parse Supabase RPC rows cleanly', () {
      final senior = Senior.fromMap({
        'user_id': 's-1',
        'name': 'Aditi Kulkarni',
        'emoji_avatar': '👩‍💻',
        'college': 'NIT',
        'branch': 'CSE',
        'year': 'Alumni',
        'gender': 'Female',
        'bio': 'SDE at Razorpay',
        'topics': ['placements', 'dsa'],
        'is_verified': true,
        'helped_count': 19,
        'availability': 'Weekends',
        'is_available_now': true,
      });
      expect(senior.year, 'Alumni');
      expect(senior.topics, [SeniorTopic.placements, SeniorTopic.dsa]);
      expect(senior.helpedCount, 19);

      final q = Question.fromMap({
        'id': 'q-1',
        'author_id': 'u-1',
        'author_name': 'Riya',
        'author_emoji': '🌸',
        'topic': 'internships',
        'title': 'Off-campus referrals?',
        'body': 'When do summer forms open?',
        'created_at': '2026-12-04T06:00:00Z',
        'upvotes_count': 7,
        'answers_count': 2,
        'is_upvoted': true,
      });
      expect(q.topic, SeniorTopic.internships);
      expect(q.upvotes, 7);
      expect(q.resolvedAnswersCount, 2);
      expect(q.isUpvotedByMe, isTrue);

      final a = Answer.fromMap({
        'id': 'a-1',
        'question_id': 'q-1',
        'author_id': 's-1',
        'mentor_name': 'Aditi Kulkarni',
        'mentor_emoji': '👩‍💻',
        'mentor_college': 'NIT',
        'mentor_branch': 'CSE',
        'mentor_year': 'Alumni',
        'mentor_is_verified': true,
        'body': 'Apply by August with strong projects.',
        'created_at': '2026-12-04T07:00:00Z',
        'upvotes_count': 5,
        'is_upvoted': false,
      });
      expect(a.senior.isVerified, isTrue);
      expect(a.text, 'Apply by August with strong projects.');

      final req = MentorRequest.fromMap({
        'id': 'mr-1',
        'junior_id': 'u-1',
        'mentor_id': 's-1',
        'other_user_id': 's-1',
        'other_name': 'Aditi',
        'other_emoji': '👩‍💻',
        'other_year': 'Alumni',
        'message': 'Need resume review',
        'status': 'accepted',
        'direction': 'outgoing',
        'conversation_id': 'conv-99',
        'created_at': '2026-12-04T07:30:00Z',
      });
      expect(req.status, MentorRequestStatus.accepted);
      expect(req.direction, MentorRequestDirection.outgoing);
      expect(req.conversationId, 'conv-99');

      final profile = MyMentorProfile.fromMap({
        'status': 'approved',
        'branch': 'ECE',
        'topics': ['coding'],
        'bio': 'Love embedded & C++',
        'availability': 'Evenings',
        'is_available_now': true,
      });
      expect(profile.status, MentorStatus.approved);
      expect(profile.isAvailableNow, isTrue);
    });
  });

  group('Ask a Senior widget flows with Supabase-shaped service', () {
    testWidgets(
      'SeniorsScreen shows Female toggle only to Female users, opens MyRequests, and posts Q&A',
      (WidgetTester tester) async {
        final service = _TestSeniorService();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: SeniorsScreen(
              currentUser: maleJunior,
              seniorService: service,
              chatService: chatService,
              blockService: blockService,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.femaleSeniorsOnly), findsNothing);
        expect(find.text('Aditi Kulkarni'), findsOneWidget);

        await tester.tap(find.byTooltip(AppStrings.myRequestsTitle));
        await tester.pumpAndSettle();
        expect(find.byType(MyRequestsScreen), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: SeniorsScreen(
              currentUser: femaleJunior,
              seniorService: service,
              chatService: chatService,
              blockService: blockService,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.femaleSeniorsOnly), findsOneWidget);

        // Switch to Q&A tab and post a new question
        await tester.tap(find.text(AppStrings.qaTab));
        await tester.pumpAndSettle();
        await tester.tap(find.text(AppStrings.askQuestionButton));
        await tester.pumpAndSettle();
        expect(find.byType(AskQuestionScreen), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'How do off-campus coding tests work?',
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'Looking for preparation order in 3rd year.',
        );
        await tester.ensureVisible(find.text(AppStrings.postQuestionButton));
        await tester.tap(find.text(AppStrings.postQuestionButton));
        await tester.pumpAndSettle();

        expect(find.byType(SeniorsScreen), findsOneWidget);
        expect(
          find.text('How do off-campus coding tests work?'),
          findsOneWidget,
        );
        service.dispose();
      },
    );

    testWidgets(
      'SeniorProfileScreen streams pending -> accepted and opens ChatScreen',
      (WidgetTester tester) async {
        final service = _TestSeniorService();
        final senior = service.seniors.first;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: SeniorProfileScreen(
              senior: senior,
              seniorService: service,
              chatService: chatService,
              blockService: blockService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text(AppStrings.requestChatButton));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextFormField),
          'Hi! Could you guide me on mock interviews?',
        );
        await tester.pump();
        await tester.ensureVisible(find.text(AppStrings.sendRequestButton));
        await tester.tap(find.text(AppStrings.sendRequestButton));
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text(AppStrings.requestSentBanner), findsOneWidget);

        // Simulate realtime acceptance from mentor side
        service.acceptRequestForSenior(senior.id, conversationId: 'conv-1');
        await tester.pumpAndSettle();

        expect(find.text(AppStrings.openChatButton), findsOneWidget);
        await tester.tap(find.text(AppStrings.openChatButton));
        await tester.pumpAndSettle();
        expect(find.byType(ChatScreen), findsOneWidget);
        service.dispose();
      },
    );

    testWidgets(
      'QuestionDetailScreen shows answer box only to approved mentors & hides blocked senior',
      (WidgetTester tester) async {
        final service = _TestSeniorService(
          myMentorProfile: const MyMentorProfile(
            status: MentorStatus.approved,
            branch: 'CSE',
            topics: [SeniorTopic.dsa],
            bio: 'Happy to help',
            availability: 'Evenings',
            isAvailableNow: true,
          ),
        );
        final q = service.questions.first;
        final answerSeniorName =
            service.answersByQuestion[q.id]!.first.senior.name;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: QuestionDetailScreen(
              question: q,
              seniorService: service,
              chatService: chatService,
              blockService: blockService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(AppStrings.writeAnswerLabel), findsOneWidget);
        expect(find.text(answerSeniorName), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField),
          'Practice medium graph and DP patterns consistently.',
        );
        await tester.ensureVisible(find.text(AppStrings.postAnswerButton));
        await tester.tap(find.text(AppStrings.postAnswerButton));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.text('Practice medium graph and DP patterns consistently.'),
        );
        expect(
          find.text('Practice medium graph and DP patterns consistently.'),
          findsOneWidget,
        );

        // Block senior from answer menu
        await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(AppStrings.blockMenuItem));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(AppStrings.blockMenuItem),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(answerSeniorName), findsNothing);
        service.dispose();
      },
    );

    testWidgets(
      'BecomeMentorScreen gates 2nd year, allows 3rd year apply, and shows approved controls + inbox',
      (WidgetTester tester) async {
        final service = _TestSeniorService();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: BecomeMentorScreen(
              currentUser: maleJunior,
              seniorService: service,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.mentoringOpensThirdYear), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: BecomeMentorScreen(
              currentUser: eligibleSeniorUser,
              seniorService: service,
              chatService: chatService,
              blockService: blockService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).at(0), 'CSE');
        await tester.tap(find.text(SeniorTopic.dsa.label));
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'Happy to guide juniors on DSA and internships.',
        );
        await tester.ensureVisible(find.text(AppStrings.applyButton));
        await tester.tap(find.text(AppStrings.applyButton));
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.mentorApplicationSent), findsWidgets);

        // Now verify approved state controls & MentorInboxScreen
        final approvedService = _TestSeniorService(
          myMentorProfile: const MyMentorProfile(
            status: MentorStatus.approved,
            branch: 'CSE',
            topics: [SeniorTopic.dsa],
            bio: 'Senior mentor',
            availability: 'Evenings',
            isAvailableNow: false,
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: BecomeMentorScreen(
              key: const ValueKey('approved-mentor-view'),
              currentUser: eligibleSeniorUser,
              seniorService: approvedService,
              chatService: chatService,
              blockService: blockService,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.mentorApprovedBanner), findsOneWidget);
        expect(find.text(AppStrings.availableNowToggle), findsOneWidget);

        await tester.tap(find.text(AppStrings.openMentorInbox));
        await tester.pumpAndSettle();
        expect(find.byType(MentorInboxScreen), findsOneWidget);
        expect(find.text(AppStrings.noIncomingRequestsEmpty), findsOneWidget);
        service.dispose();
        approvedService.dispose();
      },
    );

    testWidgets(
      'SeniorsGuidanceBanner shows Explore, hides empty avatars, and shows mentor inbox badge when approved',
      (WidgetTester tester) async {
        bool inboxTapped = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: SeniorsGuidanceBanner(
                mentorAvatars: const ['👩‍💻', '🧑‍🔬'],
                isApprovedMentor: true,
                pendingIncomingCount: 2,
                onExploreTap: () {},
                onInboxTap: () => inboxTapped = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(AppStrings.exploreButton), findsOneWidget);
        expect(find.text('👩‍💻'), findsOneWidget);
        expect(
          find.text('${AppStrings.mentorInboxTitle}: 2 pending requests'),
          findsOneWidget,
        );

        await tester.tap(
          find.text('${AppStrings.mentorInboxTitle}: 2 pending requests'),
        );
        expect(inboxTapped, isTrue);
      },
    );
  });
}

class _TestSeniorService implements SeniorService {
  _TestSeniorService({MyMentorProfile? myMentorProfile})
    : _myMentorProfile =
          myMentorProfile ?? const MyMentorProfile(status: MentorStatus.none);

  final ValueNotifier<int> _changes = ValueNotifier<int>(0);
  final StreamController<List<MentorRequest>> _reqStreamController =
      StreamController<List<MentorRequest>>.broadcast();

  MyMentorProfile _myMentorProfile;

  final List<Senior> seniors = [
    const Senior(
      id: 'sr-01',
      name: 'Aditi Kulkarni',
      emojiAvatar: '👩‍💻',
      college: 'NIT Surathkal',
      branch: 'CSE',
      year: 'Alumni',
      gender: 'Female',
      bio: 'SDE at a product startup. Happy to help with DSA & placements.',
      topics: [SeniorTopic.placements, SeniorTopic.dsa],
      isVerified: true,
      helpedCount: 14,
      availability: 'Weekday evenings',
      isAvailableNow: true,
    ),
    const Senior(
      id: 'sr-02',
      name: 'Siddharth Verma',
      emojiAvatar: '🧑‍🔬',
      college: 'IIIT Delhi',
      branch: 'ECE',
      year: '4th',
      gender: 'Male',
      bio: 'Intern mentor for core & software switches.',
      topics: [SeniorTopic.internships, SeniorTopic.coding],
      isVerified: true,
      helpedCount: 8,
      availability: 'Weekends',
      isAvailableNow: false,
    ),
  ];

  final List<Question> questions = [
    Question(
      id: 'q-1',
      authorId: 'u-stu-9',
      authorName: 'Kunal',
      authorEmoji: '🎧',
      topic: SeniorTopic.dsa,
      title: 'Best roadmap for trees and graphs?',
      body: 'Feeling stuck on medium recursion problems.',
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      upvotes: 12,
      answersCount: 1,
      answers: const [],
    ),
  ];

  final Map<String, List<Answer>> answersByQuestion = {
    'q-1': [
      Answer(
        id: 'a-1',
        questionId: 'q-1',
        senior: const Senior(
          id: 'sr-01',
          name: 'Aditi Kulkarni',
          emojiAvatar: '👩‍💻',
          college: 'NIT Surathkal',
          branch: 'CSE',
          year: 'Alumni',
          gender: 'Female',
          bio: 'SDE at product startup.',
          topics: [SeniorTopic.dsa],
          isVerified: true,
          helpedCount: 14,
          availability: 'Weekday evenings',
          isAvailableNow: true,
        ),
        text: 'Start with BFS/DFS grid problems first.',
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
        upvotes: 5,
      ),
    ],
  };

  final List<MentorRequest> _requests = <MentorRequest>[];

  void dispose() {
    _changes.dispose();
    _reqStreamController.close();
  }

  void _emitRequests() {
    if (!_reqStreamController.isClosed) {
      _reqStreamController.add(List<MentorRequest>.from(_requests));
    }
    _changes.value++;
  }

  void acceptRequestForSenior(
    String seniorId, {
    required String conversationId,
  }) {
    for (var i = 0; i < _requests.length; i++) {
      if (_requests[i].mentorId == seniorId) {
        _requests[i] = _requests[i].copyWith(
          status: MentorRequestStatus.accepted,
          conversationId: conversationId,
          respondedAt: DateTime.now(),
        );
      }
    }
    _emitRequests();
  }

  @override
  ValueListenable<int> get changes => _changes;

  @override
  Stream<List<MentorRequest>> watchMyRequests() async* {
    yield List<MentorRequest>.from(_requests);
    yield* _reqStreamController.stream;
  }

  @override
  Future<List<Senior>> getSeniors({
    SeniorTopic? topic,
    bool femaleOnly = false,
    String? query,
  }) async {
    return seniors.where((s) {
      if (femaleOnly && s.gender.toLowerCase() != 'female') return false;
      if (topic != null && !s.topics.contains(topic)) return false;
      if (query != null && query.trim().isNotEmpty) {
        final q = query.trim().toLowerCase();
        return s.name.toLowerCase().contains(q) ||
            s.branch.toLowerCase().contains(q);
      }
      return true;
    }).toList();
  }

  @override
  Future<Senior?> getSenior(String id) async {
    for (final s in seniors) {
      if (s.id == id) return s;
    }
    return null;
  }

  @override
  Future<String> sendMentorRequest(String mentorId, String message) async {
    final err = SeniorService.validateSafety(message);
    if (err != null) throw SeniorSafetyException(err);
    final mentor = seniors.firstWhere((s) => s.id == mentorId);
    final id = 'mr-${_requests.length + 1}';
    _requests.insert(
      0,
      MentorRequest(
        id: id,
        juniorId: 'me',
        mentorId: mentorId,
        senior: mentor,
        message: message.trim(),
        status: MentorRequestStatus.pending,
        direction: MentorRequestDirection.outgoing,
        createdAt: DateTime.now(),
      ),
    );
    _emitRequests();
    return id;
  }

  @override
  Future<String?> respondToRequest(String requestId, bool accept) async {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return null;
    final convId = accept ? 'conv-1' : null;
    _requests[idx] = _requests[idx].copyWith(
      status: accept
          ? MentorRequestStatus.accepted
          : MentorRequestStatus.declined,
      conversationId: convId,
      respondedAt: DateTime.now(),
    );
    _emitRequests();
    return convId;
  }

  @override
  Future<List<MentorRequest>> getMyRequests() async =>
      List<MentorRequest>.from(_requests);

  @override
  Future<MentorStatus> applyAsMentor({
    required String branch,
    required List<SeniorTopic> topics,
    required String bio,
    required String availability,
  }) async {
    final err = SeniorService.validateSafety(bio);
    if (err != null) throw SeniorSafetyException(err);
    _myMentorProfile = MyMentorProfile(
      status: MentorStatus.pending,
      branch: branch,
      topics: topics,
      bio: bio,
      availability: availability,
      isAvailableNow: false,
    );
    _changes.value++;
    return MentorStatus.pending;
  }

  @override
  Future<void> updateAvailability({
    required bool isAvailableNow,
    String? availability,
  }) async {
    _myMentorProfile = MyMentorProfile(
      status: _myMentorProfile.status,
      branch: _myMentorProfile.branch,
      topics: _myMentorProfile.topics,
      bio: _myMentorProfile.bio,
      availability: availability ?? _myMentorProfile.availability,
      isAvailableNow: isAvailableNow,
    );
    _changes.value++;
  }

  @override
  Future<MyMentorProfile> getMyMentorStatus() async => _myMentorProfile;

  @override
  Future<String> postQuestion(
    SeniorTopic topic,
    String title,
    String body,
  ) async {
    final err =
        SeniorService.validateSafety(title) ??
        SeniorService.validateSafety(body);
    if (err != null) throw SeniorSafetyException(err);
    final qId = 'q-${questions.length + 10}';
    questions.insert(
      0,
      Question(
        id: qId,
        authorId: 'me',
        authorName: 'Ananya',
        authorEmoji: '😎',
        topic: topic,
        title: title.trim(),
        body: body.trim(),
        createdAt: DateTime.now(),
        upvotes: 0,
        answersCount: 0,
        answers: const [],
      ),
    );
    _changes.value++;
    return qId;
  }

  @override
  Future<List<Question>> getQuestions({SeniorTopic? topic}) async {
    if (topic == null) return List<Question>.from(questions);
    return questions.where((q) => q.topic == topic).toList();
  }

  @override
  Future<Question?> getQuestion(String id) async {
    for (final q in questions) {
      if (q.id == id) return q;
    }
    return null;
  }

  @override
  Future<String> postAnswer(String questionId, String body) async {
    final err = SeniorService.validateSafety(body);
    if (err != null) throw SeniorSafetyException(err);
    final aId = 'a-${DateTime.now().microsecondsSinceEpoch}';
    final list = answersByQuestion.putIfAbsent(questionId, () => <Answer>[]);
    list.add(
      Answer(
        id: aId,
        questionId: questionId,
        senior: seniors.last,
        text: body.trim(),
        createdAt: DateTime.now(),
        upvotes: 0,
      ),
    );
    _changes.value++;
    return aId;
  }

  @override
  Future<List<Answer>> getAnswers(String questionId) async {
    return List<Answer>.from(answersByQuestion[questionId] ?? const []);
  }

  @override
  Future<SeniorVoteResult> toggleVote({
    required String type,
    required String id,
  }) async {
    if (type == 'question') {
      final idx = questions.indexWhere((q) => q.id == id);
      if (idx != -1) {
        final q = questions[idx];
        final next = !q.isUpvotedByMe;
        final nextVotes = q.upvotes + (next ? 1 : -1);
        questions[idx] = q.copyWith(upvotes: nextVotes, isUpvotedByMe: next);
        return SeniorVoteResult(upvotes: nextVotes, isUpvoted: next);
      }
    }
    return const SeniorVoteResult(upvotes: 1, isUpvoted: true);
  }

  @override
  Future<void> reportContent({
    required String type,
    required String id,
    String reason = '',
  }) async {}

  @override
  void notifyChanged() {
    _changes.value++;
  }
}
