import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/app_user.dart';
import '../models/engagement_models.dart';
import '../models/plan_type.dart';
import '../models/story.dart';
import '../models/student.dart';
import '../services/block_service.dart';
import '../services/chat_service.dart';
import '../services/engagement_service.dart';
import '../services/match_service.dart';
import '../services/social_service.dart';
import '../services/story_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/avatar_badge.dart';
import '../widgets/design/design_system.dart';
import '../widgets/gradient_button.dart';
import '../widgets/responsive_center.dart';
import '../widgets/verified_action_guard.dart';
import 'chat_screen.dart';
import 'social_connections_screen.dart';
import 'story_viewer_screen.dart';

/// Polished other-student profile page showing bio, real counts, mutuals,
/// Follows-you indicator, Follow/Request controls, Report, and Block.
class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({
    super.key,
    required this.userId,
    required this.currentUser,
    this.socialService,
    this.blockService,
    this.matchService,
    this.chatService,
    this.storyService,
  });

  final String userId;
  final AppUser currentUser;
  final SocialService? socialService;
  final BlockService? blockService;
  final MatchService? matchService;
  final ChatService? chatService;
  final StoryService? storyService;

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  late final SocialService _socialService;
  late final BlockService _blockService;
  late final MatchService _matchService;
  late final ChatService _chatService;
  late final StoryService _storyService;
  final _engagementService = const EngagementService();

  PublicProfileData? _profile;
  List<CampusStory> _stories = const [];
  UserAuraKudos? _auraKudos;
  bool _loading = true;
  bool _busyFollow = false;
  bool _busyBuddy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _socialService = widget.socialService ?? const SocialService();
    _blockService = widget.blockService ?? const BlockService();
    _matchService = widget.matchService ?? const MatchService();
    _chatService = widget.chatService ?? const ChatService();
    _storyService = widget.storyService ?? const StoryService();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _socialService.getPublicProfile(widget.userId);
      final stories = data != null
          ? await _storyService
                .getUserStories(widget.userId, currentUserId: widget.currentUser.id)
                .catchError((_) => const <CampusStory>[])
          : const <CampusStory>[];
      final auraKudos = data != null
          ? await _engagementService
                .getUserAuraAndKudos(widget.userId)
                .then<UserAuraKudos?>((v) => v, onError: (_) => null)
          : null;
      if (!mounted) return;
      setState(() {
        _profile = data;
        _stories = stories;
        _auraKudos = auraKudos;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: AppStrings.genericRetryError,
        );
      });
    }
  }

  Future<void> _openSendKudosDialog() async {
    final profile = _profile;
    if (profile == null) return;
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    var selectedType = KudosType.greatCompany;
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: context.surfaceColor,
          title: Text('Send kudos to ${profile.name}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: KudosType.values.map((t) {
                    return ChoiceChip(
                      label: Text('${t.emoji} ${t.label}'),
                      selected: selectedType == t,
                      onSelected: (_) => setDialogState(() => selectedType = t),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  maxLength: 160,
                  decoration: const InputDecoration(
                    labelText: 'Short note (optional)',
                    hintText: 'Appreciate the help today!',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Send kudos'),
            ),
          ],
        ),
      ),
    );
    final note = noteCtrl.text.trim();
    noteCtrl.dispose();
    if (ok != true) return;
    try {
      await _engagementService.sendKudos(
        receiverId: profile.id,
        type: selectedType,
        note: note,
      );
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Sent ${selectedType.emoji} ${selectedType.label} kudos to ${profile.name}!',
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(e),
        isError: true,
      );
    }
  }

  Student _toStudent(PublicProfileData p) {
    return Student(
      id: p.id,
      name: p.name,
      college: p.college,
      year: p.year,
      gender: 'Other',
      bio: p.bio,
      emojiAvatar: p.emojiAvatar,
      avatarUrl: p.avatarUrl,
      planType: PlanType.chill,
      isVerified: p.isVerified,
      mutualInterests: p.interests,
    );
  }

  Future<void> _toggleFollow() async {
    final profile = _profile;
    if (profile == null || _busyFollow) return;
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    if (profile.myFollowState == FollowState.self) return;

    HapticFeedback.selectionClick();
    setState(() => _busyFollow = true);
    try {
      if (profile.myFollowState == FollowState.none) {
        final next = await _socialService.followUser(profile.id);
        if (!mounted) return;
        showAppSnackBar(
          context,
          next == FollowState.following
              ? 'Now following ${profile.name}'
              : 'Follow request sent to ${profile.name}',
        );
      } else if (profile.myFollowState == FollowState.requested) {
        await _socialService.cancelFollowRequest(profile.id);
        if (!mounted) return;
        showAppSnackBar(context, 'Follow request cancelled');
      } else {
        await _socialService.unfollowUser(profile.id);
        if (!mounted) return;
        showAppSnackBar(context, 'Unfollowed ${profile.name}');
      }
      await _load();
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(error),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _busyFollow = false);
      }
    }
  }

  Future<void> _handleMessageOrBuddy() async {
    final profile = _profile;
    if (profile == null || _busyBuddy) return;
    if (!ensureVerifiedAction(context, widget.currentUser)) return;

    setState(() => _busyBuddy = true);
    try {
      final student = _toStudent(profile);
      if (profile.isBuddy) {
        final conv = await _chatService.startConversationWith(student);
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                ChatScreen(conversation: conv, chatService: _chatService),
          ),
        );
      } else {
        await _matchService.sendBuddyRequest(profile.id);
        if (!mounted) return;
        showAppSnackBar(context, AppStrings.buddyRequestSentToast(profile.name));
      }
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: AppStrings.buddyRequestError,
        ),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _busyBuddy = false);
      }
    }
  }

  Future<void> _reportUser() async {
    final profile = _profile;
    if (profile == null) return;
    final reasonController = TextEditingController();
    final submitted = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
        ),
        title: Text('Report ${profile.name}'),
        content: TextField(
          controller: reasonController,
          maxLength: 200,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Tell us why you are reporting this account...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text(AppStrings.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              final text = reasonController.text.trim();
              if (text.length < 3) return;
              Navigator.of(dialogCtx).pop(text);
            },
            child: const Text(AppStrings.reportMenuItem),
          ),
        ],
      ),
    );
    reasonController.dispose();
    if (submitted == null || !mounted) return;
    try {
      await _socialService.reportUser(profile.id, submitted);
      if (!mounted) return;
      showAppSnackBar(context, AppStrings.reportStudentToast(profile.name));
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(error),
        isError: true,
      );
    }
  }

  Future<void> _blockUser() async {
    final profile = _profile;
    if (profile == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
        ),
        title: Text(AppStrings.blockStudentTitle(profile.name)),
        content: const Text(AppStrings.blockStudentBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text(AppStrings.blockMenuItem),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _blockService.blockUser(_toStudent(profile));
      if (!mounted) return;
      showAppSnackBar(context, AppStrings.studentBlockedToast(profile.name));
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: AppStrings.blockError,
        ),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final profile = _profile;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          profile?.handle != null ? '@${profile!.handle}' : 'Student Profile',
        ),
        backgroundColor: context.bgColor,
        elevation: 0,
        actions: [
          if (profile != null && profile.myFollowState != FollowState.self)
            PopupMenuButton<String>(
              onSelected: (val) {
                if (val == 'report') _reportUser();
                if (val == 'block') _blockUser();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'report',
                  child: Text(AppStrings.reportMenuItem),
                ),
                PopupMenuItem(
                  value: 'block',
                  child: Text(AppStrings.blockMenuItem),
                ),
              ],
            ),
        ],
      ),
      body: AuroraBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      InkButton(
                        label: AppStrings.retry,
                        expand: false,
                        onPressed: _load,
                      ),
                    ],
                  ),
                ),
              )
            : profile == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: GlassCard(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'This profile is unavailable.',
                      style: textTheme.bodyLarge,
                    ),
                  ),
                ),
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  child: ResponsiveCenter(
                    maxWidth: 640,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GlassCard(
                          padding: const EdgeInsets.all(20),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusBento,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AvatarBadge(
                                    emoji: profile.emojiAvatar,
                                    avatarUrl: profile.avatarUrl,
                                    size: 72,
                                    emojiSize: 34,
                                    showGradientRing: true,
                                    ringPadding: 3,
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                profile.name,
                                                style: textTheme.headlineMedium,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (profile.isVerified) ...[
                                              const SizedBox(width: 5),
                                              Icon(
                                                Icons.verified_rounded,
                                                color: context.accentColor,
                                                size: 18,
                                              ),
                                            ],
                                          ],
                                        ),
                                        if (profile.handle != null) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            '@${profile.handle}',
                                            style: textTheme.bodySmall?.copyWith(
                                              color: context.accentColor,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 6),
                                        Text(
                                          [
                                            profile.college,
                                            if (profile.branch != null &&
                                                profile.branch!.isNotEmpty)
                                              profile.branch!,
                                            AppStrings.formatAcademicYear(
                                              profile.year,
                                            ),
                                          ].join(' • '),
                                          style: textTheme.bodySmall,
                                        ),
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: [
                                            if (profile.followsMe)
                                              _TagPill(
                                                label: 'Follows you',
                                                bg: context.chipTintBg,
                                                fg: context.chipTintFg,
                                              ),
                                            if (profile.isBuddy)
                                              _TagPill(
                                                label: 'Campus Buddy',
                                                bg: context.successTintBg,
                                                fg: AppColors.success,
                                              ),
                                            _TagPill(
                                              label: _auraKudos != null
                                                  ? (_auraKudos!.showAuraNumber &&
                                                            _auraKudos!.totalAura != null
                                                        ? '${_auraKudos!.titleEmoji} ${_auraKudos!.campusTitle} • ${_auraKudos!.totalAura} Aura'
                                                        : '${_auraKudos!.titleEmoji} ${_auraKudos!.campusTitle}')
                                                  : profile.auraTitlePlaceholder,
                                              bg: context.mutedSurface,
                                              fg: context.secondaryText,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (profile.bio.trim().isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Text(
                                  profile.bio,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: context.primaryText,
                                  ),
                                ),
                              ],
                              if (profile.interests.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: profile.interests
                                      .map(
                                        (tag) => _TagPill(
                                          label: tag,
                                          bg: context.chipTintBg,
                                          fg: context.chipTintFg,
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ],
                          ),
                        ).animate().fadeIn(duration: 240.ms),
                        const SizedBox(height: 14),
                        GlassCard(
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 12,
                          ),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusBento,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => SocialConnectionsScreen(
                                        targetUserId: profile.id,
                                        targetUserName: profile.name,
                                        currentUser: widget.currentUser,
                                        initialTab: 0,
                                        socialService: _socialService,
                                        blockService: _blockService,
                                      ),
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          '${profile.followersCount}',
                                          style: textTheme.titleLarge,
                                        ),
                                        Text(
                                          'Followers',
                                          style: textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(
                                height: 32,
                                child: VerticalDivider(width: 1),
                              ),
                              Expanded(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => SocialConnectionsScreen(
                                        targetUserId: profile.id,
                                        targetUserName: profile.name,
                                        currentUser: widget.currentUser,
                                        initialTab: 1,
                                        socialService: _socialService,
                                        blockService: _blockService,
                                      ),
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          '${profile.followingCount}',
                                          style: textTheme.titleLarge,
                                        ),
                                        Text(
                                          'Following',
                                          style: textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (profile.mutualFollowers.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          BentoTile(
                            tone: CandyTone.lavender,
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                AvatarStack(
                                  emojis: profile.mutualFollowers
                                      .map((m) => m.emojiAvatar)
                                      .toList(),
                                  maxVisible: 3,
                                  avatarSize: 28,
                                  overlapStep: 18,
                                  ringColor: context.surfaceColor,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Mutual connections: ${profile.mutualFollowers.map((m) => m.name).join(', ')}',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: context.primaryText,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        GlassCard(
                          padding: const EdgeInsets.all(14),
                          onTap: _stories.isEmpty
                              ? null
                              : () async {
                                  final group = StoryAuthorGroup(
                                    authorId: profile.id,
                                    authorName: profile.name,
                                    authorHandle: profile.handle,
                                    authorEmoji: profile.emojiAvatar,
                                    authorAvatarUrl: profile.avatarUrl,
                                    authorCollege: profile.college,
                                    authorVerified: profile.isVerified,
                                    isOwn: profile.id == widget.currentUser.id,
                                    stories: _stories,
                                  );
                                  await Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => StoryViewerScreen(
                                        groups: [group],
                                        initialGroupIndex: 0,
                                        currentUser: widget.currentUser,
                                        storyService: _storyService,
                                        blockService: _blockService,
                                        chatService: _chatService,
                                      ),
                                    ),
                                  );
                                  if (mounted) _load();
                                },
                          child: Row(
                            children: [
                              const Text('📸', style: TextStyle(fontSize: 18)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _stories.isEmpty
                                      ? 'No active stories right now'
                                      : '${_stories.length} active 24h ${_stories.length == 1 ? 'story' : 'stories'} • Tap to view',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: _stories.isEmpty
                                        ? context.secondaryText
                                        : context.primaryText,
                                    fontWeight: _stories.isEmpty
                                        ? FontWeight.w500
                                        : FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (_stories.isNotEmpty)
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: context.secondaryText,
                                  size: 18,
                                ),
                            ],
                          ),
                        ),
                        if (profile.myFollowState != FollowState.self) ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _openSendKudosDialog,
                            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                            label: Text('Send kudos to ${profile.name}'),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: GradientButton(
                                  label: switch (profile.myFollowState) {
                                    FollowState.following => 'Following',
                                    FollowState.requested => 'Requested',
                                    _ => 'Follow',
                                  },
                                  isLoading: _busyFollow,
                                  onPressed: _toggleFollow,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(50),
                                  ),
                                  onPressed: _busyBuddy
                                      ? null
                                      : _handleMessageOrBuddy,
                                  icon: Icon(
                                    profile.isBuddy
                                        ? Icons.chat_bubble_outline_rounded
                                        : Icons.person_add_alt_1_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    profile.isBuddy ? 'Message' : 'Add Buddy',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
          fontSize: 11.5,
        ),
      ),
    );
  }
}
