import 'package:flutter/material.dart';

import '../models/conversation.dart';
import '../theme/app_theme.dart';
import 'avatar_badge.dart';
import 'design/design_system.dart';

/// Clean high-contrast conversation row without expensive per-item backdrop blur.
class ConversationTile extends StatelessWidget {
  const ConversationTile({
    super.key,
    required this.conversation,
    required this.onTap,
  });

  final Conversation conversation;
  final VoidCallback onTap;

  String _formatRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24 && dateTime.day == now.day) {
      return '${diff.inHours}h';
    }
    if (diff.inHours < 48 && dateTime.day == now.day - 1) return 'Yesterday';
    return '${dateTime.day}/${dateTime.month}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final student = conversation.student;
    final dark = context.isDark;
    final hasUnread = conversation.unreadCount > 0;
    final preview = conversation.lastMessage.trim().isEmpty
        ? 'Say hi to ${student.name.split(' ').first}'
        : conversation.lastMessage;

    return Semantics(
      button: true,
      label:
          '${student.name}, $preview, ${_formatRelativeTime(conversation.lastMessageAt)}',
      child: GlassCard(
        padding: EdgeInsets.zero,
        borderRadius: BorderRadius.circular(AppTheme.radiusBento),
        tintColor: hasUnread
            ? context.candyFill(CandyTone.lavender)
            : context.surfaceColor,
        tintOpacity: dark ? (hasUnread ? 0.85 : 0.78) : 0.96,
        borderColor: hasUnread
            ? context.accentColor.withValues(alpha: 0.36)
            : context.borderColor,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.radiusBento),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  AvatarBadge(
                    emoji: student.emojiAvatar,
                    avatarUrl: student.avatarUrl,
                    size: 54,
                    emojiSize: 27,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                student.name,
                                style: textTheme.titleMedium?.copyWith(
                                  color: context.primaryText,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (student.isVerified) ...[
                              const SizedBox(width: 5),
                              Icon(
                                Icons.verified_rounded,
                                color: context.accentColor,
                                size: 16,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          preview,
                          style: textTheme.bodyMedium?.copyWith(
                            color: hasUnread
                                ? context.primaryText
                                : context.secondaryText,
                            fontWeight: hasUnread
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _formatRelativeTime(conversation.lastMessageAt),
                        style: textTheme.bodySmall?.copyWith(
                          color: hasUnread
                              ? context.accentColor
                              : context.secondaryText,
                          fontWeight: hasUnread
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (hasUnread)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: context.inkBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${conversation.unreadCount}',
                            style: textTheme.bodySmall?.copyWith(
                              color: context.onInkFg,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        )
                      else
                        const SizedBox(height: 18),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
