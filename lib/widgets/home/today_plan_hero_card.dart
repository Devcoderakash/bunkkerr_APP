import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../models/plan_type.dart';
import '../../models/student.dart';
import '../../models/today_plan.dart';
import '../../theme/app_strings.dart';
import '../../theme/app_theme.dart';
import '../design/design_system.dart';

/// Hero Bento card ("Today's vibe") featuring 3D Blob art, sticker picker,
/// avatar stack social proof, reduced-motion support, and optional past/future day state.
class TodayPlanHeroCard extends StatelessWidget {
  const TodayPlanHeroCard({
    super.key,
    required this.savedPlan,
    required this.selectedType,
    required this.noteController,
    required this.matchedStudents,
    required this.isMutating,
    required this.celebrationTick,
    required this.onSelectPlan,
    required this.onSavePlan,
    required this.onViewMatches,
    required this.onChangePlan,
    this.isViewingToday = true,
    this.selectedDateLabel,
    this.eventsOnSelectedDate = 0,
    this.onBackToToday,
  });

  final TodayPlan? savedPlan;
  final PlanType? selectedType;
  final TextEditingController noteController;
  final List<Student> matchedStudents;
  final bool isMutating;
  final int celebrationTick;
  final ValueChanged<PlanType> onSelectPlan;
  final VoidCallback onSavePlan;
  final VoidCallback onViewMatches;
  final VoidCallback onChangePlan;
  final bool isViewingToday;
  final String? selectedDateLabel;
  final int eventsOnSelectedDate;
  final VoidCallback? onBackToToday;

  @override
  Widget build(BuildContext context) {
    if (!isViewingToday) {
      return _buildOtherDayCard(context);
    }
    if (savedPlan != null) {
      return _buildActiveCard(context, savedPlan!);
    }
    return _buildSelectionCard(context);
  }

