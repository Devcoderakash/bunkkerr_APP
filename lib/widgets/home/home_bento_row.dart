import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/campus_feed_service.dart';
import '../../theme/app_strings.dart';
import '../../theme/app_theme.dart';
import '../design/design_system.dart';

/// 2-column mixed-height Candy Bento grid: Daily Quest (tall), Free Hour, and Streak.
class HomeBentoRow extends StatelessWidget {
  const HomeBentoRow({
    super.key,
    required this.hasSavedPlan,
    required this.dailyQuest,
    required this.onFreeHourTap,
    required this.onQuestComplete,
    this.streakDays = 0,
  });

  final bool hasSavedPlan;
  final DailyQuest dailyQuest;
  final VoidCallback onFreeHourTap;
  final VoidCallback onQuestComplete;
  final int streakDays;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _DailyQuestTile(
            dailyQuest: dailyQuest,
            onQuestComplete: onQuestComplete,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _FreeHourTile(hasSavedPlan: hasSavedPlan, onTap: onFreeHourTap),
              const SizedBox(height: 12),
              _StreakMiniTile(streakDays: streakDays),
            ],
          ),
        ),
      ],
    );
  }
}

class _DailyQuestTile extends StatelessWidget {
  const _DailyQuestTile({
    required this.dailyQuest,
    required this.onQuestComplete,
  });

  final DailyQuest dailyQuest;
  final VoidCallback onQuestComplete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final peachAccent = context.candyAccent(CandyTone.peach);
    final complete = dailyQuest.isCompleted;

    return BentoTile(
      tone: CandyTone.peach,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatRing(
                progress: complete ? 1.0 : 0.35,
                size: 46,
                strokeWidth: 5,
                activeColor: complete ? AppColors.success : peachAccent,
                center: Text(
                  dailyQuest.emoji,
                  style: const TextStyle(fontSize: 18),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: complete
                          ? context.successTintBg
                          : context.surfaceColor.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        dailyQuest.subtitle,
                        style: textTheme.bodySmall?.copyWith(
                          color: complete ? AppColors.success : peachAccent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(AppStrings.dailyQuestTitle, style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            dailyQuest.title,
            style: textTheme.bodySmall,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 16),
          Semantics(
            button: true,
            label: complete
                ? AppStrings.questDoneLabel
                : AppStrings.markDoneButton,
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: complete
                      ? context.successTintBg
                      : context.inkBg,
                  foregroundColor: complete
                      ? AppColors.success
                      : context.onInkFg,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: complete
                    ? null
                    : () {
                        HapticFeedback.lightImpact();
                        onQuestComplete();
                      },
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        complete
                            ? Icons.check_circle_rounded
                            : Icons.bolt_rounded,
                        size: 16,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        complete
                            ? AppStrings.questDoneLabel
                            : AppStrings.markDoneButton,
                        style: textTheme.bodySmall?.copyWith(
                          color: complete ? AppColors.success : context.onInkFg,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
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

class _FreeHourTile extends StatelessWidget {
  const _FreeHourTile({required this.hasSavedPlan, required this.onTap});

  final bool hasSavedPlan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final mintAccent = context.candyAccent(CandyTone.mint);

    return BentoTile(
      tone: CandyTone.mint,
      padding: const EdgeInsets.all(14),
      semanticLabel: '${AppStrings.freeHourTitle} ${AppStrings.findBuddyNow}',
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Blob3D(
                emoji: '⚡',
                tone: CandyTone.mint,
                size: 38,
                borderRadius: 13,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.freeHourTitle,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hasSavedPlan
                ? AppStrings.freeHourSubtitle
                : AppStrings.setPlanFirstHint,
            style: textTheme.bodySmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.findBuddyNow,
                  style: textTheme.labelMedium?.copyWith(
                    color: mintAccent,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: context.surfaceColor.withValues(alpha: 0.85),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                child: Icon(
                  Icons.north_east_rounded,
                  size: 15,
                  color: mintAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StreakMiniTile extends StatelessWidget {
  const _StreakMiniTile({required this.streakDays});

  final int streakDays;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final filledDots = streakDays.clamp(0, 7);
    final activeDotColor = context.isDark
        ? AppColors.accentLime
        : context.candyAccent(CandyTone.lime);

    return BentoTile(
      tone: CandyTone.lime,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Mascot(
                mood: streakDays > 0 ? MascotMood.fire : MascotMood.sleepy,
                size: 38,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$streakDays d',
                      style: textTheme.titleLarge?.copyWith(height: 1.0),
                    ),
                    Text(
                      AppStrings.streakCardTitle,
                      style: textTheme.bodySmall?.copyWith(fontSize: 11.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 7; i++)
                Container(
                  width: 14,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i < filledDots
                        ? activeDotColor
                        : context.borderColor.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
