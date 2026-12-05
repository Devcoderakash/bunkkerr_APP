import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/senior.dart';
import '../models/senior_topic.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import 'design/design_system.dart';

/// Candy Bento mentor discovery card in SeniorsScreen.
class SeniorCard extends StatelessWidget {
  const SeniorCard({
    super.key,
    required this.senior,
    required this.onViewProfile,
  });

  final Senior senior;
  final VoidCallback onViewProfile;

  static CandyTone _toneFor(SeniorTopic topic) => switch (topic) {
    SeniorTopic.placements => CandyTone.lavender,
    SeniorTopic.coding => CandyTone.sky,
    SeniorTopic.dsa => CandyTone.mint,
    SeniorTopic.hackathons => CandyTone.pink,
    SeniorTopic.exams => CandyTone.peach,
    SeniorTopic.internships => CandyTone.lime,
    SeniorTopic.collegeLife => CandyTone.lavender,
    SeniorTopic.higherStudies => CandyTone.sky,
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final visibleTopics = senior.topics.take(3).toList();
    final cardTone = visibleTopics.isNotEmpty
        ? _toneFor(visibleTopics.first)
        : CandyTone.lavender;
    final accent = context.candyAccent(cardTone);

    return BentoTile(
      tone: cardTone,
      padding: const EdgeInsets.all(16),
      semanticLabel:
          '${senior.name}, ${senior.branch}, ${AppStrings.viewProfile}',
      onTap: () {
        HapticFeedback.selectionClick();
        onViewProfile();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Blob3D(
                emoji: senior.emojiAvatar,
                tone: cardTone,
                size: 56,
                borderRadius: 19,
                colors: visibleTopics.isNotEmpty
                    ? visibleTopics.first.gradientColors
                    : null,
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
                            senior.name,
                            style: textTheme.titleMedium?.copyWith(
                              color: context.primaryText,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (senior.isVerified) ...[
                          const SizedBox(width: 6),
                          Semantics(
                            label: AppStrings.verifiedSeniorBadge,
                            child: Icon(
                              Icons.verified_rounded,
                              color: context.accentColor,
                              size: 16,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${senior.branch} • ${AppStrings.formatAcademicYear(senior.year)} • ${senior.college}',
                      style: textTheme.bodySmall?.copyWith(
                        color: context.secondaryText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (senior.isVerified || senior.isAvailableNow) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (senior.isVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: context.surfaceColor.withValues(
                                  alpha: 0.72,
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                AppStrings.verifiedSeniorBadge,
                                style: textTheme.bodySmall?.copyWith(
                                  color: context.chipTintFg,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          if (senior.isAvailableNow)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: context.successTintBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: AppColors.success,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    AppStrings.availableNow,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.success,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: visibleTopics
                .map(
                  (topic) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: context.surfaceColor.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(topic.emoji, style: const TextStyle(fontSize: 12)),
                        const SizedBox(width: 5),
                        Text(
                          topic.label,
                          style: textTheme.bodySmall?.copyWith(
                            color: context.primaryText,
                            fontWeight: FontWeight.w600,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.volunteer_activism_rounded, size: 15, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  AppStrings.helpedJuniors(senior.helpedCount),
                  style: textTheme.bodySmall?.copyWith(
                    color: context.secondaryText,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                label: '${AppStrings.viewProfile} ${senior.name}',
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: context.inkBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AppStrings.viewProfile,
                            style: textTheme.bodySmall?.copyWith(
                              color: context.onInkFg,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: context.onInkFg,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
