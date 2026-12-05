import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:bunkkerrs/main.dart';
import 'package:bunkkerrs/models/app_notification.dart';
import 'package:bunkkerrs/models/app_user.dart';
import 'package:bunkkerrs/models/conversation.dart';
import 'package:bunkkerrs/models/plan_type.dart';
import 'package:bunkkerrs/models/today_plan.dart';
import 'package:bunkkerrs/screens/chat_screen.dart';
import 'package:bunkkerrs/screens/connections_screen.dart';
import 'package:bunkkerrs/screens/edit_profile_screen.dart';
import 'package:bunkkerrs/screens/login_screen.dart';
import 'package:bunkkerrs/screens/main_shell.dart';
import 'package:bunkkerrs/screens/signup_screen.dart';
import 'package:bunkkerrs/screens/today_plan_screen.dart';
import 'package:bunkkerrs/screens/verify_email_screen.dart';
import 'package:bunkkerrs/services/auth_service.dart';
import 'package:bunkkerrs/services/match_service.dart';
import 'package:bunkkerrs/services/notification_service.dart';
import 'package:bunkkerrs/services/plan_service.dart';
import 'package:bunkkerrs/services/profile_service.dart';
import 'package:bunkkerrs/services/supabase_mappers.dart';
import 'package:bunkkerrs/theme/app_strings.dart';
import 'package:bunkkerrs/theme/app_theme.dart';
import 'package:bunkkerrs/widgets/gradient_button.dart';
import 'package:bunkkerrs/widgets/home/today_plan_hero_card.dart';
import 'package:bunkkerrs/widgets/notification_panel.dart';
import 'package:bunkkerrs/widgets/student_card.dart';

