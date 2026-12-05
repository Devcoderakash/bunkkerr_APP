import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/app_user.dart';
import '../models/engagement_models.dart';
import '../models/story.dart';
import '../services/auth_service.dart';
import '../services/block_service.dart';
import '../services/campus_feed_service.dart';
import '../services/engagement_service.dart';
import '../services/event_service.dart';
import '../services/match_service.dart';
import '../services/plan_service.dart';
import '../services/profile_service.dart';
import '../services/social_service.dart';
import '../services/story_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/avatar_badge.dart';
import '../widgets/design/design_system.dart';
import '../widgets/glass_container.dart';
import '../widgets/notification_panel.dart';
import '../widgets/responsive_center.dart';
import '../widgets/safety_tips_sheet.dart';
import 'become_mentor_screen.dart';
import 'blocked_users_screen.dart';
import 'choose_handle_screen.dart';
import 'college_details_screen.dart';
import 'connections_screen.dart';
import 'create_story_screen.dart';
import 'edit_profile_screen.dart';
import 'engagement_hub_screen.dart';
import 'invite_friends_screen.dart';
import 'login_screen.dart';
import 'notification_settings_screen.dart';
import 'safety_hub_screen.dart';
import 'social_connections_screen.dart';
import 'story_viewer_screen.dart';
import 'verification_status_screen.dart';
import 'weekly_recap_screen.dart';

