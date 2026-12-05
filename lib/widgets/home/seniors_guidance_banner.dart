import 'package:flutter/material.dart';

import '../../theme/app_strings.dart';
import '../../theme/app_theme.dart';
import '../design/design_system.dart';

/// Candy Bento banner for "Ask a senior" with overlapping mentor avatars,
/// high-contrast CTA pill, and live incoming mentor inbox badge.
class SeniorsGuidanceBanner extends StatelessWidget {
  const SeniorsGuidanceBanner({
    super.key,
    this.mentorAvatars = const [],
    this.isApprovedMentor = false,
    this.pendingIncomingCount = 0,
    this.onExploreTap,
    this.onInboxTap,
  });

  final List<String> mentorAvatars;
  final bool isApprovedMentor;
  final int pendingIncomingCount;
  final VoidCallback? onExploreTap;
  final VoidCallback? onInboxTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final visibleAvatars = mentorAvatars.take(3).toList();

    return BentoTile(
      tone: CandyTone.lavender,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (visibleAvatars.isNotEmpty) ...[
                AvatarStack(
                  emojis: visibleAvatars,
                  maxVisible: 3,
                  avatarSize: 34,
                  overlapStep: 19,
                  ringColor: context.surfaceColor,
                ),
                const SizedBox(width: 12),
              ] else ...[
                const Blob3D(
                  emoji: '🎓',
                  tone: CandyTone.lavender,
                  size: 42,
                  borderRadius: 14,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.askSeniorTitle,
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      AppStrings.askSeniorSubtitle,
                      style: textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              InkButton(
                label: AppStrings.exploreButton,
                height: 48,
                expand: false,
                onPressed: onExploreTap,
              ),
            ],
          ),
          if (isApprovedMentor && pendingIncomingCount > 0) ...[
            const SizedBox(height: 12),
            Semantics(
              button: true,
              label: '${AppStrings.mentorInboxTitle} ($pendingIncomingCount)',
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Material(
                  color: context.surfaceColor.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: onInboxTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.inbox_rounded,
                            size: 18,
                            color: context.accentColor,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${AppStrings.mentorInboxTitle}: $pendingIncomingCount pending ${pendingIncomingCount == 1 ? 'request' : 'requests'}',
                              style: textTheme.labelLarge?.copyWith(
                                color: context.primaryText,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: context.secondaryText,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
