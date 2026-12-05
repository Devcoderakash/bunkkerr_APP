import 'package:bunkkerrs/screens/splash_screen.dart';
import 'package:bunkkerrs/screens/welcome_onboarding_screen.dart';
import 'package:bunkkerrs/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'SplashScreen & WelcomeOnboardingScreen render cleanly on 360x640 and step through 3 slides',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SplashScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 650));

      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.text('CAMPUS SOCIAL OS'), findsOneWidget);
      expect(find.text('bunkkerrs'), findsOneWidget);
      expect(find.text('Skip class. Not the people.'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pumpAndSettle();

      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      expect(find.text('Step 01'), findsOneWidget);
      expect(find.text('Meet Your Real\nCampus Crew'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_forward_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('Step 02'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_forward_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('Step 03'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);

      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeOnboardingScreen), findsNothing);
    },
  );
}
