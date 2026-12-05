import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:bunkkerrs/models/app_user.dart';
import 'package:bunkkerrs/screens/college_details_screen.dart';
import 'package:bunkkerrs/screens/signup_screen.dart';
import 'package:bunkkerrs/screens/today_plan_screen.dart';
import 'package:bunkkerrs/screens/verification_status_screen.dart';
import 'package:bunkkerrs/services/supabase_error_mapper.dart';
import 'package:bunkkerrs/services/verification_service.dart';
import 'package:bunkkerrs/theme/app_strings.dart';
import 'package:bunkkerrs/theme/app_theme.dart';

final _samplePngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _FakeVerificationService implements VerificationService {
  _FakeVerificationService({
    VerificationInfo initialInfo = const VerificationInfo(status: 'pending'),
  }) : _info = initialInfo;

  final _profileController = StreamController<AppUser>.broadcast();
  VerificationInfo _info;
  String? lastSubmittedEnrollment;

  void emitProfile(AppUser user) => _profileController.add(user);

  void dispose() {
    _profileController.close();
  }

  @override
  Future<VerificationInfo> getMyVerification() async => _info;

  @override
  Future<Uint8List> prepareIdCardImage(Uint8List rawBytes) async => rawBytes;

  @override
  Future<void> submitVerification({
    required String enrollmentNumber,
    required Uint8List compressedImageBytes,
  }) async {
    lastSubmittedEnrollment = enrollmentNumber;
    _info = VerificationInfo(status: 'pending', submittedAt: DateTime.now());
  }

  @override
  Stream<AppUser> watchMyProfile(AppUser seed) => _profileController.stream;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  const pendingUser = AppUser(
    id: 'u-pending-1',
    name: 'Riya Verma',
    email: 'riya@iiitm.ac.in',
    college: 'ABV-IIITM Gwalior',
    year: '2nd',
    gender: 'Female',
    isVerified: false,
    verificationStatus: 'unverified',
  );

  test(
    'SupabaseErrorMapper maps Phase 1 errors cleanly without leaking raw text',
    () {
      expect(
        SupabaseErrorMapper.friendlyMessage(
          const PostgrestException(message: 'not_verified'),
        ),
        AppStrings.notVerifiedError,
      );
      expect(
        SupabaseErrorMapper.friendlyMessage(
          const PostgrestException(message: 'college_not_supported'),
        ),
        AppStrings.collegeNotSupportedError,
      );
      expect(
        SupabaseErrorMapper.friendlyMessage(
          const PostgrestException(message: 'enrollment_taken'),
        ),
        AppStrings.enrollmentTakenError,
      );
      expect(
        SupabaseErrorMapper.friendlyMessage(
          const PostgrestException(message: 'already_verified'),
        ),
        AppStrings.alreadyVerifiedError,
      );
      expect(
        SupabaseErrorMapper.friendlyMessage(
          const PostgrestException(message: 'rate_limited'),
        ),
        AppStrings.rateLimitedError,
      );
      expect(
        SupabaseErrorMapper.friendlyMessage(
          const PostgrestException(message: 'handle_taken'),
        ),
        AppStrings.handleTakenError,
      );
      expect(
        SupabaseErrorMapper.friendlyMessage(
          const PostgrestException(message: 'handle_invalid'),
        ),
        AppStrings.handleInvalidError,
      );
      expect(
        SupabaseErrorMapper.friendlyMessage(
          const PostgrestException(message: 'handle_cooldown'),
        ),
        AppStrings.handleCooldownError,
      );
      expect(
        SupabaseErrorMapper.friendlyMessage(
          const PostgrestException(message: 'request_cooldown'),
        ),
        AppStrings.requestCooldownError,
      );
      expect(
        SupabaseErrorMapper.friendlyMessage(
          const PostgrestException(message: 'blocked'),
        ),
        AppStrings.blockedActionError,
      );
      expect(
        SupabaseErrorMapper.friendlyMessage(const SocketException('No route')),
        AppStrings.networkError,
      );
      expect(
        SupabaseErrorMapper.friendlyMessage(Exception('secret stack trace')),
        AppStrings.genericRetryError,
      );
    },
  );

  test('VerificationService.isValidEnrollment validates format strictly', () {
    expect(VerificationService.isValidEnrollment('2023CS-104/A'), isTrue);
    expect(VerificationService.isValidEnrollment('1234'), isFalse);
    expect(VerificationService.isValidEnrollment('2023@CS101'), isFalse);
    expect(VerificationService.isValidEnrollment('A' * 21), isFalse);
  });

  testWidgets('SignupScreen displays college-email requirement note', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const SignupScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.collegeEmailRequiredNote), findsOneWidget);
  });

  testWidgets(
    'CollegeDetailsScreen shows read-only college, safety note, photo preview, and submits verification',
    (tester) async {
      final service = _FakeVerificationService();
      addTearDown(service.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: CollegeDetailsScreen(
            user: pendingUser,
            verificationService: service,
            photoPicker: (_) async => _samplePngBytes,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ABV-IIITM Gwalior'), findsOneWidget);
      expect(find.text(AppStrings.idCardSafetyNote), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, AppStrings.enrollmentNumberHint),
        '2023CS104',
      );
      await tester.pump();
      expect(find.textContaining('Looks valid'), findsOneWidget);

      await tester.ensureVisible(find.text(AppStrings.chooseGalleryButton));
      await tester.tap(find.text(AppStrings.chooseGalleryButton));
      await tester.pumpAndSettle();
      expect(find.textContaining(AppStrings.exifStrippedNote), findsOneWidget);

      await tester.ensureVisible(
        find.text(AppStrings.submitVerificationButton),
      );
      await tester.tap(find.text(AppStrings.submitVerificationButton));
      await tester.pumpAndSettle();

      expect(service.lastSubmittedEnrollment, '2023CS104');
      expect(find.text(AppStrings.statusPendingSubtitle), findsOneWidget);
    },
  );

  testWidgets(
    'VerificationStatusScreen shows rejected reason and updates live via realtime stream when approved',
    (tester) async {
      final service = _FakeVerificationService(
        initialInfo: const VerificationInfo(
          status: 'rejected',
          rejectionReason: 'Photo is blurry',
        ),
      );
      addTearDown(service.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: VerificationStatusScreen(
            user: pendingUser.copyWith(
              verificationStatus: 'rejected',
              rejectionReason: 'Photo is blurry',
            ),
            verificationService: service,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Photo is blurry'), findsOneWidget);
      expect(find.text(AppStrings.resubmitButton), findsOneWidget);

      service.emitProfile(
        pendingUser.copyWith(verificationStatus: 'approved', isVerified: true),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.statusApprovedTitle), findsOneWidget);
      expect(find.text(AppStrings.continueHomeButton), findsOneWidget);
    },
  );

  testWidgets(
    'Home shows review banner for unverified user and gates Join writes cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: TodayPlanScreen(user: pendingUser),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.homePendingReviewBanner), findsOneWidget);

      final joinButton = find.text(AppStrings.joinButton).first;
      await tester.ensureVisible(joinButton);
      await tester.tap(joinButton);
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.notVerifiedError), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    },
  );
}
