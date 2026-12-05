import 'package:flutter/material.dart';

import '../models/plan_type.dart';
import '../theme/app_theme.dart';
import 'glass_container.dart';

/// Selectable campus plan card with soft shadow, Material icon, and scale state.
class PlanCard extends StatelessWidget {
  const PlanCard({
    super.key,
    required this.planType,
    required this.isSelected,
    required this.isDimmed,
    required this.onTap,
  });

  final PlanType planType;
  final bool isSelected;
  final bool isDimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = planType.gradientColors;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 220),
      opacity: isDimmed ? 0.52 : 1.0,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        scale: isSelected ? 1.02 : 1.0,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
            border: Border.all(
              color: isSelected
                  ? colors.first.withValues(alpha: 0.65)
                  : context.borderColor.withValues(alpha: 0.8),
            ),
            gradient: isSelected
                ? LinearGradient(
                    colors: [
                      colors.first.withValues(
                        alpha: context.isDark ? 0.24 : 0.12,
                      ),
                      colors.last.withValues(
                        alpha: context.isDark ? 0.12 : 0.06,
                      ),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: colors.first.withValues(alpha: 0.24),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : context.adaptiveShadow,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    ThreeDEmojiBadge(
                      emoji: planType.emoji,
                      size: 50,
                      emojiSize: 25,
                      colors: colors,
                      borderRadius: AppTheme.radiusMedium,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(planType.label, style: textTheme.titleLarge),
                          const SizedBox(height: 4),
                          Text(
                            planType.description,
                            style: textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      Icon(
                        Icons.check_circle_rounded,
                        color: colors.first,
                        size: 24,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