  BoxDecoration _heroDecoration(BuildContext context) {
    final dark = context.isDark;
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: dark
            ? const [Color(0xFF281D58), Color(0xFF17182E)]
            : const [Color(0xFF5B3CE8), Color(0xFF7B61FF), Color(0xFF9D4EDD)],
      ),
      borderRadius: BorderRadius.circular(AppTheme.radiusBento),
      border: Border.all(
        color: dark
            ? AppColors.accentVioletLight.withValues(alpha: 0.48)
            : Colors.white.withValues(alpha: 0.42),
        width: 1.3,
      ),
      boxShadow: [
        BoxShadow(
          color: dark
              ? Colors.black.withValues(alpha: 0.35)
              : AppColors.accentPurple.withValues(alpha: 0.28),
          blurRadius: 26,
          offset: const Offset(0, 12),
        ),
      ],
    );
  }

  Widget _buildOtherDayCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subtitle = eventsOnSelectedDate > 0
        ? '$eventsOnSelectedDate campus ${eventsOnSelectedDate == 1 ? 'event' : 'events'} scheduled for this day.'
        : AppStrings.dayNoVibeSubtitle;

    return BentoTile(
      tone: CandyTone.sky,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Blob3D(
                emoji: '🗓️',
                tone: CandyTone.lavender,
                size: 54,
                borderRadius: 18,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (selectedDateLabel != null)
                      Text(
                        selectedDateLabel!,
                        style: textTheme.labelMedium?.copyWith(
                          color: context.candyAccent(CandyTone.sky),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    Text(
                      AppStrings.dayNoVibeTitle,
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          if (onBackToToday != null) ...[
            const SizedBox(height: 16),
            InkButton(
              label: AppStrings.backToTodayButton,
              trailingIcon: Icons.today_rounded,
              onPressed: onBackToToday,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSelectionCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dark = context.isDark;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedSize(
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: _heroDecoration(context),
        child: Stack(
          children: [
            // Soft aurora highlight wash behind top-right hero 3D orb.
            Positioned(
              right: -36,
              top: -36,
              child: IgnorePointer(
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        (dark ? AppColors.accentLime : AppColors.accentPeach)
                            .withValues(alpha: dark ? 0.16 : 0.28),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Protective dark scrim so foreground text always hits crisp contrast.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.black.withValues(alpha: dark ? 0.08 : 0.12),
                        Colors.black.withValues(alpha: dark ? 0.22 : 0.04),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Text(
                                AppStrings.todaysVibeEyebrow,
                                style: textTheme.bodySmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              AppStrings.whatsTheVibeToday,
                              style: textTheme.headlineMedium?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppStrings.pickVibeSubtitle,
                              style: textTheme.bodySmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.88),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Blob3D(
                        emoji: selectedType?.emoji ?? '✨',
                        tone: CandyTone.peach,
                        size: 58,
                        borderRadius: 20,
                        colors: const [Color(0xFFFFB870), Color(0xFFFF7A90)],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 54,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: PlanType.values.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final type = PlanType.values[index];
                        final isSelected = selectedType == type;
                        return Semantics(
                          button: true,
                          selected: isSelected,
                          label: '${type.label}, ${type.emoji}',
                          child: AnimatedScale(
                            duration: reducedMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 220),
                            curve: Curves.easeOutBack,
                            scale: isSelected ? 1.07 : 1.0,
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: isMutating
                                    ? null
                                    : () {
                                        HapticFeedback.selectionClick();
                                        onSelectPlan(type);
                                      },
                                child: AnimatedContainer(
                                  duration: reducedMotion
                                      ? Duration.zero
                                      : const Duration(milliseconds: 200),
                                  constraints: const BoxConstraints(
                                    minHeight: 48,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 15,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? (dark
                                              ? AppColors.accentLime
                                              : Colors.white)
                                        : Colors.white.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.transparent
                                          : Colors.white.withValues(
                                              alpha: 0.34,
                                            ),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        type.emoji,
                                        style: const TextStyle(fontSize: 17),
                                      ),
                                      const SizedBox(width: 7),
                                      Text(
                                        type.label,
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: isSelected
                                              ? (dark
                                                    ? AppColors
                                                          .accentLimeDarkText
                                                    : AppColors.ink)
                                              : Colors.white,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (selectedType != null) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: noteController,
                      maxLength: 60,
                      cursorColor: context.accentColor,
                      style: textTheme.bodyLarge?.copyWith(
                        fontSize: 14,
                        color: context.primaryText,
                      ),
                      decoration: InputDecoration(
                        hintText: AppStrings.noteHint,
                        hintStyle: textTheme.bodyMedium?.copyWith(
                          color: context.secondaryText,
                        ),
                        filled: true,
                        fillColor: context.surfaceColor,
                        counterStyle: textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.90),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 13,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusLarge,
                          ),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusLarge,
                          ),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusLarge,
                          ),
                          borderSide: BorderSide(
                            color: context.accentColor,
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    InkButton(
                      label: AppStrings.setMyVibeButton,
                      trailingIcon: Icons.auto_awesome_rounded,
                      isLoading: isMutating,
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        onSavePlan();
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveCard(BuildContext context, TodayPlan plan) {
    final textTheme = Theme.of(context).textTheme;
    final dark = context.isDark;
    final visibleAvatars = matchedStudents.take(4).toList();
    final matchCount = matchedStudents.length;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: _heroDecoration(context),
      child: Stack(
        children: [
          Positioned(
            right: -32,
            top: -32,
            child: IgnorePointer(
              child: Container(
                width: 168,
                height: 168,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      (dark ? AppColors.accentLime : AppColors.accentMint)
                          .withValues(alpha: dark ? 0.16 : 0.25),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (celebrationTick > 0)
            Positioned.fill(
              child: IgnorePointer(
                child: _SparkleBurstOverlay(key: ValueKey(celebrationTick)),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        AppStrings.todaysPlanEyebrow,
                        style: textTheme.bodySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: dark
                                  ? AppColors.accentLime
                                  : AppColors.accentMint,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            AppStrings.liveBadge,
                            style: textTheme.bodySmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Blob3D(
                      emoji: plan.planType.emoji,
                      size: 62,
                      borderRadius: 21,
                      colors: plan.planType.gradientColors,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.todaysPlanLabel(plan.planType.label),
                            style: textTheme.headlineMedium?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          if (plan.note != null &&
                              plan.note!.trim().isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              '"${plan.note!.trim()}"',
                              style: textTheme.bodySmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontStyle: FontStyle.italic,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (visibleAvatars.isNotEmpty) ...[
                      AvatarStack(
                        emojis: visibleAvatars
                            .map((s) => s.emojiAvatar)
                            .toList(),
                        maxVisible: 4,
                        avatarSize: 32,
                        overlapStep: 19,
                        ringColor: Colors.white.withValues(alpha: 0.9),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Text(
                        AppStrings.studentsSameVibe(matchCount),
                        style: textTheme.bodySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: InkButton(
                        label: AppStrings.seeMatchesButton,
                        trailingIcon: Icons.arrow_forward_rounded,
                        onPressed: onViewMatches,
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 52,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        onPressed: isMutating ? null : onChangePlan,
                        child: isMutating
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(AppStrings.changePlanButton),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SparkleBurstOverlay extends StatelessWidget {
  const _SparkleBurstOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    const particles = [
      Alignment(-0.8, -0.7),
      Alignment(-0.2, -0.85),
      Alignment(0.45, -0.75),
      Alignment(0.85, -0.35),
      Alignment(-0.65, 0.35),
      Alignment(0.65, 0.45),
    ];
    const particleColors = [
      Colors.white,
      AppColors.accentPeach,
      AppColors.accentMint,
      AppColors.accentLime,
      AppColors.accentMint,
      AppColors.accentPeach,
    ];

    return Stack(
      children: [
        for (var i = 0; i < particles.length; i++)
          Align(
            alignment: particles[i],
            child:
                Icon(
                      Icons.auto_awesome_rounded,
                      color: particleColors[i],
                      size: i.isEven ? 20 : 14,
                    )
                    .animate()
                    .fadeIn(delay: (40 * i).ms, duration: 220.ms)
                    .scale(
                      begin: const Offset(0.3, 0.3),
                      end: const Offset(1.3, 1.3),
                      duration: 380.ms,
                      curve: Curves.easeOutBack,
                    )
                    .fadeOut(delay: 480.ms, duration: 350.ms),
          ),
      ],
    );
  }
}