String _expectedTimeGreeting(String firstName) {
  return AppStrings.heyGreeting(firstName);
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'Light theme, English copy, Bento Home, Quest/Jams, Matches, Chats & Logout on 360x640',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.runAsync(() => const AuthService().logout());

      await tester.pumpWidget(const BunkkerrsApp());
      await tester.pump(const Duration(milliseconds: 2600));
      await tester.pumpAndSettle();

      // 3D Splash transitioned cleanly to 3D Welcome Onboarding -> Skip to Login screen.
      expect(find.text('Step 01'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.welcomeBack), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.collegeEmailHint),
        'aarav@du.ac.in',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.passwordHint),
        'password123',
      );
      await tester.tap(find.text(AppStrings.loginButton));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      // Bento Home loads with greeting, streak pill, Hero, Bento row, Campus pulse, Open jams, Happening soon, Ask a senior, Safety strip.
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pumpAndSettle();

      expect(find.text(_expectedTimeGreeting('Aarav')), findsOneWidget);
      expect(find.text('Delhi University'), findsOneWidget);
      expect(find.text(AppStrings.streakDaysLabel(5)), findsOneWidget);
      expect(find.text(AppStrings.whatsTheVibeToday), findsOneWidget);
      expect(find.text(AppStrings.freeHourTitle), findsOneWidget);
      expect(find.text(AppStrings.dailyQuestTitle), findsOneWidget);
      expect(find.text(AppStrings.campusPulseTitle), findsOneWidget);

      // Complete Daily Quest -> increases streak to 6 days.
      await tester.ensureVisible(find.text(AppStrings.markDoneButton));
      await tester.tap(find.text(AppStrings.markDoneButton));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.streakDaysLabel(6)), findsOneWidget);
      expect(find.text(AppStrings.questDoneLabel), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Open jams Join toggle.
      await tester.ensureVisible(find.text(AppStrings.openJamsTitle));
      await tester.tap(find.text(AppStrings.joinButton).first);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.joinedButton), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Ask a senior "Explore" button opens SeniorsScreen.
      await tester.ensureVisible(find.text(AppStrings.exploreButton));
      await tester.tap(find.text(AppStrings.exploreButton));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.seniorsTitle), findsOneWidget);
      expect(find.text(AppStrings.mentorsTab), findsOneWidget);
      await tester.pageBack();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      // Safety strip opens Safety tips sheet.
      await tester.ensureVisible(find.text(AppStrings.safetyTipsLink));
      await tester.tap(find.text(AppStrings.safetyTipsLink));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.gotItButton), findsOneWidget);
      await tester.tap(find.text(AppStrings.gotItButton));
      await tester.pumpAndSettle();

      // Switch to Chats tab (unread badge 3 -> open chat -> 1).
      expect(
        find.descendant(
          of: find.byType(FloatingNavDock),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text(AppStrings.navChats));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.chatsSubtitle), findsOneWidget);
      await tester.tap(find.text('Ananya Verma'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.chatSafetyBanner), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'See you at 2 PM!');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('See you at 2 PM!'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      // System back from non-Home tab returns to Home.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(_expectedTimeGreeting('Aarav')), findsOneWidget);

      // Select Locking in (Study) -> Set my vibe -> triggers sparkle animation & shows See matches.
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, 800),
      );
      await tester.pumpAndSettle();
      final studyPill = find.text(AppStrings.planStudySubtitle).first;
      await tester.scrollUntilVisible(
        studyPill,
        150,
        scrollable: find.descendant(
          of: find.byType(TodayPlanHeroCard),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(studyPill);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(AppStrings.setMyVibeButton));
      await tester.tap(find.text(AppStrings.setMyVibeButton));
      await tester.pump(const Duration(milliseconds: 1400));
      await tester.pumpAndSettle();

      expect(
        find.text(AppStrings.todaysPlanLabel(AppStrings.planStudySubtitle)),
        findsOneWidget,
      );
      expect(find.text(AppStrings.studentsSameVibe(3)), findsOneWidget);

      // Open Matches via Free hour? bento card ("Find a buddy now").
      await tester.ensureVisible(find.text(AppStrings.findBuddyNow));
      await tester.tap(find.text(AppStrings.findBuddyNow));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Rohan Kulkarni'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      final rohanCard = find.ancestor(
        of: find.text('Rohan Kulkarni'),
        matching: find.byType(StudentCard),
      );
      final rohanRequestButton = find.descendant(
        of: rohanCard,
        matching: find.text(AppStrings.sendBuddyRequest),
      );
      await tester.scrollUntilVisible(
        rohanRequestButton,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(rohanRequestButton);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      final rohanMessageButton = find.descendant(
        of: rohanCard,
        matching: find.text(AppStrings.messageButton),
      );
      await tester.scrollUntilVisible(
        rohanMessageButton,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(rohanMessageButton);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      // Block Rohan from chat menu -> removed from Matches.
      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.blockMenuItem));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(TextButton, AppStrings.blockMenuItem),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.text('Rohan Kulkarni'), findsNothing);

      await tester.pageBack();
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pumpAndSettle();

      // Events -> Register for an event -> verify live cross-tab sync on Profile.
      await tester.tap(find.text(AppStrings.navEvents));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Smart India Hackathon Prep Jam'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.registerButton));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.registeredButton), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      // Profile -> live stats (1 Connection, 1 Event Joined, 6 Day Streak), Blocked -> Unblock -> Edit -> Logout.
      await tester.tap(find.text(AppStrings.navProfile));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('6'), findsOneWidget);
      expect(find.text(AppStrings.connectionsStat), findsOneWidget);
      expect(find.text(AppStrings.eventsJoinedStat), findsOneWidget);
      expect(find.text(AppStrings.darkModeTitle), findsNothing);

      await tester.ensureVisible(find.text(AppStrings.blockedUsersRowTitle(1)));
      await tester.tap(find.text(AppStrings.blockedUsersRowTitle(1)));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.unblockButton));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(TextButton, AppStrings.unblockButton),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.noBlockedUsersTitle), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text(AppStrings.editProfileRowTitle));
      await tester.tap(find.text(AppStrings.editProfileRowTitle));
      await tester.pumpAndSettle();
      await tester.tap(find.text('🚀'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.fullNameHint),
        'Kabir Verma',
      );
      await tester.ensureVisible(find.text(AppStrings.saveButton));
      await tester.tap(find.text(AppStrings.saveButton));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.navHome));
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pumpAndSettle();
      expect(find.text(_expectedTimeGreeting('Kabir')), findsOneWidget);

      await tester.tap(find.text(AppStrings.navProfile));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(AppStrings.logoutTitle));
      await tester.tap(find.text(AppStrings.logoutTitle));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.logoutConfirmBody), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(ElevatedButton),
          matching: find.text(AppStrings.logoutTitle),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.loginButton), findsOneWidget);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      expect(navigator.canPop(), isFalse);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Home "See all" switches to Events tab, tablet grid & Female girls-only rule hold',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.runAsync(() => const AuthService().logout());

      const femaleUser = AppUser(
        id: 'u-f',
        name: 'Diya',
        email: 'diya@du.ac.in',
        college: 'DU',
        year: '2nd',
        gender: 'Female',
        isVerified: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MainShell(initialUser: femaleUser),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text(AppStrings.seeAllButton));
      await tester.tap(find.text(AppStrings.seeAllButton));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.eventsSubtitle), findsOneWidget);
      expect(find.byType(GridView), findsOneWidget);

      await tester.tap(find.text('Workshop').first);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.allCategoryFilter));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Women-in-Tech Chai & Code Meetup'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(find.text('Women-in-Tech Chai & Code Meetup'), findsOneWidget);

      // Register for girls-only event in tablet GridView and cancel registration.
      await tester.tap(find.text('Women-in-Tech Chai & Code Meetup'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.registerButton));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.registeredButton), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.registeredBadge), findsOneWidget);

      await tester.tap(find.text('Women-in-Tech Chai & Code Meetup'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.cancelRegistration));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(AppStrings.cancelRegistration),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.registerButton), findsOneWidget);
      await tester.pageBack();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'TodayPlanScreen shows friendly error + Retry when service fails',
    (WidgetTester tester) async {
      final flakyService = _FlakyPlanService();
      const user = AppUser(
        id: 'u-err',
        name: 'Rahul',
        email: 'rahul@du.ac.in',
        college: 'DU',
        year: '2nd',
        isVerified: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: TodayPlanScreen(user: user, planService: flakyService),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.homeLoadError), findsOneWidget);
      expect(find.text(AppStrings.retry), findsOneWidget);

      await tester.tap(find.text(AppStrings.retry));
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pumpAndSettle();

      expect(find.text(_expectedTimeGreeting('Rahul')), findsOneWidget);
      expect(find.text(AppStrings.whatsTheVibeToday), findsOneWidget);
    },
  );

  testWidgets('MatchService prevents duplicate requests and handles cancel', (
    WidgetTester tester,
  ) async {
    const matchService = MatchService();
    await tester.runAsync(() async {
      matchService.clearRequests();
      await matchService.sendBuddyRequest('st-01');
      await matchService.sendBuddyRequest('st-01');
      expect(matchService.requestedCount, 1);
      expect(matchService.isRequested('st-01'), isTrue);
      expect(matchService.requestStatus('st-01')?.name, 'pending');

      await matchService.cancelBuddyRequest('st-01');
      expect(matchService.requestedCount, 0);
      expect(matchService.isRequested('st-01'), isFalse);
    });
  });
  testWidgets(
    'Signup confirmation redirects to VerifyEmailScreen and prefills LoginScreen',
    (WidgetTester tester) async {
      final authService = _FakeAuthService(
        onSignup: (name, email, password, college, year, gender) async {
          throw EmailConfirmationRequiredException(email);
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LoginScreen(authService: authService),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.textContaining(AppStrings.createAccountLink),
      );
      await tester.tap(find.textContaining(AppStrings.createAccountLink));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.fullNameHint),
        'Akshu',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.collegeEmailHint),
        'akshu@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.passwordHint),
        'Akshu@1122',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.collegeNameHint),
        'Sistec',
      );

      await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('3rd ${AppStrings.yearSuffix}').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Male'));
      await tester.tap(find.text('Male'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text(AppStrings.createAccountButton));
      await tester.tap(find.text(AppStrings.createAccountButton));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.verifyEmailTitle), findsOneWidget);
      expect(find.text('akshu@example.com'), findsOneWidget);
      expect(find.text(AppStrings.resendEmailCooldown(45)), findsOneWidget);

      await tester.ensureVisible(find.text(AppStrings.backToSignInButton));
      await tester.tap(find.text(AppStrings.backToSignInButton));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.loginButton), findsOneWidget);
      final emailField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, AppStrings.collegeEmailHint),
      );
      expect(emailField.controller?.text, 'akshu@example.com');
    },
  );

  testWidgets(
    'Signup prevents rapid double submit and hides Retry on rate-limit error',
    (WidgetTester tester) async {
      final completer = Completer<AppUser>();
      var calls = 0;
      final authService = _FakeAuthService(
        onSignup: (name, email, password, college, year, gender) {
          calls += 1;
          return completer.future;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: SignupScreen(authService: authService),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.fullNameHint),
        'Akshu',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.collegeEmailHint),
        'akshu2@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.passwordHint),
        'Akshu@1122',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.collegeNameHint),
        'Sistec',
      );

      await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('3rd ${AppStrings.yearSuffix}').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Male'));
      await tester.tap(find.text('Male'));
      await tester.pumpAndSettle();

      final createButtonFinder = find.text(AppStrings.createAccountButton);
      await tester.ensureVisible(createButtonFinder);
      await tester.tap(createButtonFinder);
      await tester.pump();
      await tester.tap(find.byType(GradientButton), warnIfMissed: false);
      await tester.pump();

      expect(calls, 1);

      completer.completeError(const AuthRateLimitException());
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.emailRateLimitError), findsOneWidget);
      expect(find.text(AppStrings.retry), findsNothing);
    },
  );

  testWidgets(
    'Login opens VerifyEmailScreen on unconfirmed email and handles resend cooldown',
    (WidgetTester tester) async {
      var resentTo = '';
      final authService = _FakeAuthService(
        onLogin: (email, password) async {
          throw EmailConfirmationRequiredException(email, fromLogin: true);
        },
        onResend: (email) async {
          resentTo = email;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LoginScreen(authService: authService),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.collegeEmailHint),
        'pending@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.passwordHint),
        'Pass@123',
      );
      await tester.ensureVisible(find.text(AppStrings.loginButton));
      await tester.tap(find.text(AppStrings.loginButton));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.verifyEmailTitle), findsOneWidget);
      expect(find.text(AppStrings.resendEmailButton), findsOneWidget);

      await tester.ensureVisible(find.text(AppStrings.resendEmailButton));
      await tester.tap(find.text(AppStrings.resendEmailButton));
      await tester.pumpAndSettle();

      expect(resentTo, 'pending@example.com');
      expect(find.text(AppStrings.resendEmailSuccess), findsOneWidget);
      expect(find.text(AppStrings.resendEmailCooldown(60)), findsOneWidget);

      await tester.ensureVisible(find.text(AppStrings.backToSignInButton));
      await tester.tap(find.text(AppStrings.backToSignInButton));
      await tester.pumpAndSettle();
    },
  );

  test(
    'SupabaseMappers.todayIsoDate matches UTC date for Postgres alignment',
    () {
      final nowUtc = DateTime.now().toUtc();
      final expected =
          '${nowUtc.year.toString().padLeft(4, '0')}-${nowUtc.month.toString().padLeft(2, '0')}-${nowUtc.day.toString().padLeft(2, '0')}';
      expect(SupabaseMappers.todayIsoDate(), expected);
    },
  );

  testWidgets(
    'VerifyEmailScreen verifies 6-digit OTP code and navigates to ID verification with Browse option',
    (WidgetTester tester) async {
      var verifiedCode = '';
      final authService = _FakeAuthService(
        onVerifyOtp: (email, code) async {
          verifiedCode = '$email:$code';
          return AppUser(
            id: 'u-verified',
            name: 'Akshu',
            email: email,
            college: 'Sistec',
            year: '3rd',
            gender: 'Male',
            isVerified: false,
          );
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: VerifyEmailScreen(
            email: 'akshu@example.com',
            fromLogin: true,
            authService: authService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.otpCodeHint),
        '123456',
      );
      await tester.ensureVisible(find.text(AppStrings.verifyCodeButton));
      await tester.tap(find.text(AppStrings.verifyCodeButton));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(verifiedCode, 'akshu@example.com:123456');
      expect(find.text(AppStrings.collegeDetailsTitle), findsOneWidget);

      await tester.ensureVisible(find.text(AppStrings.browseForNowButton));
      await tester.tap(find.text(AppStrings.browseForNowButton));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.navHome), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    },
  );
  test(
    'SupabasePlanService resets and initializes streak to 0 before first plan',
    () {
      SupabasePlanService.resetCache();
      expect(const SupabasePlanService().streakDays, 0);
    },
  );

  testWidgets(
    'EditProfileScreen edits every profile field including email and gender',
    (WidgetTester tester) async {
      await tester.runAsync(() => const AuthService().logout());
      const initialUser = AppUser(
        id: 'u-edit-all',
        name: 'Aarav Sharma',
        email: 'aarav@du.ac.in',
        college: 'Delhi University',
        year: '2nd',
        gender: 'Male',
        isVerified: true,
        bio: 'Old bio',
        emojiAvatar: '😎',
      );

      AppUser? savedUser;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  savedUser = await Navigator.of(context).push<AppUser>(
                    MaterialPageRoute<AppUser>(
                      builder: (_) =>
                          const EditProfileScreen(user: initialUser),
                    ),
                  );
                },
                child: const Text('Open Edit'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Edit'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.fullNameHint),
        'Aarav Kumar',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.collegeNameHint),
        'IIT Delhi',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.bioLabel),
        'New campus bio!',
      );
      final emailField = find.widgetWithText(
        TextFormField,
        AppStrings.emailLabel,
      );
      await tester.ensureVisible(emailField);
      await tester.enterText(emailField, 'aarav.kumar@iitd.ac.in');

      final genderField = find.text('Male');
      await tester.ensureVisible(genderField);
      await tester.pumpAndSettle();
      await tester.tap(genderField);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Other').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text(AppStrings.saveButton));
      await tester.tap(find.text(AppStrings.saveButton));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(savedUser, isNotNull);
      expect(savedUser!.name, 'Aarav Kumar');
      expect(savedUser!.college, 'IIT Delhi');
      expect(savedUser!.bio, 'New campus bio!');
      expect(savedUser!.email, 'aarav.kumar@iitd.ac.in');
      expect(savedUser!.gender, 'Other');

      final dataUri = await tester.runAsync(
        () => const ProfileService().uploadAvatar(
          Uint8List.fromList([1, 2, 3, 4]),
        ),
      );
      expect(dataUri, startsWith('data:image/jpeg;base64,'));
    },
  );

  testWidgets('ConnectionsScreen lists connections and allows cancelling', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() => const AuthService().logout());
    const matchService = MatchService();
    await tester.runAsync(() => matchService.sendBuddyRequest('st-01'));

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const ConnectionsScreen()),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('Riya Malhotra'), findsOneWidget);
    expect(find.text(AppStrings.requestSent), findsOneWidget);

    await tester.tap(find.text(AppStrings.cancel));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.noConnectionsTitle), findsOneWidget);
  });

  testWidgets(
    'ChatScreen autofocuses composer, sends on Enter, and retains focus',
    (WidgetTester tester) async {
      await tester.runAsync(() => const AuthService().logout());
      final conv = Conversation(
        id: 'conv-enter-test',
        student: MatchService.dummyStudents.first,
        lastMessage: 'Hey!',
        lastMessageAt: DateTime.now(),
        unreadCount: 0,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ChatScreen(conversation: conv),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.focusNode?.hasFocus, isTrue);

      await tester.enterText(find.byType(TextField), 'Sent with Enter key!');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 1400));
      await tester.pumpAndSettle();

      expect(find.text('Sent with Enter key!'), findsOneWidget);
      expect(textField.focusNode?.hasFocus, isTrue);
    },
  );

  testWidgets(
    'NotificationPanel and FloatingNotificationBar display, mark read, and dismiss',
    (WidgetTester tester) async {
      await tester.runAsync(() => const AuthService().logout());
      NotificationService.instance.pushBanner(
        AppNotification(
          id: 'banner-live-1',
          title: 'New chat from Kabir',
          body: 'Meet at canteen in 5 mins?',
          type: AppNotificationType.chat,
          createdAt: DateTime.now(),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 900));
        await NotificationService.instance.refresh();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Stack(
              children: [
                Builder(
                  builder: (context) => Center(
                    child: NotificationBellButton(
                      onTap: () => showNotificationPanel(context),
                    ),
                  ),
                ),
                FloatingNotificationBar(onNotificationTap: (_) {}),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('New chat from Kabir'), findsOneWidget);

      NotificationService.instance.dismissBanner();
      await tester.pumpAndSettle();
      expect(find.text('New chat from Kabir'), findsNothing);

      await tester.tap(find.byType(NotificationBellButton));
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.notificationsTitle), findsOneWidget);
      expect(find.text(AppStrings.markAllReadButton), findsOneWidget);

      await tester.tap(find.text(AppStrings.markAllReadButton));
      await tester.pumpAndSettle();
      expect(NotificationService.instance.unreadCount, 0);
    },
  );

  testWidgets('TodayPlanScreen hosts a new Open Jam via + Create jam sheet', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() => const AuthService().logout());

    const verifiedUser = AppUser(
      id: 'u-jam',
      name: 'Aarav',
      email: 'aarav@du.ac.in',
      college: 'DU',
      year: '2nd',
      isVerified: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const TodayPlanScreen(user: verifiedUser),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();

    final createBtn = find.text(AppStrings.createJamButton);
    await tester.scrollUntilVisible(
      createBtn,
      300.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(createBtn);
    await tester.tap(createBtn);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.createJamTitle), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      'Late night Maggi & coding',
    );
    final spotsChip = find.text('6 spots');
    await tester.ensureVisible(spotsChip);
    await tester.tap(spotsChip);
    await tester.pumpAndSettle();

    final submitBtn = find.text(AppStrings.createJamSubmit);
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('Late night Maggi & coding'), findsOneWidget);
    expect(find.text(AppStrings.spotsLeft(6)), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}