/// Light Gen Z Profile screen in pure English with top aura, stats, safety card, and settings.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.user,
    this.userNotifier,
    this.profileService,
    this.authService,
    this.blockService,
  }) : assert(user != null || userNotifier != null);

  final AppUser? user;
  final ValueNotifier<AppUser>? userNotifier;
  final ProfileService? profileService;
  final AuthService? authService;
  final BlockService? blockService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileService _profileService;
  late final AuthService _authService;
  late final BlockService _blockService;
  final _matchService = const MatchService();
  final _planService = const PlanService();
  final _eventService = const EventService();
  final _campusFeedService = const CampusFeedService();
  final _socialService = const SocialService();
  final _storyService = const StoryService();
  final _engagementService = const EngagementService();

  late AppUser _user;
  int _eventsCount = 0;
  int _followersCount = 0;
  int _followingCount = 0;
  int _pendingFollowRequests = 0;
  List<CampusStory> _ownStories = const [];
  AuraSummary? _auraSummary;
  bool _updatingApproval = false;
  bool _isLoggingOut = false;

  bool get _isFemale => _user.gender?.toLowerCase() == 'female';

  String? get _handle {
    final h = _user.handle?.trim() ?? '';
    return h.isNotEmpty ? '@$h' : null;
  }

  @override
  void initState() {
    super.initState();
    _profileService = widget.profileService ?? const ProfileService();
    _authService = widget.authService ?? const AuthService();
    _blockService = widget.blockService ?? const BlockService();
    _user = widget.userNotifier?.value ?? widget.user!;
    widget.userNotifier?.addListener(_onUserNotifierChanged);
    _matchService.changes.addListener(_onStatsChanged);
    _eventService.changes.addListener(_onEventsChanged);
    _campusFeedService.changes.addListener(_onStatsChanged);
    _blockService.changes.addListener(_onStatsChanged);
    _socialService.changes.addListener(_refreshSocialStats);
    _storyService.changes.addListener(_refreshSocialStats);
    _syncSavedProfile();
  }

  @override
  void dispose() {
    widget.userNotifier?.removeListener(_onUserNotifierChanged);
    _matchService.changes.removeListener(_onStatsChanged);
    _eventService.changes.removeListener(_onEventsChanged);
    _campusFeedService.changes.removeListener(_onStatsChanged);
    _blockService.changes.removeListener(_onStatsChanged);
    _socialService.changes.removeListener(_refreshSocialStats);
    _storyService.changes.removeListener(_refreshSocialStats);
    super.dispose();
  }

  void _onStatsChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _onEventsChanged() async {
    try {
      final events = await _eventService.getEvents();
      if (!mounted) return;
      setState(() {
        _eventsCount = events.where((e) => e.isRegistered).length;
      });
    } catch (_) {
      // Keep cached count if refresh fails.
    }
  }

  void _onUserNotifierChanged() {
    final notifier = widget.userNotifier;
    if (notifier == null || !mounted) return;
    setState(() => _user = notifier.value);
  }

  Future<void> _refreshSocialStats() async {
    try {
      final results = await Future.wait([
        _socialService.getPublicProfile(_user.id),
        _socialService.getIncomingFollowRequests().catchError(
          (_) => const <SocialUserSummary>[],
        ),
        _storyService
            .getUserStories(_user.id, currentUserId: _user.id)
            .catchError((_) => const <CampusStory>[]),
        _engagementService.getMyAuraSummary().catchError(
          (_) => const AuraSummary(
            totalAura: 0,
            weeklyAura: 0,
            showAuraNumber: true,
            campusTitle: 'Backbencher',
            titleEmoji: '🎒',
            titleSubtitle: '',
          ),
        ),
      ]);
      if (!mounted) return;
      final publicData = results[0] as PublicProfileData?;
      final incoming = results[1] as List<SocialUserSummary>;
      final ownStories = results[2] as List<CampusStory>;
      final auraSummary = results[3] as AuraSummary;
      setState(() {
        if (publicData != null) {
          _followersCount = publicData.followersCount;
          _followingCount = publicData.followingCount;
        }
        _pendingFollowRequests = incoming.length;
        _ownStories = ownStories;
        _auraSummary = auraSummary;
      });
    } catch (_) {
      // Keep previous counts if transient error occurs.
    }
  }

  Future<void> _syncSavedProfile() async {
    try {
      final loaded = await _profileService.getProfile(_user);
      final events = await _eventService.getEvents();
      await Future.wait([
        _blockService.getBlockedUsers(),
        _planService.getTodayPlan().catchError((_) => null),
        _campusFeedService.getTodayQuest().catchError(
          (_) => const DailyQuest(
            id: 'q-hi',
            title: 'Say hi to 1 new person',
            subtitle: '+1 day streak',
            emoji: '⚡',
          ),
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _user = loaded;
        _eventsCount = events.where((e) => e.isRegistered).length;
      });
      widget.userNotifier?.value = loaded;
      await _refreshSocialStats();
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppStrings.profileSyncError,
        isError: true,
        onRetry: _syncSavedProfile,
      );
    }
  }

  Future<void> _openEditProfile() async {
    final updated = await Navigator.of(context).push<AppUser>(
      MaterialPageRoute<AppUser>(
        builder: (_) =>
            EditProfileScreen(user: _user, profileService: _profileService),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _user = updated);
      widget.userNotifier?.value = updated;
    }
  }

  Future<void> _openChangeHandle() async {
    final updated = await Navigator.of(context).push<AppUser>(
      MaterialPageRoute<AppUser>(
        builder: (_) => ChooseHandleScreen(
          user: _user,
          isEditing: true,
          socialService: _socialService,
        ),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _user = updated);
      widget.userNotifier?.value = updated;
    }
  }

  Future<void> _toggleFollowApproval(bool value) async {
    if (_updatingApproval) return;
    setState(() => _updatingApproval = true);
    try {
      final saved = await _socialService.setFollowApproval(value);
      if (!mounted) return;
      final updated = _user.copyWith(requireFollowApproval: saved);
      setState(() {
        _user = updated;
        _updatingApproval = false;
      });
      widget.userNotifier?.value = updated;
      showAppSnackBar(
        context,
        saved
            ? 'Follow requests now require your approval'
            : 'Valid follow requests will be auto-accepted',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _updatingApproval = false);
      showAppSnackBar(
        context,
        AppStrings.profileUpdateError,
        isError: true,
      );
    }
  }

  void _showAccountInfoSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(14),
        child: GlassCard(
          enableBlur: true,
          blurSigma: 20,
          borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Account information',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                _AccountInfoItem(label: 'Full name', value: _user.name),
                _AccountInfoItem(
                  label: 'Bunkkerrs ID',
                  value: _handle ?? 'Not set yet',
                ),
                _AccountInfoItem(label: 'Email', value: _user.email),
                _AccountInfoItem(label: 'College', value: _user.college),
                _AccountInfoItem(
                  label: 'Branch',
                  value: (_user.branch?.trim().isNotEmpty == true)
                      ? _user.branch!
                      : 'Not set',
                ),
                _AccountInfoItem(
                  label: 'Academic year',
                  value: AppStrings.formatAcademicYear(_user.year),
                ),
                _AccountInfoItem(
                  label: 'Verification status',
                  value: _user.effectiveVerificationStatus.toUpperCase(),
                ),
                _AccountInfoItem(
                  label: 'Events joined',
                  value: '$_eventsCount',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSafetyTipsSheet() {
    showSafetyTipsSheet(context, _blockService.safetyTips);
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: context.errorTintBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.logout_rounded,
                color: AppColors.error,
                size: 26,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              AppStrings.logoutTitle,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(color: context.primaryText),
            ),
            const SizedBox(height: 6),
            Text(
              AppStrings.logoutConfirmBody,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: context.secondaryText),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.primaryText,
                      side: BorderSide(color: context.borderColor),
                    ),
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    child: const Text(AppStrings.cancel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    child: const Text(AppStrings.logoutTitle),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoggingOut = true);
    try {
      await _authService.logout();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppStrings.logoutError,
        isError: true,
        onRetry: _handleLogout,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    final totalStreak =
        _planService.streakDays + _campusFeedService.bonusStreakDays;

    final scaffold = Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: canPop,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            10,
            20,
            canPop ? 24 : AppTheme.bottomNavClearance,
          ),
          child: ResponsiveCenter(
            maxWidth: 680,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (canPop) ...[
                      IconButton(
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        tooltip: 'Back',
                        onPressed: () => Navigator.of(context).pop(_user),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      const SizedBox(width: 4),
                    ],
                    const BrandLogoBadge(
                      size: 28,
                      borderRadius: 9,
                      glowOpacity: 0.22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppStrings.brandHandle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.headlineLarge?.copyWith(
                          fontSize: 22,
                          letterSpacing: -0.6,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    NotificationBellButton(
                      onTap: () =>
                          showNotificationPanel(context, currentUser: _user),
                      size: 48,
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      onPressed: _isLoggingOut ? null : _openEditProfile,
                      tooltip: AppStrings.editProfileButton,
                      icon: Icon(
                        Icons.settings_outlined,
                        color: context.primaryText,
                        size: 24,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      button: true,
                      label: '${_user.name} avatar',
                      child: Material(
                        color: Colors.transparent,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _isLoggingOut ? null : _openEditProfile,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              AvatarBadge(
                                emoji: _user.emojiAvatar,
                                avatarUrl: _user.avatarUrl,
                                size: 74,
                                emojiSize: 35,
                                backgroundColor: context.surfaceColor,
                                showGradientRing: true,
                                ringPadding: 3,
                              ),
                              Positioned(
                                right: 4,
                                bottom: 4,
                                child: Container(
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: AppColors.success,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: context.surfaceColor,
                                      width: 2.5,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  _user.name,
                                  style: textTheme.headlineMedium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (_user.isVerified) ...[
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.verified_rounded,
                                  color: context.accentColor,
                                  size: 16,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              _handle ?? 'ID not set',
                              if (_user.branch != null &&
                                  _user.branch!.trim().isNotEmpty)
                                _user.branch!,
                              AppStrings.formatAcademicYear(_user.year),
                            ].join(' • '),
                            style: textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              Icon(
                                Icons.location_on_rounded,
                                size: 14,
                                color: context.accentColor,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  _user.college,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: context.primaryText,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _user.bio.trim().isEmpty
                                ? AppStrings.defaultBioTagline
                                : _user.bio,
                            style: textTheme.bodySmall?.copyWith(
                              color: _user.bio.trim().isEmpty
                                  ? context.secondaryText
                                  : context.primaryText,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ).animate().fadeIn(duration: 280.ms),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Semantics(
                      button: true,
                      label: AppStrings.editProfileButton,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Material(
                          color: context.surfaceColor,
                          borderRadius: BorderRadius.circular(999),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: _isLoggingOut ? null : _openEditProfile,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: context.borderColor),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 11,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.edit_outlined,
                                    size: 15,
                                    color: context.accentColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    AppStrings.editProfileButton,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: context.primaryText,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => EngagementHubScreen(
                              currentUser: _user,
                              engagementService: _engagementService,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: context.chipTintBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _auraSummary == null
                              ? '🎒 Backbencher'
                              : _auraSummary!.showAuraNumber
                              ? '${_auraSummary!.titleEmoji} ${_auraSummary!.campusTitle} • ${_auraSummary!.totalAura} Aura'
                              : '${_auraSummary!.titleEmoji} ${_auraSummary!.campusTitle}',
                          style: textTheme.bodySmall?.copyWith(
                            color: context.chipTintFg,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  onTap: () async {
                    if (_ownStories.isEmpty) {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CreateStoryScreen(
                            currentUser: _user,
                            storyService: _storyService,
                          ),
                        ),
                      );
                    } else {
                      final group = StoryAuthorGroup(
                        authorId: _user.id,
                        authorName: _user.name,
                        authorHandle: _user.handle,
                        authorEmoji: _user.emojiAvatar,
                        authorAvatarUrl: _user.avatarUrl,
                        authorCollege: _user.college,
                        authorVerified: _user.isApproved,
                        isOwn: true,
                        stories: _ownStories,
                      );
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => StoryViewerScreen(
                            groups: [group],
                            initialGroupIndex: 0,
                            currentUser: _user,
                            storyService: _storyService,
                            blockService: _blockService,
                          ),
                        ),
                      );
                    }
                    if (mounted) _refreshSocialStats();
                  },
                  child: Row(
                    children: [
                      const Text('📸', style: TextStyle(fontSize: 17)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _ownStories.isEmpty
                              ? 'No active 24h stories • Tap to share'
                              : '${_ownStories.length} active 24h ${_ownStories.length == 1 ? 'story' : 'stories'} • Tap to view',
                          style: textTheme.bodySmall?.copyWith(
                            color: _ownStories.isEmpty
                                ? context.secondaryText
                                : context.primaryText,
                            fontWeight: _ownStories.isEmpty
                                ? FontWeight.w500
                                : FontWeight.w700,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: context.secondaryText,
                        size: 18,
                      ),
                    ],
                  ),
                ),

                if (_user.interests.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: _user.interests
                        .map(
                          (interest) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: context.chipTintBg,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: context.borderColor.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                            ),
                            child: Text(
                              interest,
                              style: textTheme.bodySmall?.copyWith(
                                color: context.chipTintFg,
                                fontWeight: FontWeight.w600,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: BentoTile(
                        tone: CandyTone.lavender,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => SocialConnectionsScreen(
                                targetUserId: _user.id,
                                targetUserName: _user.name,
                                currentUser: _user,
                                initialTab: 0,
                                socialService: _socialService,
                                blockService: _blockService,
                              ),
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Followers',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '$_followersCount',
                              style: textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: BentoTile(
                        tone: CandyTone.sky,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => SocialConnectionsScreen(
                                targetUserId: _user.id,
                                targetUserName: _user.name,
                                currentUser: _user,
                                initialTab: 1,
                                socialService: _socialService,
                                blockService: _blockService,
                              ),
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Following',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '$_followingCount',
                              style: textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                GlassCard(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 8,
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusBento),
                  borderColor: context.borderColor,
                  child: Row(
                    children: [
                      _ProfileStatCell(
                        icon: Icons.groups_rounded,
                        iconColor: context.candyAccent(CandyTone.lavender),
                        value: '${_matchService.requestedCount}',
                        label: AppStrings.connectionsStat,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ConnectionsScreen(
                                currentUser: _user,
                                matchService: _matchService,
                                blockService: _blockService,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(
                        height: 32,
                        child: VerticalDivider(width: 1),
                      ),
                      _ProfileStatCell(
                        icon: Icons.calendar_today_rounded,
                        iconColor: context.candyAccent(CandyTone.pink),
                        value: '$_eventsCount',
                        label: AppStrings.eventsJoinedStat,
                      ),
                      const SizedBox(
                        height: 32,
                        child: VerticalDivider(width: 1),
                      ),
                      _ProfileStatCell(
                        icon: Icons.local_fire_department_rounded,
                        iconColor: context.candyAccent(CandyTone.peach),
                        value: '$totalStreak',
                        label: AppStrings.dayStreakStat,
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 50.ms, duration: 280.ms),
                const SizedBox(height: 16),

                BentoTile(
                  tone: CandyTone.mint,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      const Blob3D(
                        emoji: '🛡️',
                        tone: CandyTone.mint,
                        size: 44,
                        borderRadius: 15,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.staySafeTitle,
                              style: textTheme.titleMedium?.copyWith(
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              AppStrings.staySafeSubtitle,
                              style: textTheme.bodySmall?.copyWith(
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkButton(
                        label: AppStrings.viewTipsButton,
                        height: 48,
                        expand: false,
                        trailingIcon: Icons.arrow_forward_rounded,
                        onPressed: _showSafetyTipsSheet,
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 90.ms, duration: 280.ms),
                const SizedBox(height: 16),

                GlassContainer(
                  blurSigma: 16,
                  tintOpacity: 0.84,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                  child: Column(
                    children: [
                      _MenuRow(
                        icon: Icons.manage_accounts_rounded,
                        title: AppStrings.editProfileRowTitle,
                        subtitle: AppStrings.editProfileRowSubtitle,
                        onTap: _isLoggingOut ? null : _openEditProfile,
                      ),
                      const Divider(height: 1, indent: 68, endIndent: 18),
                      _MenuRow(
                        icon: Icons.alternate_email_rounded,
                        title: 'Change Bunkkerrs ID',
                        subtitle: _handle ?? 'Claim your unique @handle',
                        onTap: _isLoggingOut ? null : _openChangeHandle,
                      ),
                      const Divider(height: 1, indent: 68, endIndent: 18),
                      _MenuRow(
                        icon: Icons.person_search_rounded,
                        title:
                            'Follow requests ($_pendingFollowRequests pending)',
                        subtitle:
                            'Manage followers, following & outgoing requests',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => SocialConnectionsScreen(
                                targetUserId: _user.id,
                                targetUserName: _user.name,
                                currentUser: _user,
                                initialTab: 2,
                                socialService: _socialService,
                                blockService: _blockService,
                              ),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 68, endIndent: 18),
                      SwitchListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        secondary: Icon(
                          Icons.lock_person_rounded,
                          color: context.accentColor,
                        ),
                        title: Text(
                          'Approve followers manually',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          'Default ON for new accounts',
                          style: textTheme.bodySmall,
                        ),
                        value: _user.requireFollowApproval,
                        onChanged: _updatingApproval
                            ? null
                            : _toggleFollowApproval,
                      ),
                      const Divider(height: 1, indent: 68, endIndent: 18),
                      _MenuRow(
                        icon: Icons.badge_outlined,
                        title: 'Account information',
                        subtitle: 'Email, college, branch & verification',
                        onTap: _showAccountInfoSheet,
                      ),
                      if (!_user.isApproved) ...[
                        const Divider(height: 1, indent: 68, endIndent: 18),
                        _MenuRow(
                          icon: Icons.verified_user_outlined,
                          title: AppStrings.verifyStudentRowTitle,
                          subtitle: _user.isPendingReview
                              ? AppStrings.verifyStudentPendingSubtitle
                              : (_user.isRejected
                                    ? AppStrings.verifyStudentRejectedSubtitle
                                    : AppStrings
                                          .verifyStudentUnverifiedSubtitle),
                          onTap: _isLoggingOut
                              ? null
                              : () {
                                  final screen =
                                      _user.isPendingReview || _user.isRejected
                                      ? VerificationStatusScreen(user: _user)
                                      : CollegeDetailsScreen(user: _user);
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => screen,
                                    ),
                                  );
                                },
                        ),
                      ],
                      const Divider(height: 1, indent: 68, endIndent: 18),
                      _MenuRow(
                        icon: Icons.school_rounded,
                        title: AppStrings.becomeMentorTitle,
                        subtitle: AppStrings.becomeMentorSubtitle,
                        onTap: _isLoggingOut
                            ? null
                            : () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        BecomeMentorScreen(currentUser: _user),
                                  ),
                                );
                              },
                      ),
                      const Divider(height: 1, indent: 68, endIndent: 18),
                      ValueListenableBuilder<int>(
                        valueListenable: _matchService.changes,
                        builder: (_, _, _) => _MenuRow(
                          icon: Icons.people_alt_rounded,
                          title:
                              '${AppStrings.connectionsTitle} (${_matchService.requestedCount})',
                          subtitle: AppStrings.connectionsRowSubtitle,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ConnectionsScreen(
                                  currentUser: _user,
                                  matchService: _matchService,
                                  blockService: _blockService,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const Divider(height: 1, indent: 68, endIndent: 18),
                      ValueListenableBuilder<int>(
                        valueListenable: _blockService.changes,
                        builder: (_, _, _) => _MenuRow(
                          icon: Icons.group_off_rounded,
                          title: AppStrings.blockedUsersRowTitle(
                            _blockService.blockedCount,
                          ),
                          subtitle: AppStrings.blockedUsersRowSubtitle,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => BlockedUsersScreen(
                                  blockService: _blockService,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const Divider(height: 1, indent: 68, endIndent: 18),
                      _MenuRow(
                        icon: Icons.auto_awesome_rounded,
                        title: 'Campus Aura, Streaks & Circle Rank',
                        subtitle: _auraSummary != null
                            ? '${_auraSummary!.campusTitle} • ${_auraSummary!.totalKudos} kudos received'
                            : 'Titles, daily vibe streaks & circle leaderboard',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => EngagementHubScreen(
                                currentUser: _user,
                                engagementService: _engagementService,
                              ),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 68, endIndent: 18),
                      _MenuRow(
                        icon: Icons.auto_graph_rounded,
                        title: 'Sunday Weekly Recap',
                        subtitle: 'Your real activity card for the past 7 days',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => WeeklyRecapScreen(
                                currentUser: _user,
                                engagementService: _engagementService,
                              ),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 68, endIndent: 18),
                      _MenuRow(
                        icon: Icons.directions_walk_rounded,
                        title: 'Safe Walk & Trusted SOS',
                        subtitle: 'Trusted buddy journey watch & emergency contacts',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => SafetyHubScreen(currentUser: _user),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 68, endIndent: 18),
                      _MenuRow(
                        icon: Icons.notifications_active_outlined,
                        title: 'Notifications & Preferences',
                        subtitle: 'Control push alerts & Aura score visibility',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => NotificationSettingsScreen(
                                engagementService: _engagementService,
                              ),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 68, endIndent: 18),
                      _MenuRow(
                        icon: Icons.share_rounded,
                        title: 'Invite campus friends',
                        subtitle: 'Share your Bunkkerrs website invite link',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  InviteFriendsScreen(currentUser: _user),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 68, endIndent: 18),
                      _MenuRow(
                        icon: Icons.shield_rounded,
                        title: AppStrings.safetyTipsRowTitle,
                        subtitle: _isFemale
                            ? AppStrings.safetyTipsSubtitleGirlsOnly
                            : AppStrings.safetyTipsSubtitleDefault,
                        onTap: _showSafetyTipsSheet,
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 130.ms, duration: 280.ms),
                const SizedBox(height: 18),

                Row(
                  children: [
                    Text(
                      AppStrings.moreSectionTitle,
                      style: textTheme.titleMedium,
                    ),
                    const Spacer(),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: _showSafetyTipsSheet,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AppStrings.needHelpLink,
                              style: textTheme.bodySmall?.copyWith(
                                color: context.accentColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: context.accentColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Semantics(
                  button: true,
                  label: AppStrings.logoutTitle,
                  child: GlassContainer(
                    blurSigma: 14,
                    tintOpacity: 0.84,
                    borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusLarge,
                        ),
                        onTap: _isLoggingOut ? null : _handleLogout,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: context.errorTintBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.logout_rounded,
                                  color: AppColors.error,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppStrings.logoutTitle,
                                      style: textTheme.titleMedium?.copyWith(
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      AppStrings.logoutSubtitle,
                                      style: textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              if (_isLoggingOut)
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.error,
                                  ),
                                )
                              else
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: context.secondaryText,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ).animate().fadeIn(delay: 170.ms, duration: 280.ms),
                const SizedBox(height: 22),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Expanded(child: Divider()),
                    Flexible(
                      flex: 6,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.send_rounded,
                                size: 13,
                                color: context.accentColor,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                AppStrings.footerCommunity,
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (!canPop) return scaffold;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(_user);
      },
      child: AuroraBackground(child: scaffold),
    );
  }
}

class _ProfileStatCell extends StatelessWidget {
  const _ProfileStatCell({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 16, color: iconColor),
                    const SizedBox(width: 6),
                    Text(
                      value,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: textTheme.bodySmall?.copyWith(fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.chipTintBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: context.chipTintFg, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 1),
                    Text(subtitle, style: textTheme.bodySmall),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: context.secondaryText),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountInfoItem extends StatelessWidget {
  const _AccountInfoItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 128,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.secondaryText,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.primaryText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
