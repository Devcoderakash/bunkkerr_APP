import 'package:flutter/material.dart';

import '../../models/plan_type.dart';
import '../../models/student.dart';
import '../../theme/app_strings.dart';
import '../../theme/app_theme.dart';
import '../avatar_badge.dart';
import '../design/bento_tile.dart';
import '../design/section_header.dart';

/// Horizontal square cards highlighting recently active students on campus.
class RecentlyActiveSection extends StatelessWidget {
  const RecentlyActiveSection({
    super.key,
    required this.students,
    required this.onSeeAllTap,
    required this.onStudentTap,
  });

  final List<Student> students;
  final VoidCallback onSeeAllTap;
  final ValueChanged<Student> onStudentTap;

  @override
  Widget build(BuildContext context) {
    if (students.isEmpty) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;
    final scaleExtra = (MediaQuery.textScalerOf(context).scale(1.0) - 1.0)
        .clamp(0.0, 0.8);
    const tones = [
      CandyTone.lavender,
      CandyTone.peach,
      CandyTone.sky,
      CandyTone.mint,
      CandyTone.pink,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: AppStrings.recentlyActiveTitle,
          onActionTap: onSeeAllTap,
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 120 + scaleExtra * 32,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: students.take(8).length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final student = students[index];
              final tone = tones[index % tones.length];
              final firstName = student.name.trim().split(RegExp(r'\s+')).first;

              return SizedBox(
                width: 106,
                child: BentoTile(
                  tone: tone,
                  radius: AppTheme.radiusLarge,
                  padding: const EdgeInsets.all(10),
                  semanticLabel: '${student.name}, ${student.planType.label}',
                  onTap: () => onStudentTap(student),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          AvatarBadge(
                            emoji: student.emojiAvatar,
                            avatarUrl: student.avatarUrl,
                            size: 46,
                            emojiSize: 22,
                            backgroundColor: context.surfaceColor,
                          ),
                          Positioned(
                            right: -4,
                            bottom: -4,
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: context.surfaceColor,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                student.planType.emoji,
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        firstName,
                        style: textTheme.labelMedium?.copyWith(
                          color: context.primaryText,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        student.planType.label,
                        style: textTheme.labelSmall?.copyWith(
                          color: context.candyAccent(tone),
                          fontWeight: FontWeight.w600,
                          fontSize: 10.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
