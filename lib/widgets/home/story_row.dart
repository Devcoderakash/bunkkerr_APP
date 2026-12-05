import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../models/story.dart';
import '../../theme/app_theme.dart';
import '../avatar_badge.dart';
import '../design/section_header.dart';

/// Home horizontal campus story row: own add-story / active tile + unseen/seen student rings.
class CampusStoryRow extends StatelessWidget {
  const CampusStoryRow({
    super.key,
    required this.currentUser,
    required this.groups,
    required this.onAddStory,
    required this.onOpenGroup,
  });

  final AppUser currentUser;
  final List<StoryAuthorGroup> groups;
  final VoidCallback onAddStory;
  final ValueChanged<int> onOpenGroup;

  @override
  Widget build(BuildContext context) {
    final ownGroupIndex = groups.indexWhere((g) => g.isOwn);
    final peerGroups = <MapEntry<int, StoryAuthorGroup>>[
      for (var i = 0; i < groups.length; i++)
        if (!groups[i].isOwn) MapEntry(i, groups[i]),
    ];

    final textTheme = Theme.of(context).textTheme;
    final scaleExtra = (MediaQuery.textScalerOf(context).scale(1.0) - 1.0)
        .clamp(0.0, 0.8);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Campus stories',
          actionLabel: '+ Add story',
          onActionTap: onAddStory,
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 98 + scaleExtra * 28,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _OwnStoryTile(
                user: currentUser,
                hasOwnStory: ownGroupIndex != -1,
                onTap: ownGroupIndex != -1
                    ? () => onOpenGroup(ownGroupIndex)
                    : onAddStory,
                onAddTap: onAddStory,
              ),
              if (peerGroups.isEmpty) ...[
                const SizedBox(width: 12),
                Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: context.surfaceColor.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                    border: Border.all(
                      color: context.borderColor.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No campus stories right now',
                        style: textTheme.labelLarge?.copyWith(
                          color: context.primaryText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Share a 24h update with your college',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ] else
                for (final entry in peerGroups) ...[
                  const SizedBox(width: 12),
                  _PeerStoryTile(
                    group: entry.value,
                    onTap: () => onOpenGroup(entry.key),
                  ),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

class _OwnStoryTile extends StatelessWidget {
  const _OwnStoryTile({
    required this.user,
    required this.hasOwnStory,
    required this.onTap,
    required this.onAddTap,
  });

  final AppUser user;
  final bool hasOwnStory;
  final VoidCallback onTap;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      width: 72,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: hasOwnStory ? AppColors.accentGradient : null,
                    border: hasOwnStory
                        ? null
                        : Border.all(color: context.borderColor, width: 1.5),
                  ),
                  child: AvatarBadge(
                    emoji: user.emojiAvatar,
                    avatarUrl: user.avatarUrl,
                    size: 56,
                    emojiSize: 26,
                    backgroundColor: context.surfaceColor,
                  ),
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: GestureDetector(
                    onTap: onAddTap,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        gradient: AppColors.accentGradient,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: context.bgColor,
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              hasOwnStory ? 'Your story' : 'Add story',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: context.primaryText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeerStoryTile extends StatelessWidget {
  const _PeerStoryTile({required this.group, required this.onTap});

  final StoryAuthorGroup group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final unseen = group.hasUnseen;
    final firstName = group.authorName.trim().split(RegExp(r'\s+')).first;

    return SizedBox(
      width: 72,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: unseen ? AppColors.accentGradient : null,
                border: unseen
                    ? null
                    : Border.all(
                        color: context.borderColor.withValues(alpha: 0.9),
                        width: 2,
                      ),
              ),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: context.bgColor,
                  shape: BoxShape.circle,
                ),
                child: AvatarBadge(
                  emoji: group.authorEmoji,
                  avatarUrl: group.authorAvatarUrl,
                  size: 52,
                  emojiSize: 24,
                  backgroundColor: context.surfaceColor,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              firstName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: unseen ? context.primaryText : context.secondaryText,
                fontWeight: unseen ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