class _FlakyPlanService implements PlanService {
  bool _shouldFail = true;

  @override
  int get streakDays => 5;

  @override
  Future<TodayPlan?> getTodayPlan() async {
    if (_shouldFail) {
      _shouldFail = false;
      throw Exception('Simulated network error');
    }
    return null;
  }

  @override
  Future<void> savePlan(PlanType type, {String? note}) async {}

  @override
  Future<void> clearPlan() async {}
}

class _FakeAuthService implements AuthService {
  _FakeAuthService({
    this.onLogin,
    this.onSignup,
    this.onResend,
    this.onVerifyOtp,
  });

  final Future<AppUser> Function(String email, String password)? onLogin;
  final Future<AppUser> Function(
    String name,
    String email,
    String password,
    String college,
    String year,
    String gender,
  )?
  onSignup;
  final Future<void> Function(String email)? onResend;
  final Future<AppUser> Function(String email, String code)? onVerifyOtp;

  @override
  List<String> get availableYears => const [
    '1st',
    '2nd',
    '3rd',
    '4th',
    'Alumni',
  ];

  @override
  List<String> get availableGenders => const [
    'Female',
    'Male',
    'Other',
    'Prefer not to say',
  ];

  @override
  Future<AppUser> login(String email, String password) {
    if (onLogin != null) return onLogin!(email, password);
    throw UnimplementedError();
  }

  @override
  Future<AppUser> signup(
    String name,
    String email,
    String password,
    String college,
    String year,
    String gender,
  ) {
    if (onSignup != null) {
      return onSignup!(name, email, password, college, year, gender);
    }
    throw UnimplementedError();
  }

  @override
  Future<void> resendConfirmationEmail(String email) async {
    if (onResend != null) {
      await onResend!(email);
    }
  }

  @override
  Future<AppUser> verifyEmailOtp({
    required String email,
    required String code,
  }) {
    if (onVerifyOtp != null) return onVerifyOtp!(email, code);
    throw UnimplementedError();
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> logout() async {}
}
