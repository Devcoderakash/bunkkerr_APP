import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/plan_type.dart';
import '../models/student.dart';
import '../services/match_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import 'avatar_badge.dart';
import 'design/design_system.dart';

/// Candy Bento card displaying a campus student matched on the same vibe.
class StudentCard extends StatelessWidget {
  const StudentCard({
    super.key,
    required this.student,
    required this.isSending,
    required this.isRequested,
    this.requestStatus,
    required this.onRequestTap,
    this.onMessageTap,
    this.onReportTap,
    this.onBlockTap,
    this.onTap,
    this.isLockedByVerification = false,
  });

  final Student student;
  final bool isSending;
  final bool isRequested;
  final BuddyRequestStatus? requestStatus;
  final VoidCallback onRequestTap;
  final VoidCallback? onMessageTap;
  final VoidCallback? onReportTap;
  final VoidCallback? onBlockTap;
  final VoidCallback? onTap;
  final bool isLockedByVerification;

  String get _requestedLabel => switch (requestStatus) {
    BuddyRequestStatus.accepted => AppStrings.requestAcceptedStatus,
    BuddyRequestStatus.rejected => AppStrings.requestDeclinedStatus,
    _ => AppStrings.requestSent,
  };

  static CandyTone _toneFor(PlanType plan) => switch (plan) {
    PlanType.bunk => CandyTone.pink,
    PlanType.study => CandyTone.lavender,
    PlanType.canteen => CandyTone.peach,
    PlanType.chill => CandyTone.mint,
    PlanType.library => CandyTone.sky,
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tone = _toneFor(student.planType);
    final hasMenu = onReportTap != null || onBlockTap != null;
    final isDeclined = requestStatus == BuddyRequestStatus.rejected;
    final isAccepted = requestStatus == BuddyRequestStatus.accepted;
    final noteText = student.planNote?.trim().isNotEmpty == true
        ? student.planNote!.trim()
        : student.bio.trim();

    return BentoTile(
      tone: tone,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AvatarBadge(
                emoji: student.emojiAvatar,
                avatarUrl: student.avatarUrl,
                size: 54,
                emojiSize: 24,
                showGradientRing: student.isVerified,
                ringPadding: 2.5,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            student.name,
                            style: textTheme.titleMedium?.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (student.isVerified) ...[
                          const SizedBox(width: 5),
                          Icon(
                            Icons.verified_rounded,
                            size: 16,
                            color: context.accentColor,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${AppStrings.formatAcademicYear(student.year)} • ${student.college}',
                      style: textTheme.bodySmall?.copyWith(fontSize: 12.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: context.surfaceColor.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  student.planType.emoji,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              if (hasMenu)
                PopupMenuButton<String>(
                  tooltip: 'More options',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                  color: context.surfaceColor,
                  icon: Icon(
                    Icons.more_horiz_rounded,
                    size: 20,
                    color: context.secondaryText,
                  ),
                  onSelected: (value) {
                    if (value == 'report') onReportTap?.call();
                    if (value == 'block') onBlockTap?.call();
                  },
                  itemBuilder: (_) => [
                    if (onReportTap != null)
                      const PopupMenuItem<String>(
                        value: 'report',
                        child: Text(AppStrings.reportMenuItem),
                      ),
                    if (onBlockTap != null)
                      const PopupMenuItem<String>(
                        value: 'block',
                        child: Text(AppStrings.blockMenuItem),
                      ),
                  ],
                ),
            ],
          ),
          if (noteText.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: context.surfaceColor.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                noteText,
                style: textTheme.bodyMedium?.copyWith(
                  color: context.primaryText,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          if (student.mutualInterests.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: student.mutualInterests.take(3).map((tag) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: context.surfaceColor.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    tag,
                    style: textTheme.labelSmall?.copyWith(
                      color: context.candyAccent(tone),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 14),
          if (isRequested && onMessageTap != null)
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: isAccepted
                          ? context.successTintBg
                          : isDeclined
                          ? context.errorTintBg
                          : context.surfaceColor.withValues(alpha: 0.84),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (isAccepted) ...[
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            _requestedLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: isAccepted
                                  ? AppColors.success
                                  : isDeclined
                                  ? AppColors.error
                                  : context.primaryText,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: isLockedByVerification
                            ? context.mutedSurface
                            : context.inkBg,
                        foregroundColor: isLockedByVerification
                            ? context.secondaryText
                            : context.onInkFg,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        onMessageTap?.call();
                      },
                      icon: Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 16,
                        color: isLockedByVerification
                            ? context.secondaryText
                            : context.onInkFg,
                      ),
                      label: Text(
                        AppStrings.messageButton,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: isLockedByVerification
                              ? context.secondaryText
                              : context.onInkFg,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            Semantics(
              button: true,
              label: isRequested
                  ? AppStrings.requestSent
                  : AppStrings.sendBuddyRequest,
              child: SizedBox(
                height: 46,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: isLockedByVerification
                        ? context.mutedSurface
                        : (isRequested ? context.successTintBg : context.inkBg),
                    foregroundColor: isLockedByVerification
                        ? context.secondaryText
                        : (isRequested ? AppColors.success : context.onInkFg),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: (isSending || isRequested)
                      ? null
                      : () {
                          HapticFeedback.lightImpact();
                          onRequestTap();
                        },
                  icon: isSending
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: context.onInkFg,
                          ),
                        )
                      : Icon(
                          isRequested
                              ? Icons.check_circle_outline_rounded
                              : Icons.person_add_alt_1_rounded,
                          size: 17,
                        ),
                  label: Text(
                    isRequested ? _requestedLabel : AppStrings.sendBuddyRequest,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: isLockedByVerification
                          ? context.secondaryText
                          : (isRequested ? AppColors.success : context.onInkFg),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
