import 'package:flutter/material.dart';

import '../../theme/app_strings.dart';
import '../../theme/app_theme.dart';
import '../design/stat_ring.dart';

/// High-contrast dark progress Bento tile tracking Vibe, Quest, and Events status for today.
class TodayProgressCard extends StatelessWidget {
  const TodayProgressCard({
    super.key,
    required this.hasVibeToday,
    required this.questDone,
    required this.eventsCount,
  });

  final bool hasVibeToday;
  final bool questDone;
  final int eventsCount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dark = context.isDark;
    final completedSteps =
        (hasVibeToday ? 1 : 0) +
        (questDone ? 1 : 0) +
        (eventsCount > 0 ? 1 : 0);
    final progress = completedSteps / 3.0;
    final percentLabel = '${(progress * 100).round()}%';

    final cardBg = dark ? AppColors.darkSurfaceElevated : AppColors.ink;
    final border = dark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.white.withValues(alpha: 0.10);

    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(AppTheme.radiusBento),
          border: Border.all(color: border),
          boxShadow: context.softTintedShadow(AppColors.accentPurple),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.todaysProgressTitle,
                    style: textTheme.titleLarge?.copyWith(
                      color: AppColors.onInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ProgressStatusLine(
                    done: hasVibeToday,
                    label: "Today's vibe",
                  ),
                  const SizedBox(height: 6),
                  _ProgressStatusLine(
                    done: questDone,
                    label: questDone ? 'Quest completed' : 'Quest step left',
                  ),
                  const SizedBox(height: 6),
                  _ProgressStatusLine(
                    done: eventsCount > 0,
                    label: '$eventsCount upcoming events',
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            StatRing(
              progress: progress,
              size: 72,
              strokeWidth: 7,
              activeColor: AppColors.accentLime,
              trackColor: Colors.white.withValues(alpha: 0.14),
              semanticLabel: '${AppStrings.todaysProgressTitle} $percentLabel',
              center: Text(
                percentLabel,
                style: textTheme.titleSmall?.copyWith(
                  color: AppColors.accentLime,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressStatusLine extends StatelessWidget {
  const _ProgressStatusLine({required this.done, required this.label});

  final bool done;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Icon(
          done
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          size: 16,
          color: done
              ? AppColors.accentLime
              : Colors.white.withValues(alpha: 0.45),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: done
                  ? AppColors.onInk
                  : Colors.white.withValues(alpha: 0.72),
              fontWeight: done ? FontWeight.w600 : FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
