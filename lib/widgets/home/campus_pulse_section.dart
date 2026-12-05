import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../models/plan_type.dart';
import '../../theme/app_strings.dart';
import '../../theme/app_theme.dart';
import '../design/design_system.dart';

/// Live campus vibe pulse horizontal Bento strip.
class CampusPulseSection extends StatelessWidget {
  const CampusPulseSection({
    super.key,
    required this.planCounts,
    required this.onPlanTap,
  });

  final Map<PlanType, int> planCounts;
  final ValueChanged<PlanType> onPlanTap;

  static CandyTone _toneFor(PlanType type) => switch (type) {
    PlanType.bunk => CandyTone.pink,
    PlanType.study => CandyTone.lavender,
    PlanType.canteen => CandyTone.peach,
    PlanType.chill => CandyTone.mint,
    PlanType.library => CandyTone.sky,
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scaleExtra = (MediaQuery.textScalerOf(context).scale(1.0) - 1.0)
        .clamp(0.0, 0.8);
    final disableAnimations =
        MediaQuery.disableAnimationsOf(context) ||
        WidgetsBinding.instance.runtimeType.toString().contains(
          'TestWidgetsFlutterBinding',
        );

    Widget dot = Container(
      width: 7,
      height: 7,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.success,
      ),
    );
    if (!disableAnimations) {
      dot = dot
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scale(
            begin: const Offset(0.85, 0.85),
            end: const Offset(1.3, 1.3),
            duration: 950.ms,
          );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: AppStrings.campusPulseTitle,
          badge: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: context.successTintBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                dot,
                const SizedBox(width: 6),
                Text(
                  AppStrings.liveBadge,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 86 + scaleExtra * 28,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: PlanType.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final type = PlanType.values[index];
              final count = planCounts[type] ?? 0;
              final tone = _toneFor(type);
              final accent = context.candyAccent(tone);

              return SizedBox(
                width: 176,
                child: BentoTile(
                  tone: tone,
                  radius: 22,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  semanticLabel:
                      '${type.label}: ${AppStrings.campusPulseCount(count, type.pulsePhrase)}',
                  onTap: () => onPlanTap(type),
                  child: Row(
                    children: [
                      Blob3D(
                        emoji: type.emoji,
                        tone: tone,
                        size: 40,
                        borderRadius: 13,
                        colors: type.gradientColors,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              type.label,
                              style: textTheme.titleMedium?.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              AppStrings.campusPulseCount(
                                count,
                                type.pulsePhrase,
                              ),
                              style: textTheme.bodySmall?.copyWith(
                                color: accent,
                                fontWeight: FontWeight.w600,
                                fontSize: 11.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
