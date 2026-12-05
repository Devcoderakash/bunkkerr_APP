import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/campus_feed_service.dart';
import '../../theme/app_strings.dart';
import '../../theme/app_theme.dart';
import '../design/design_system.dart';

/// "Open jams" horizontal Candy Bento list on Home.
class OpenJamsSection extends StatelessWidget {
  const OpenJamsSection({
    super.key,
    required this.jams,
    required this.onToggleJoin,
    this.onCreateJam,
    this.isLockedByVerification = false,
  });

  final List<OpenJam> jams;
  final ValueChanged<OpenJam> onToggleJoin;
  final VoidCallback? onCreateJam;
  final bool isLockedByVerification;

  static const _tones = [CandyTone.sky, CandyTone.mint, CandyTone.peach];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: AppStrings.openJamsTitle,
          actionLabel: onCreateJam != null ? AppStrings.createJamButton : null,
          onActionTap: onCreateJam,
        ),
        const SizedBox(height: 12),
        if (jams.isEmpty)
          GlassCard(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                const Mascot(mood: MascotMood.sleepy, size: 46),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    AppStrings.noOpenJams,
                    style: textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          )
        else
          Builder(
            builder: (context) {
              final textScale = MediaQuery.textScalerOf(context).scale(1.0);
              final scaleExtra = (textScale - 1.0).clamp(0.0, 0.8);
              return SizedBox(
                height: 172 + scaleExtra * 55,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: jams.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final jam = jams[index];
                    final tone = _tones[index % _tones.length];
                    return SizedBox(
                      width: 248 + scaleExtra * 60,
                      child: BentoTile(
                        tone: tone,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    jam.title,
                                    style: textTheme.titleMedium,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  flex: 0,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.surfaceColor.withValues(
                                        alpha: 0.72,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      AppStrings.spotsLeft(jam.spotsLeft),
                                      style: textTheme.bodySmall?.copyWith(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: context.candyAccent(tone),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              jam.timeLabel,
                              style: textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const Spacer(),
                            Row(
                              children: [
                                Expanded(
                                  child: AvatarStack(
                                    emojis: jam.participantAvatars,
                                    maxVisible: 3,
                                    avatarSize: 28,
                                    overlapStep: 17,
                                    ringColor: context.surfaceColor,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Semantics(
                                  button: true,
                                  selected: jam.isJoined,
                                  label:
                                      '${jam.title} ${jam.isJoined ? AppStrings.joinedButton : AppStrings.joinButton}',
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minHeight: 48,
                                      minWidth: 82,
                                    ),
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: isLockedByVerification
                                            ? context.mutedSurface
                                            : (jam.isJoined
                                                  ? context.successTintBg
                                                  : context.inkBg),
                                        foregroundColor: isLockedByVerification
                                            ? context.secondaryText
                                            : (jam.isJoined
                                                  ? AppColors.success
                                                  : context.onInkFg),
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                      ),
                                      onPressed: () {
                                        HapticFeedback.selectionClick();
                                        onToggleJoin(jam);
                                      },
                                      child: Text(
                                        jam.isJoined
                                            ? AppStrings.joinedButton
                                            : AppStrings.joinButton,
                                        style: textTheme.bodySmall?.copyWith(
                                          color: isLockedByVerification
                                              ? context.secondaryText
                                              : (jam.isJoined
                                                    ? AppColors.success
                                                    : context.onInkFg),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
      ],
    );
  }
}
