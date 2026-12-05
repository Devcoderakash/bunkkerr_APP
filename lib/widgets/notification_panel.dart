import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../screens/chat_screen.dart';
import '../screens/connections_screen.dart';
import '../screens/safety_hub_screen.dart';
import '../screens/social_connections_screen.dart';
import '../services/chat_service.dart';
import '../services/notification_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import 'avatar_badge.dart';
import 'glass_container.dart';

/// Frosted-glass Bell icon button with live unread indicator dot.
class NotificationBellButton extends StatelessWidget {
  const NotificationBellButton({
    super.key,
    required this.onTap,
    this.size = 42,
  });

  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final service = NotificationService.instance;

    return ValueListenableBuilder<List<AppNotification>>(
      valueListenable: service.notifications,
      builder: (context, items, _) {
        final hasUnread = items.any((n) => !n.isRead);
        return Semantics(
          button: true,
          label: AppStrings.notificationsTitle,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: onTap,
              child: GlassContainer(
                blurSigma: 12,
                tintOpacity: 0.85,
                borderRadius: BorderRadius.circular(999),
                borderColor: hasUnread
                    ? context.accentColor.withValues(alpha: 0.45)
                    : context.borderColor,
                child: SizedBox(
                  width: size,
                  height: size,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        hasUnread
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_none_rounded,
                        color: hasUnread
                            ? context.accentColor
                            : context.primaryText,
                        size: 21,
                      ),
                      if (hasUnread)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              gradient: context.isDark
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFFE4FF66),
                                        AppColors.accentLime,
                                      ],
                                    )
                                  : AppColors.accentGradient,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: context.surfaceColor,
                                width: 1.5,
                              ),
                            ),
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
    );
  }
}

/// Floating glassmorphic Notification Bar shown near the top when new updates arrive.
class FloatingNotificationBar extends StatelessWidget {
  const FloatingNotificationBar({super.key, required this.onNotificationTap});

  final ValueChanged<AppNotification> onNotificationTap;

