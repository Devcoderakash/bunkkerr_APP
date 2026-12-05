import 'package:flutter/material.dart';

import '../../models/vibe.dart';
import '../../theme/app_theme.dart';
import '../avatar_badge.dart';
import '../design/design_system.dart';

/// Home preview of server-scored Vibe Match suggestions with real shared-signal explanations.
class VibeMatchSection extends StatelessWidget {
  const VibeMatchSection({
    super.key,
    required this.suggestions,
    required this.onSeeAllTap,
    required this.onSuggestionTap,
    this.onInviteTap,
  });

  final List<VibeMatchSuggestion> suggestions;
  final VoidCallback onSeeAllTap;
  final ValueChanged<VibeMatchSuggestion> onSuggestionTap;
  final VoidCallback? onInviteTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Vibe Match',
          actionLabel: 'See matches',
          onActionTap: onSeeAllTap,
        ),
        const SizedBox(height: 10),
        if (suggestions.isEmpty)
          GlassCard(
            padding: const EdgeInsets.all(16),
            onTap: onInviteTap ?? onSeeAllTap,
            child: Row(
              children: [
                const Blob3D(
                  emoji: '🪄',
                  tone: CandyTone.lavender,
                  size: 46,
                  borderRadius: 15,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Not enough connections yet. Invite your friends.',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Add interests, pick a vibe, or RSVP to events for real matches.',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 15,
                  color: context.secondaryText,
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 162,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: suggestions.take(8).length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final item = suggestions[index];
                const tones = [
                  CandyTone.lavender,
                  CandyTone.mint,
                  CandyTone.sky,
                  CandyTone.peach,
                ];
                final tone = tones[index % tones.length];

                return SizedBox(
                  width: 242,
                  child: BentoTile(
                    tone: tone,
                    radius: AppTheme.radiusBento,
                    padding: const EdgeInsets.all(14),
                    onTap: () => onSuggestionTap(item),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AvatarBadge(
                              emoji: item.emojiAvatar,
                              avatarUrl: item.avatarUrl,
                              size: 42,
                              emojiSize: 20,
                              backgroundColor: context.surfaceColor,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          item.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      if (item.isVerified) ...[
                                        const SizedBox(width: 4),
                                        Icon(
                                          Icons.verified_rounded,
                                          size: 14,
                                          color: context.accentColor,
                                        ),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    [
                                      if (item.handle?.isNotEmpty == true)
                                        '@${item.handle}',
                                      item.branch ?? item.year,
                                    ].join(' • '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall?.copyWith(
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        if (item.currentVibe != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: context.surfaceColor.withValues(alpha: 0.78),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${item.currentVibe!.emoji} ${item.currentVibe!.label}',
                              style: textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                        Text(
                          item.primaryReason,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: context.primaryText,
                            fontWeight: FontWeight.w600,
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
