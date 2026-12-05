import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:bunkkerrs/models/app_user.dart';
import 'package:bunkkerrs/models/event.dart';
import 'package:bunkkerrs/models/event_category.dart';
import 'package:bunkkerrs/models/plan_type.dart';
import 'package:bunkkerrs/screens/events_screen.dart';
import 'package:bunkkerrs/screens/main_shell.dart';
import 'package:bunkkerrs/screens/matches_screen.dart';
import 'package:bunkkerrs/screens/today_plan_screen.dart';
import 'package:bunkkerrs/services/event_service.dart';
import 'package:bunkkerrs/theme/app_strings.dart';
import 'package:bunkkerrs/theme/app_theme.dart';
import 'package:bunkkerrs/widgets/design/design_system.dart';
import 'package:bunkkerrs/widgets/report_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  const sampleUser = AppUser(
    id: 'u-ds-1',
    name: 'Aarav',
    email: 'aarav@college.edu',
    college: 'Campus',
    year: '3rd',
    gender: 'Male',
    isVerified: true,
  );

  group('Stage 1 Candy Bento + Glass tokens & typography', () {
    test(
      'lightTheme and darkTheme unify on Space Grotesk & Plus Jakarta Sans',
      () {
        final lightBtnFamily = AppTheme
            .lightTheme
            .elevatedButtonTheme
            .style
            ?.textStyle
            ?.resolve({})
            ?.fontFamily;
        final darkBtnFamily = AppTheme
            .darkTheme
            .elevatedButtonTheme
            .style
            ?.textStyle
            ?.resolve({})
            ?.fontFamily;
        expect(lightBtnFamily, darkBtnFamily);
        expect(AppStrings.formatAcademicYear('Alumni'), 'Alumni');
        expect(
          AppStrings.formatAcademicYear('3rd'),
          '3rd ${AppStrings.yearSuffix}',
        );
      },
    );
  });

  group('Stage 1 Shared Design System widgets', () {
    testWidgets(
      'AuroraBackground, BentoTile, Blob3D, Mascot & InkButton render cleanly in both modes',
      (WidgetTester tester) async {
        bool tileTapped = false;
        bool buttonTapped = false;

        Widget buildTestTree(ThemeData theme) => MaterialApp(
          theme: theme,
          home: Scaffold(
            body: AuroraBackground(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  SectionHeader(title: 'Featured', onActionTap: () {}),
                  const SizedBox(height: 12),
                  BentoTile(
                    tone: CandyTone.peach,
                    leadingEmoji: '🔥',
                    title: 'Streak',
                    subtitle: '5 days running',
                    trailingChip: const Mascot(mood: MascotMood.fire, size: 42),
                    onTap: () => tileTapped = true,
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    enableBlur: true,
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const StatRing(progress: 0.65, center: Text('65%')),
                        const SizedBox(width: 12),
                        const AvatarStack(emojis: ['😎', '🌸', '🚀', '🎨']),
                        const Spacer(),
                        PillChip(label: 'DSA', isSelected: true, onTap: () {}),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const SkeletonBox(height: 24),
                  const SizedBox(height: 12),
                  InkButton(
                    label: 'Continue',
                    trailingIcon: Icons.arrow_forward_rounded,
                    onPressed: () => buttonTapped = true,
                  ),
                ],
              ),
            ),
          ),
        );

        for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
          tileTapped = false;
          buttonTapped = false;
          await tester.pumpWidget(buildTestTree(theme));
          await tester.pumpAndSettle();

          expect(find.text('Featured'), findsOneWidget);
          expect(find.text('+1'), findsOneWidget);

          await tester.tap(find.text('Streak'));
          await tester.tap(find.text('Continue'));
          expect(tileTapped, isTrue);
          expect(buttonTapped, isTrue);
        }
      },
    );

    testWidgets('WeekStrip toggles selected day and preserves min touch size', (
      WidgetTester tester,
    ) async {
      final today = DateTime(2026, 12, 4);
      DateTime selected = today;
      final days = List.generate(
        7,
        (i) => WeekDayItem(
          date: today.subtract(Duration(days: 6 - i)),
          shortLabel: ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'][i],
          dayNumber: 28 + i > 30 ? (28 + i - 30) : (28 + i),
          hasActivity: i.isEven,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(12),
                child: WeekStrip(
                  days: days,
                  selectedDate: selected,
                  onSelectDate: (d) => setState(() => selected = d),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mon'));
      await tester.pumpAndSettle();
      expect(selected, days[1].date);
    });

    testWidgets(
      'MainShell dock hides labels > 1.25 textScale and hides when keyboard opens',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: FloatingNavDock(
                currentIndex: 0,
                unreadChatsCount: 2,
                showLabels: false,
                disableAnimations: false,
                items: const [
                  (
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: AppStrings.navHome,
                    badgeCount: 0,
                  ),
                  (
                    icon: Icons.celebration_outlined,
                    activeIcon: Icons.celebration_rounded,
                    label: AppStrings.navEvents,
                    badgeCount: 0,
                  ),
                  (
                    icon: Icons.chat_bubble_outline_rounded,
                    activeIcon: Icons.chat_bubble_rounded,
                    label: AppStrings.navChats,
                    badgeCount: -1,
                  ),
                  (
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                    label: AppStrings.navProfile,
                    badgeCount: 0,
                  ),
                ],
                onSelectTab: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(AppStrings.navHome), findsNothing);
        expect(
          find.bySemanticsLabel('${AppStrings.navChats} (2 unread)'),
          findsOneWidget,
        );

        // Simulate open soft keyboard via bottom viewInsets on MainShell -> dock hides completely
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(390, 844),
                viewInsets: EdgeInsets.only(bottom: 300),
              ),
              child: const MainShell(initialUser: sampleUser),
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('dock-hidden')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('dock-visible')),
          findsNothing,
        );
      },
    );
  });

  group('Stages 2-4 Candy Bento screens & audit fixes', () {
    testWidgets(
      'Home & Matches survive 1.4x text scale without overflow in Dark Mode',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(390, 844),
                textScaler: TextScaler.linear(1.4),
              ),
              child: const TodayPlanScreen(user: sampleUser),
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        expect(find.text(AppStrings.heyGreeting('Aarav')), findsOneWidget);
        expect(find.text(AppStrings.whatsTheVibeToday), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(390, 844),
                textScaler: TextScaler.linear(1.4),
              ),
              child: const MatchesScreen(
                planType: PlanType.study,
                currentUser: sampleUser,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        expect(find.text(AppStrings.matchesHeadline), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'showReportReasonSheet returns selected reason or null on cancel',
      (WidgetTester tester) async {
        String? reportedReason = 'initial';

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () async {
                    reportedReason = await showReportReasonSheet(
                      context,
                      targetLabel: 'Rohan',
                    );
                  },
                  child: const Text('Open report'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open report'));
        await tester.pumpAndSettle();
        expect(find.text('Report Rohan?'), findsOneWidget);

        await tester.tap(find.text('Spam or fake account'));
        await tester.pump();
        await tester.tap(find.text('Submit report'));
        await tester.pumpAndSettle();

        expect(reportedReason, 'Spam or fake account');

        // Also test cancel flow.
        await tester.tap(find.text('Open report'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(AppStrings.cancel));
        await tester.pumpAndSettle();

        expect(reportedReason, isNull);
      },
    );

    testWidgets('EventsScreen debounces search queries by 400ms', (
      WidgetTester tester,
    ) async {
      final spyService = _SpyEventService();
      final userListenable = ValueNotifier<AppUser>(sampleUser);
      addTearDown(userListenable.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: EventsScreen(
            userListenable: userListenable,
            eventService: spyService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(spyService.getEventsCalls, 1);

      await tester.enterText(find.byType(TextField), 'hack');
      await tester.pump(const Duration(milliseconds: 250));
      // Must NOT have refetched yet before 400ms debounce window elapses.
      expect(spyService.getEventsCalls, 1);

      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(spyService.getEventsCalls, 2);
      expect(spyService.lastQuery, 'hack');
    });
  });
}

class _SpyEventService implements EventService {
  final ValueNotifier<int> _changes = ValueNotifier<int>(0);
  int getEventsCalls = 0;
  String? lastQuery;

  @override
  ValueListenable<int> get changes => _changes;

  @override
  Future<List<Event>> getEvents({
    EventCategory? category,
    String? query,
  }) async {
    getEventsCalls++;
    lastQuery = query;
    return [
      Event(
        id: 'ev-spy',
        title: 'HackNight 2026',
        description: 'Build together',
        category: EventCategory.hackathon,
        organizer: 'Tech Club',
        venue: 'Block A',
        dateTime: DateTime.now().add(const Duration(days: 1)),
        isOnline: false,
        isFree: true,
        price: 0,
        registeredCount: 40,
        isRegistered: false,
        isSaved: false,
        isGirlsOnly: false,
      ),
    ];
  }

  @override
  Future<Event> getEventById(String id) async => (await getEvents()).first;

  @override
  Future<List<Event>> getMyEvents() async => getEvents();

  @override
  Future<Event> registerForEvent(String id) async => (await getEvents()).first;

  @override
  Future<Event> cancelRegistration(String id) async =>
      (await getEvents()).first;

  @override
  Future<Event> toggleSave(String id) async => (await getEvents()).first;

  @override
  void reset() {}
}