  @override
  Widget build(BuildContext context) {
    final service = NotificationService.instance;

    return ValueListenableBuilder<AppNotification?>(
      valueListenable: service.activeBanner,
      builder: (context, banner, _) {
        return IgnorePointer(
          ignoring: banner == null,
          child: SafeArea(
            bottom: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) => SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, -0.35),
                    end: Offset.zero,
                  ).animate(anim),
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: banner == null
                    ? const SizedBox.shrink()
                    : Padding(
                        key: ValueKey<String>(banner.id),
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: Dismissible(
                            key: ValueKey<String>('dismiss_${banner.id}'),
                            direction: DismissDirection.up,
                            onDismissed: (_) => service.dismissBanner(),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusLarge,
                                ),
                                onTap: () {
                                  service.markRead(banner.id);
                                  service.dismissBanner();
                                  onNotificationTap(banner);
                                },
                                child: GlassContainer(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                  blurSigma: 20,
                                  tintOpacity: 0.90,
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusLarge,
                                  ),
                                  borderColor: context.accentColor.withValues(
                                    alpha: 0.36,
                                  ),
                                  child: Row(
                                    children: [
                                      _NotificationLeading(
                                        notification: banner,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              banner.title,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleSmall
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 1),
                                            Text(
                                              banner.body,
                                              style: Theme.of(
                                                context,
                                              ).textTheme.bodySmall,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        constraints: const BoxConstraints(
                                          minWidth: 48,
                                          minHeight: 48,
                                        ),
                                        tooltip: AppStrings.cancel,
                                        onPressed: service.dismissBanner,
                                        icon: Icon(
                                          Icons.close_rounded,
                                          size: 20,
                                          color: context.secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Opens the frosted-glass Notification Panel modal bottom sheet.
Future<void> showNotificationPanel(
  BuildContext context, {
  AppUser? currentUser,
  VoidCallback? onOpenChatsTab,
  VoidCallback? onOpenEventsTab,
}) async {
  final service = NotificationService.instance;
  unawaited(service.refresh());
  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 48, 12, 12),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.78,
            maxWidth: 600,
          ),
          child: GlassContainer(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            blurSigma: 24,
            tintOpacity: 0.93,
            borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
            child: ValueListenableBuilder<List<AppNotification>>(
              valueListenable: service.notifications,
              builder: (context, items, _) {
                final textTheme = Theme.of(context).textTheme;
                final unread = items.where((n) => !n.isRead).length;

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: context.borderColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Icon(
                                Icons.notifications_rounded,
                                color: context.accentColor,
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  AppStrings.notificationsTitle,
                                  style: textTheme.titleLarge,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (unread > 0) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.inkBg,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '$unread new',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: context.onInkFg,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (unread > 0)
                          TextButton(
                            onPressed: service.markAllRead,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              minimumSize: const Size(48, 48),
                            ),
                            child: const Text(AppStrings.markAllReadButton),
                          ),
                        if (items.isNotEmpty)
                          IconButton(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            tooltip: AppStrings.clearNotificationsButton,
                            onPressed: service.clearAll,
                            icon: Icon(
                              Icons.done_all_rounded,
                              size: 20,
                              color: context.secondaryText,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 34),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: context.chipTintBg,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.notifications_paused_rounded,
                                color: context.chipTintFg,
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              AppStrings.noNotificationsTitle,
                              style: textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppStrings.noNotificationsSubtitle,
                              style: textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: items.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final n = items[index];
                            return _NotificationTile(
                              notification: n,
                              onTap: () async {
                                service.markRead(n.id);
                                Navigator.of(sheetContext).pop();
                                await handleNotificationNavigation(
                                  context,
                                  n,
                                  currentUser: currentUser,
                                  onOpenChatsTab: onOpenChatsTab,
                                  onOpenEventsTab: onOpenEventsTab,
                                );
                              },
                            ).animate().fadeIn(
                              delay: (index * 30).ms,
                              duration: 220.ms,
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      );
    },
  );
}

/// Shared deep-link handler when user taps either the Notification Bar or a Panel item.
Future<void> handleNotificationNavigation(
  BuildContext context,
  AppNotification notification, {
  AppUser? currentUser,
  VoidCallback? onOpenChatsTab,
  VoidCallback? onOpenEventsTab,
}) async {
  switch (notification.type) {
    case AppNotificationType.chat:
      final convId = notification.conversationId;
      if (convId != null) {
        final chatService = const ChatService();
        final convs = await chatService.getConversations();
        final index = convs.indexWhere((c) => c.id == convId);
        if (index != -1 && context.mounted) {
          await chatService.markAsRead(convId);
          if (!context.mounted) return;
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ChatScreen(
                conversation: convs[index],
                chatService: chatService,
              ),
            ),
          );
          return;
        }
      }
      onOpenChatsTab?.call();
      return;
    case AppNotificationType.buddyRequest:
    case AppNotificationType.buddyAccepted:
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ConnectionsScreen(currentUser: currentUser),
        ),
      );
      return;
    case AppNotificationType.followRequest:
      if (currentUser == null) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SocialConnectionsScreen(
            targetUserId: currentUser.id,
            targetUserName: currentUser.name,
            currentUser: currentUser,
            initialTab: 2,
          ),
        ),
      );
      return;
    case AppNotificationType.event:
      onOpenEventsTab?.call();
      return;
    case AppNotificationType.quest:
      return;
    case AppNotificationType.safeWalkAlert:
      if (currentUser == null) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SafetyHubScreen(currentUser: currentUser, initialTab: 0),
        ),
      );
      return;
    case AppNotificationType.sosAlert:
      if (currentUser == null) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SafetyHubScreen(currentUser: currentUser, initialTab: 1),
        ),
      );
      return;
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: notification.isRead
                ? context.mutedSurface.withValues(alpha: 0.78)
                : context.surfaceColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            border: Border.all(
              color: notification.isRead
                  ? context.borderColor.withValues(alpha: 0.7)
                  : context.accentColor.withValues(alpha: 0.30),
            ),
          ),
          child: Row(
            children: [
              _NotificationLeading(notification: notification),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: notification.isRead
                                  ? FontWeight.w500
                                  : FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _relativeTime(notification.createdAt),
                          style: textTheme.bodySmall?.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      notification.body,
                      style: textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (!notification.isRead) ...[
                const SizedBox(width: 8),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: context.accentColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationLeading extends StatelessWidget {
  const _NotificationLeading({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    if (notification.avatarEmoji != null || notification.avatarUrl != null) {
      return AvatarBadge(
        emoji: notification.avatarEmoji ?? '😎',
        avatarUrl: notification.avatarUrl,
        size: 42,
        emojiSize: 20,
      );
    }

    final (icon, bg, fg) = switch (notification.type) {
      AppNotificationType.chat => (
        Icons.chat_bubble_rounded,
        context.chipTintBg,
        context.chipTintFg,
      ),
      AppNotificationType.buddyRequest => (
        Icons.person_add_alt_1_rounded,
        context.chipTintBg,
        context.chipTintFg,
      ),
      AppNotificationType.followRequest => (
        Icons.person_add_rounded,
        context.chipTintBg,
        context.chipTintFg,
      ),
      AppNotificationType.buddyAccepted => (
        Icons.handshake_rounded,
        context.successTintBg,
        AppColors.success,
      ),
      AppNotificationType.event => (
        Icons.celebration_rounded,
        context.peachTintBg,
        AppColors.accentPeach,
      ),
      AppNotificationType.quest => (
        Icons.local_fire_department_rounded,
        context.peachTintBg,
        AppColors.accentPeach,
      ),
      AppNotificationType.safeWalkAlert => (
        Icons.directions_walk_rounded,
        context.peachTintBg,
        AppColors.accentPeach,
      ),
      AppNotificationType.sosAlert => (
        Icons.sos_rounded,
        context.errorTintBg,
        AppColors.error,
      ),
    };

    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: fg, size: 20),
    );
  }
}
