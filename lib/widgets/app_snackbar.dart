import 'package:flutter/material.dart';

import '../theme/app_strings.dart';
import '../theme/app_theme.dart';

/// Shows an adaptive high-contrast floating pill toast banner.
void showAppSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
  VoidCallback? onRetry,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  final dark = context.isDark;
  final bg = dark ? AppColors.darkSurfaceElevated : AppColors.ink;
  final accentFg = dark ? AppColors.accentLime : AppColors.accentVioletLight;

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: bg,
        elevation: 8,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          side: isError
              ? const BorderSide(color: AppColors.error, width: 1.2)
              : BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.auto_awesome_rounded,
              color: isError ? AppColors.error : accentFg,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        action: onRetry != null
            ? SnackBarAction(
                label: AppStrings.retry,
                textColor: accentFg,
                onPressed: onRetry,
              )
            : null,
      ),
    );
}
