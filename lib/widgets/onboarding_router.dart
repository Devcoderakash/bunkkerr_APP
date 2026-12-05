import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../screens/choose_handle_screen.dart';
import '../screens/college_details_screen.dart';
import '../screens/main_shell.dart';
import '../screens/verification_status_screen.dart';
import '../services/verification_service.dart';

/// Resolves the post-authentication destination based on verification progress.
Widget resolvePostAuthScreen(
  AppUser user, {
  bool afterEmailConfirmation = false,
  VerificationService? verificationService,
}) {
  if (user.isApproved) {
    if ((user.handle ?? '').trim().isEmpty) {
      return ChooseHandleScreen(
        user: user,
        afterEmailConfirmation: afterEmailConfirmation,
        verificationService: verificationService,
      );
    }
    return MainShell(initialUser: user);
  }
  if (afterEmailConfirmation) {
    return user.isPendingReview
        ? VerificationStatusScreen(
            user: user,
            verificationService: verificationService,
          )
        : CollegeDetailsScreen(
            user: user,
            verificationService: verificationService,
          );
  }
  if (user.isPendingReview || user.isRejected) {
    return VerificationStatusScreen(
      user: user,
      verificationService: verificationService,
    );
  }
  return CollegeDetailsScreen(
    user: user,
    verificationService: verificationService,
  );
}

/// Replaces navigation stack with the resolved post-auth onboarding or Home screen.
void navigateAfterAuth(
  BuildContext context,
  AppUser user, {
  bool afterEmailConfirmation = false,
  VerificationService? verificationService,
}) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(
      builder: (_) => resolvePostAuthScreen(
        user,
        afterEmailConfirmation: afterEmailConfirmation,
        verificationService: verificationService,
      ),
    ),
    (route) => false,
  );
}
