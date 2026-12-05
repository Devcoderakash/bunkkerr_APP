import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_user.dart';
import '../theme/app_strings.dart';
import '../widgets/app_snackbar.dart';

/// Shared guard for write/social actions when the signed-in student is not yet approved.
bool ensureVerifiedAction(BuildContext context, AppUser user) {
  if (user.isApproved) return true;
  HapticFeedback.lightImpact();
  showAppSnackBar(context, AppStrings.notVerifiedError, isError: true);
  return false;
}
