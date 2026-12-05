import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/app_user.dart';
import '../../theme/app_strings.dart';
import '../../theme/app_theme.dart';
import '../avatar_badge.dart';
import '../design/glass_card.dart';
import '../design/mascot.dart';
import '../notification_panel.dart';

/// Top Candy Bento Home header with gradient avatar, "Hey, name", date, fire Mascot streak, bell & search.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.user,
    required this.streakDays,
    this.onNotificationsTap,
    this.onSearchTap,
  });

  final AppUser user;
  final int streakDays;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onSearchTap;

  String get _firstName {
    final trimmed = user.name.trim();
    if (trimmed.isEmpty) return 'there';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String _formatDate(DateTime now) {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${weekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Semantics(
              label: '${user.name} avatar',
              child: AvatarBadge(
                emoji: user.emojiAvatar,
                avatarUrl: user.avatarUrl,
                size: 50,
                emojiSize: 23,
                backgroundColor: context.surfaceColor,
                showGradientRing: true,
                ringPadding: 2.5,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _formatDate(now),
                    style: textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: context.accentColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppStrings.heyGreeting(_firstName),
                    style: textTheme.headlineMedium?.copyWith(
                      color: context.primaryText,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (onSearchTap != null) ...[
              const SizedBox(width: 8),
              Semantics(
                button: true,
                label: AppStrings.homeSearchTooltip,
                child: GlassCard(
                  enableBlur: true,
                  blurSigma: 14,
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: AppStrings.homeSearchTooltip,
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        onSearchTap!();
                      },
                      icon: Icon(
                        Icons.search_rounded,
                        color: context.primaryText,
                        size: 21,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (onNotificationsTap != null) ...[
              const SizedBox(width: 8),
              NotificationBellButton(onTap: onNotificationsTap!),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 36),
              child: GlassCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.location_on_rounded,
                      size: 15,
                      color: context.accentColor,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        user.college,
                        style: textTheme.bodySmall?.copyWith(
                          color: context.primaryText,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Semantics(
              label: AppStrings.streakDaysLabel(streakDays),
              child: GlassCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                tintColor: context.candyFill(CandyTone.peach),
                tintOpacity: 0.94,
                borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                borderColor: context.candyBorder(CandyTone.peach),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Mascot(
                      mood: streakDays > 0
                          ? MascotMood.fire
                          : MascotMood.sleepy,
                      size: 22,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      AppStrings.streakDaysLabel(streakDays),
                      style: textTheme.bodySmall?.copyWith(
                        color: context.primaryText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
