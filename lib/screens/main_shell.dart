import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/block_service.dart';
import '../services/chat_service.dart';
import '../services/event_service.dart';
import '../services/local_alert_bridge.dart';
import '../services/notification_service.dart';
import '../services/plan_service.dart';
import '../services/profile_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/design/aurora_background.dart';
import '../widgets/design/glass_card.dart';
import '../widgets/notification_panel.dart';
import 'chats_screen.dart';
import 'events_screen.dart';
import 'plans_screen.dart';
import 'profile_screen.dart';
import 'today_plan_screen.dart';

/// Root 4-tab shell with Candy Bento + Glass floating pill dock (keyboard-hiding, 16px inset).
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.initialUser,
    this.planService,
    this.eventService,
    this.chatService,
    this.profileService,
    this.authService,
    this.blockService,
  });

  final AppUser initialUser;
  final PlanService? planService;
  final EventService? eventService;
  final ChatService? chatService;
  final ProfileService? profileService;
  final AuthService? authService;
  final BlockService? blockService;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  late final ValueNotifier<AppUser> _userNotifier;
  late final ChatService _chatService;
  late final ProfileService _profileService;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _userNotifier = ValueNotifier<AppUser>(widget.initialUser);
    _chatService = widget.chatService ?? const ChatService();
    _profileService = widget.profileService ?? const ProfileService();
    _syncUserProfile();
    LocalAlertBridge.initAndRequestPermission();
    NotificationService.instance.startRealtimeSync();
    NotificationService.instance.refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      NotificationService.instance.startRealtimeSync();
      NotificationService.instance.refresh();
    }
  }

  Future<void> _syncUserProfile() async {
    try {
      final latest = await _profileService.getProfile(_userNotifier.value);
      if (!mounted) return;
      _userNotifier.value = latest;
    } catch (_) {
      // Keep initial user state if background sync fails.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _userNotifier.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 80;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final showLabels = textScale <= 1.25;

    final pages = [
      TodayPlanScreen(
        userNotifier: _userNotifier,
        planService: widget.planService,
        onViewAllEvents: () => _selectTab(2),
        onOpenNotifications: () => showNotificationPanel(
          context,
          currentUser: _userNotifier.value,
          onOpenChatsTab: () => _selectTab(3),
          onOpenEventsTab: () => _selectTab(2),
        ),
      ),
      PlansScreen(
        userListenable: _userNotifier,
        blockService: widget.blockService,
      ),
      EventsScreen(
        userListenable: _userNotifier,
        eventService: widget.eventService,
      ),
      ChatsScreen(chatService: _chatService),
      ProfileScreen(
        userNotifier: _userNotifier,
        profileService: _profileService,
        authService: widget.authService,
        blockService: widget.blockService,
      ),
    ];

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentIndex != 0) {
          _selectTab(0);
        }
      },
      child: Scaffold(
        extendBody: true,
        body: AuroraBackground(
          child: Stack(
            children: [
              _FadeTabStack(
                currentIndex: _currentIndex,
                disableAnimations: disableAnimations,
                children: pages,
              ),
              FloatingNotificationBar(
                onNotificationTap: (notification) =>
                    handleNotificationNavigation(
                      context,
                      notification,
                      currentUser: _userNotifier.value,
                      onOpenChatsTab: () => _selectTab(3),
                      onOpenEventsTab: () => _selectTab(2),
                    ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: AnimatedSwitcher(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 180),
          child: keyboardOpen
              ? const SizedBox.shrink(key: ValueKey<String>('dock-hidden'))
              : SafeArea(
                  key: const ValueKey<String>('dock-visible'),
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      heightFactor: 1.0,
                      child: ValueListenableBuilder<int>(
                        valueListenable: _chatService.changes,
                        builder: (_, _, _) => FloatingNavDock(
                          currentIndex: _currentIndex,
                          unreadChatsCount: _chatService.totalUnreadCount,
                          showLabels: showLabels,
                          disableAnimations: disableAnimations,
                          items: const [
                            (
                              icon: Icons.home_outlined,
                              activeIcon: Icons.home_rounded,
                              label: AppStrings.navHome,
                              badgeCount: 0,
                            ),
                            (
                              icon: Icons.explore_outlined,
                              activeIcon: Icons.explore_rounded,
                              label: 'Plans',
                              badgeCount: 0,
                            ),
                            (
                              icon: Icons.celebration_outlined,
                              activeIcon: Icons.celebration_rounded,
                              label: AppStrings.navEvents,
                              badgeCount: 0,
                            ),
                            (
                              icon: Icons.chat_bubble_outline_rounded,
                              activeIcon: Icons.chat_bubble_rounded,
                              label: AppStrings.navChats,
                              badgeCount: -1,
                            ),
                            (
                              icon: Icons.person_outline_rounded,
                              activeIcon: Icons.person_rounded,
                              label: AppStrings.navProfile,
                              badgeCount: 0,
                            ),
                          ],
                          onSelectTab: _selectTab,
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _FadeTabStack extends StatefulWidget {
  const _FadeTabStack({
    required this.currentIndex,
    required this.disableAnimations,
    required this.children,
  });

  final int currentIndex;
  final bool disableAnimations;
  final List<Widget> children;

  @override
  State<_FadeTabStack> createState() => _FadeTabStackState();
}

class _FadeTabStackState extends State<_FadeTabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
    value: 1.0,
  );

  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void didUpdateWidget(covariant _FadeTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex &&
        !widget.disableAnimations) {
      _controller.forward(from: 0.72);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stack = IndexedStack(
      index: widget.currentIndex,
      children: widget.children,
    );
    if (widget.disableAnimations) {
      return stack;
    }
    return FadeTransition(opacity: _opacity, child: stack);
  }
}

/// Floating capsule bottom navigation bar in Candy Bento + Glass style.
typedef NavDockItem = ({
  IconData icon,
  IconData activeIcon,
  String label,
  int badgeCount,
});

/// Floating pill dock widget shared by [MainShell] and navigation tests.
class FloatingNavDock extends StatelessWidget {
  const FloatingNavDock({
    super.key,
    required this.currentIndex,
    required this.unreadChatsCount,
    required this.showLabels,
    required this.disableAnimations,
    required this.items,
    required this.onSelectTab,
  });

  final int currentIndex;
  final int unreadChatsCount;
  final bool showLabels;
  final bool disableAnimations;
  final List<NavDockItem> items;
  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: GlassCard(
        enableBlur: true,
        blurSigma: 24,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [
                  const Color(0xFF1B1730).withValues(alpha: 0.84),
                  const Color(0xFF131024).withValues(alpha: 0.76),
                ]
              : [
                  const Color(0xFF1B1638).withValues(alpha: 0.82),
                  const Color(0xFF120F28).withValues(alpha: 0.74),
                ],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
        borderColor: Colors.white.withValues(alpha: dark ? 0.18 : 0.26),
        borderWidth: 1.25,
        boxShadow: dark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.50),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ]
            : AppTheme.topNavShadow,
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              _FloatingNavItem(
                icon: items[i].icon,
                activeIcon: items[i].activeIcon,
                label: items[i].label,
                badgeCount: items[i].badgeCount < 0
                    ? unreadChatsCount
                    : items[i].badgeCount,
                isSelected: currentIndex == i,
                showLabel: showLabels,
                disableAnimations: disableAnimations,
                onTap: () => onSelectTab(i),
              ),
          ],
        ),
      ),
    );
  }
}

class _FloatingNavItem extends StatelessWidget {
  const _FloatingNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.showLabel,
    required this.disableAnimations,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final bool showLabel;
  final bool disableAnimations;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dark = context.isDark;
    final orbColor = context.navSelectedOrb;
    final selectedIconColor = context.navSelectedIcon;
    final inactiveColor = context.navUnselectedIcon;

    final semanticLabel = badgeCount > 0
        ? '$label ($badgeCount unread)'
        : label;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        excludeSemantics: true,
        label: semanticLabel,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedContainer(
                          duration: disableAnimations
                              ? Duration.zero
                              : const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          width: isSelected ? 46 : 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected ? orbColor : Colors.transparent,
                            gradient: (isSelected && dark)
                                ? const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFFE4FF66),
                                      AppColors.accentLime,
                                    ],
                                  )
                                : null,
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color:
                                          (dark
                                                  ? AppColors.accentLime
                                                  : Colors.white)
                                              .withValues(
                                                alpha: dark ? 0.42 : 0.28,
                                              ),
                                      blurRadius: 14,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: AnimatedScale(
                              duration: disableAnimations
                                  ? Duration.zero
                                  : const Duration(milliseconds: 200),
                              curve: Curves.easeOutBack,
                              scale: isSelected ? 1.08 : 1.0,
                              child: Icon(
                                isSelected ? activeIcon : icon,
                                size: 21,
                                color: isSelected
                                    ? selectedIconColor
                                    : inactiveColor,
                              ),
                            ),
                          ),
                        ),
                        if (badgeCount > 0)
                          Positioned(
                            right: -2,
                            top: -2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                gradient: AppColors.accentGradient,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusPill,
                                ),
                                border: Border.all(
                                  color: dark
                                      ? AppColors.darkSurface
                                      : AppColors.ink,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                badgeCount > 9 ? '9+' : '$badgeCount',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.onAccent,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  height: 1.1,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (showLabel) ...[
                      const SizedBox(height: 2),
                      Text(
                        label,
                        style: textTheme.bodySmall?.copyWith(
                          color: isSelected
                              ? context.navSelectedLabel
                              : inactiveColor,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          fontSize: 10.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
