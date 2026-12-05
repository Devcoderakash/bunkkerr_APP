import 'package:flutter/material.dart';

import '../models/message.dart';
import '../theme/app_theme.dart';

/// Chat message bubble aligned right (mine with gradient) or left (theirs).
class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.message, required this.isMine});

  final Message message;
  final bool isMine;

  String _formatClockTime(DateTime dateTime) {
    final hour24 = dateTime.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour12:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.74,
        ),
        child: Column(
          crossAxisAlignment: isMine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
              decoration: BoxDecoration(
                gradient: isMine ? AppColors.accentGradient : null,
                color: isMine ? null : context.surfaceColor,
                border: isMine
                    ? null
                    : Border.all(
                        color: context.borderColor.withValues(alpha: 0.7),
                      ),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(AppTheme.radiusLarge),
                  topRight: const Radius.circular(AppTheme.radiusLarge),
                  bottomLeft: Radius.circular(
                    isMine ? AppTheme.radiusLarge : 6,
                  ),
                  bottomRight: Radius.circular(
                    isMine ? 6 : AppTheme.radiusLarge,
                  ),
                ),
                boxShadow: context.adaptiveShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (message.hasStoryReply) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      margin: const EdgeInsets.only(bottom: 7),
                      decoration: BoxDecoration(
                        color: isMine
                            ? Colors.white.withValues(alpha: 0.16)
                            : context.mutedSurface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border(
                          left: BorderSide(
                            color: isMine
                                ? Colors.white.withValues(alpha: 0.85)
                                : context.accentColor,
                            width: 3,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            message.replyStoryMood != null &&
                                    message.replyStoryMood!.isNotEmpty
                                ? 'Replied to story • ${message.replyStoryMood}'
                                : 'Replied to story',
                            style: textTheme.labelSmall?.copyWith(
                              color: isMine
                                  ? AppColors.onAccent.withValues(alpha: 0.85)
                                  : context.accentColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 10.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            message.replyStoryText ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: isMine
                                  ? AppColors.onAccent.withValues(alpha: 0.92)
                                  : context.secondaryText,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Text(
                    message.text,
                    style: textTheme.bodyLarge?.copyWith(
                      fontSize: 15,
                      color: isMine ? AppColors.onAccent : context.primaryText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                _formatClockTime(message.sentAt),
                style: textTheme.bodySmall?.copyWith(
                  color: context.secondaryText,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
