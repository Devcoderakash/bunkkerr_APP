import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:bunkkerrs/models/app_user.dart';
import 'package:bunkkerrs/models/engagement_models.dart';
import 'package:bunkkerrs/models/safety_models.dart';
import 'package:bunkkerrs/screens/engagement_hub_screen.dart';
import 'package:bunkkerrs/screens/invite_friends_screen.dart';
import 'package:bunkkerrs/screens/notification_settings_screen.dart';
import 'package:bunkkerrs/screens/safety_hub_screen.dart';
import 'package:bunkkerrs/screens/weekly_recap_screen.dart';
import 'package:bunkkerrs/services/auth_service.dart';
import 'package:bunkkerrs/services/engagement_service.dart';
import 'package:bunkkerrs/services/safety_service.dart';
import 'package:bunkkerrs/theme/app_theme.dart';

const _verifiedStudent = AppUser(
  id: 'dummy-user-001',
  name: 'Riya Verma',
  email: 'riya@du.ac.in',
  college: 'Delhi University',
  year: '2nd',
  branch: 'CS',
  gender: 'Female',
  isVerified: true,
  verificationStatus: 'approved',
  handle: 'riya.exe',
  interests: ['Coffee', 'Flutter', 'Music'],
);

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    await const AuthService().logout();
    const EngagementService().reset();
    const SafetyService().reset();
  });

  test(
    'EngagementService enforces Aura daily limits, duplicate guard, self/rate kudos limits, monthly streak recovery, and Daily Drop',
    () async {
      await const AuthService().login('riya@du.ac.in', 'password123');
      const eng = EngagementService();

      // Daily vibe grants +5 once per day
      expect(await eng.recordVerifiedAuraEvent('daily_vibe'), 5);
      expect(await eng.recordVerifiedAuraEvent('daily_vibe'), 0);

      // Confirmed meetup grants +20 once per plan reference
      expect(
        await eng.recordVerifiedAuraEvent('confirmed_meetup', referenceId: 'p1'),
        20,
      );
      expect(
        await eng.recordVerifiedAuraEvent('confirmed_meetup', referenceId: 'p1'),
        0,
      );

      final summary = await eng.getMyAuraSummary();
      expect(summary.totalAura, 25);

      // Self-kudos blocked
      await expectLater(
        () => eng.sendKudos(
          receiverId: 'dummy-user-001',
          type: KudosType.legend,
        ),
        throwsStateError,
      );

      // Duplicate same-type cooldown + 5/day limit
      await eng.sendKudos(
        receiverId: 'peer-1',
        type: KudosType.legend,
        note: 'Clutch help',
      );
      await expectLater(
        () => eng.sendKudos(
          receiverId: 'peer-1',
          type: KudosType.legend,
        ),
        throwsStateError,
      );

      // Visibility toggle updates state cleanly
      await eng.setAuraVisibility(false);
      expect((await eng.getMyAuraSummary()).showAuraNumber, isFalse);

      // Monthly streak recovery allowed once
      eng.reset();
      await eng.recoverVibeStreak();
      await expectLater(() => eng.recoverVibeStreak(), throwsStateError);

      // Daily Drop allows 1 response per day with real count
      final dropBefore = await eng.getTodayDailyDrop();
      expect(dropBefore.hasResponded, isFalse);
      final dropAfter = await eng.submitDailyDropResponse(
        'Library 2nd floor chai break at 4!',
        isAnonymous: true,
      );
      expect(dropAfter.hasResponded, isTrue);
      expect(dropAfter.responseCount, 1);
      await expectLater(
        () => eng.submitDailyDropResponse('Duplicate second reply'),
        throwsStateError,
      );

      // Weekly recap computes real non-invented totals
      await eng.recordVerifiedAuraEvent('verified_event', referenceId: 'e1');
      final recap = await eng.getWeeklyRecap();
      expect(recap.eventsAttended, 1);
      expect(recap.auraEarned, 15);
    },
  );

  test(
    'SafetyService enforces Safe Walk active limits, SOS contact guard, explicit location opt-in, and notification prefs',
    () async {
      await const AuthService().login('riya@du.ac.in', 'password123');
      const safety = SafetyService();

      // Safe Walk validates bounds & prevents concurrent walks
      await expectLater(
        () => safety.startSafeWalk(
          trustedBuddyId: 'buddy-1',
          trustedBuddyName: 'Ananya',
          destination: 'Hostel Block C',
          etaMinutes: 2,
        ),
        throwsStateError,
      );
      await safety.startSafeWalk(
        trustedBuddyId: 'buddy-1',
        trustedBuddyName: 'Ananya',
        destination: 'Hostel Block C',
        etaMinutes: 20,
      );
      await expectLater(
        () => safety.startSafeWalk(
          trustedBuddyId: 'buddy-2',
          trustedBuddyName: 'Karan',
          destination: 'Gate 1',
          etaMinutes: 15,
        ),
        throwsStateError,
      );
      final state1 = await safety.getSafeWalkState();
      expect(state1.activeOwnWalk, isNotNull);
      await safety.completeSafeWalk(state1.activeOwnWalk!.id, 'arrived');
      expect((await safety.getSafeWalkState()).activeOwnWalk, isNull);

      // SOS requires at least 1 trusted contact
      await expectLater(
        () => safety.triggerSosAlert(shareLocation: false),
        throwsStateError,
      );

      await safety.upsertTrustedContact(name: 'Mom', phone: '+919800000001');
      final alertId = await safety.triggerSosAlert(
        shareLocation: false,
        latitude: 28.69,
        longitude: 77.21,
        note: 'Testing privacy lock',
      );
      final sosState = await safety.getSosState();
      expect(sosState.myAlerts.length, 1);
      // Explicit location opt-in OFF must NOT store coordinates
      expect(sosState.myAlerts.first.latitude, isNull);
      expect(sosState.myAlerts.first.longitude, isNull);

      await safety.resolveSosAlert(alertId, status: 'cancelled');
      expect((await safety.getSosState()).myAlerts.first.status, 'cancelled');

      // Notification preferences update
      final updatedPrefs = await safety.updateNotificationPreferences(
        const NotificationPreferences(dailyDrop: true, messages: false),
      );
      expect(updatedPrefs.dailyDrop, isTrue);
      expect(updatedPrefs.messages, isFalse);
    },
  );

  testWidgets(
    'Phase 4 EngagementHub, WeeklyRecap, SafetyHub & NotificationSettings render cleanly on 360x640 and 840x1100',
    (tester) async {
      for (final size in const [Size(360, 640), Size(840, 1100)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const EngagementHubScreen(currentUser: _verifiedStudent),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Campus Aura & Streaks'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const WeeklyRecapScreen(currentUser: _verifiedStudent),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Weekly Recap'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SafetyHubScreen(currentUser: _verifiedStudent),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Safety Hub'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const NotificationSettingsScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Notifications & Preferences'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const InviteFriendsScreen(currentUser: _verifiedStudent),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Invite Friends'), findsOneWidget);
        expect(find.text('Open Bunkkerrs Website'), findsOneWidget);
      }
      tester.view.reset();
    },
  );
}
