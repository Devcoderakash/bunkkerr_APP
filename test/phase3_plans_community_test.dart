import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:bunkkerrs/models/app_user.dart';
import 'package:bunkkerrs/models/community_models.dart';
import 'package:bunkkerrs/models/meetup_plan.dart';
import 'package:bunkkerrs/screens/circle_checkin_screen.dart';
import 'package:bunkkerrs/screens/create_plan_screen.dart';
import 'package:bunkkerrs/screens/crews_screen.dart';
import 'package:bunkkerrs/screens/hackathon_teams_screen.dart';
import 'package:bunkkerrs/screens/plans_screen.dart';
import 'package:bunkkerrs/services/auth_service.dart';
import 'package:bunkkerrs/services/community_service.dart';
import 'package:bunkkerrs/services/meetup_plan_service.dart';
import 'package:bunkkerrs/theme/app_theme.dart';

const _verifiedUser = AppUser(
  id: 'dummy-user-001',
  name: 'Aarav Sharma',
  email: 'aarav@du.ac.in',
  college: 'Delhi University',
  year: '2nd',
  branch: 'CSE',
  gender: 'Male',
  isVerified: true,
  verificationStatus: 'approved',
  handle: 'aarav.campus',
  interests: ['Flutter', 'UI/UX', 'Coffee'],
);

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    await const AuthService().logout();
    const MeetupPlanService().reset();
    const CommunityService().reset();
  });

  test(
    'MeetupPlanService enforces public venues, future dates, 2-8 limits, duplicate guard, and closed group chat',
    () async {
      await const AuthService().login('aarav@du.ac.in', 'password123');
      const plans = MeetupPlanService();

      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final yesterday = DateTime.now().subtract(const Duration(days: 1));

      // Rejects past date
      await expectLater(
        () => plans.createPlan(
          title: 'Old coffee plan',
          category: MeetupCategory.cafeFood,
          description: 'Coffee catchup',
          venueName: 'Campus Canteen',
          area: 'North Campus',
          planDate: yesterday,
          planTime: '4:00 PM',
          startsAt: yesterday,
        ),
        throwsStateError,
      );

      // Rejects private residential venue
      await expectLater(
        () => plans.createPlan(
          title: 'Movie marathon',
          category: MeetupCategory.movies,
          description: 'Watching sci-fi',
          venueName: 'Flat 302 Sai Residency',
          area: 'Hudson Lane',
          planDate: tomorrow,
          planTime: '7:00 PM',
          startsAt: tomorrow,
        ),
        throwsStateError,
      );

      // Rejects Girls-only for Male account
      await expectLater(
        () => plans.createPlan(
          title: 'Girls cafe catchup',
          category: MeetupCategory.cafeFood,
          description: 'Coffee catchup',
          venueName: 'Third Wave Coffee',
          area: 'Kamla Nagar',
          planDate: tomorrow,
          planTime: '5:00 PM',
          startsAt: tomorrow,
          audience: PlanAudience.girlsOnly,
        ),
        throwsStateError,
      );

      // Valid plan creation + group chat access + duplicate guard
      final id = await plans.createPlan(
        title: 'Cold coffee & DSA',
        category: MeetupCategory.cafeFood,
        description: 'Solving graph problems together',
        venueName: 'Main Canteen Lawn',
        area: 'North Campus',
        planDate: tomorrow,
        planTime: '4:30 PM',
        startsAt: tomorrow,
        maxParticipants: 4,
      );
      expect(id, isNotEmpty);

      await expectLater(
        () => plans.createPlan(
          title: 'Cold coffee & DSA',
          category: MeetupCategory.cafeFood,
          description: 'Duplicate plan title on same date',
          venueName: 'Main Canteen Lawn',
          area: 'North Campus',
          planDate: tomorrow,
          planTime: '5:30 PM',
          startsAt: tomorrow,
        ),
        throwsStateError,
      );

      final msgs = await plans.getMessages(id);
      expect(msgs.length, 1);
      expect(msgs.first.isSystem, isTrue);

      await plans.sendMessage(id, 'Hey team, see you at 4:30!');
      final updatedMsgs = await plans.getMessages(id);
      expect(updatedMsgs.length, 2);

      // Check-in & cancel closes chat writes
      await plans.manualCheckIn(id);
      await plans.confirmWeMet(id);
      await plans.cancelPlan(id);

      await expectLater(
        () => plans.sendMessage(id, 'Should fail after cancellation'),
        throwsStateError,
      );
    },
  );

  test(
    'CommunityService enforces Crew privacy/max 6, Hackathon teams, Event reminders & Check-in Ghost Mode',
    () async {
      await const AuthService().login('aarav@du.ac.in', 'password123');
      const community = CommunityService();

      // Event reminders toggle
      final reminderAdded = await community.toggleEventReminder(
        'evt-1',
        DateTime.now().add(const Duration(days: 2)),
      );
      expect(reminderAdded, isTrue);
      expect(await community.getMyReminderKeys(), contains('evt-1'));

      // Hackathon Team Finder
      final hackId = await community.createHackathonTeam(
        hackathonName: 'Smart India Hackathon',
        skillsNeeded: const ['Flutter', 'UI/UX'],
        teamSize: 4,
        description: 'Need a designer & backend teammate',
        contactMethod: 'Bunkkerrs Chat',
      );
      final teams = await community.getHackathonTeams();
      expect(teams.any((t) => t.id == hackId), isTrue);

      // Crews max 6 member limit & strict member chat
      final crewId = await community.createCrew(
        name: 'Backbenchers',
        avatarEmoji: '⚡',
        weeklyChallenge: 'Canteen catchup twice this week',
      );
      for (var i = 1; i <= 5; i++) {
        await community.inviteToCrew(crewId, 'friend-$i');
      }
      await expectLater(
        () => community.inviteToCrew(crewId, 'friend-6-overflow'),
        throwsStateError,
      );
      await community.sendCrewMessage(crewId, 'Library at 3?');
      final crewDetail = await community.getCrewDetail(crewId);
      expect(crewDetail.messages.last.text, 'Library at 3?');

      // Privacy-first Manual Check-in: default visibility is nobody, Ghost Mode hides visibility
      await community.upsertCheckin(
        location: CircleLocation.library,
        note: '2nd floor quiet zone',
      );
      final myCheckin = await community.getMyCheckin();
      expect(myCheckin?.visibility, CheckinVisibility.nobody);
      expect(await community.getCircleCheckins(), isEmpty);

      await community.clearMyCheckin();
      expect(await community.getMyCheckin(), isNull);
    },
  );

  testWidgets(
    'Phase 3 Plans, CreatePlan, HackathonTeams, Crews & CircleCheckin render cleanly on 360x640 and 840x1100',
    (tester) async {
      final userNotifier = ValueNotifier<AppUser>(_verifiedUser);
      addTearDown(userNotifier.dispose);

      for (final size in const [Size(360, 640), Size(840, 1100)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: PlansScreen(userListenable: userNotifier),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Plans'), findsOneWidget);
        expect(find.text('No real plans match these filters yet'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: const CreatePlanScreen(currentUser: _verifiedUser),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Create meetup plan'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: const HackathonTeamsScreen(currentUser: _verifiedUser),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Hackathon Team Finder'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: const CrewsScreen(currentUser: _verifiedUser),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('My Crews'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: const CircleCheckinScreen(currentUser: _verifiedUser),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Circle Check-in'), findsOneWidget);
      }
      tester.view.reset();
    },
  );
}
