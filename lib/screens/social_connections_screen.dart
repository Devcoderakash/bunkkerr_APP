import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/block_service.dart';
import '../services/social_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/avatar_badge.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';
import 'user_profile_screen.dart';

/// Displays real Followers, Following, Incoming Follow Requests, and Outgoing Requests.
class SocialConnectionsScreen extends StatefulWidget {
  const SocialConnectionsScreen({
    super.key,
    required this.targetUserId,
    required this.targetUserName,
    required this.currentUser,
    this.initialTab = 0,
    this.socialService,
    this.blockService,
  });

  final String targetUserId;
  final String targetUserName;
  final AppUser currentUser;
  final int initialTab;
  final SocialService? socialService;
  final BlockService? blockService;

  @override
  State<SocialConnectionsScreen> createState() =>
      _SocialConnectionsScreenState();
}

class _SocialConnectionsScreenState extends State<SocialConnectionsScreen>
    with SingleTickerProviderStateMixin {
  late final SocialService _socialService;
  late final BlockService _blockService;
  late final TabController _tabController;

  bool get _isOwnProfile => widget.targetUserId == widget.currentUser.id;

  bool _loading = true;
  String? _error;
  List<SocialUserSummary> _followers = const [];
  List<SocialUserSummary> _following = const [];
  List<SocialUserSummary> _incoming = const [];
  List<SocialUserSummary> _outgoing = const [];
  final Set<String> _busyIds = <String>{};

  @override
  void initState() {
    super.initState();
    _socialService = widget.socialService ?? const SocialService();
    _blockService = widget.blockService ?? const BlockService();
    final tabCount = _isOwnProfile ? 4 : 2;
    _tabController = TabController(
      length: tabCount,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, tabCount - 1),
    );
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final futures = <Future<List<SocialUserSummary>>>[
        _socialService.getFollowers(widget.targetUserId),
        _socialService.getFollowing(widget.targetUserId),
        if (_isOwnProfile) ...[
          _socialService.getIncomingFollowRequests(),
          _socialService.getOutgoingFollowRequests(),
        ],
      ];
      final results = await Future.wait(futures);
      if (!mounted) return;
      setState(() {
        _followers = results[0];
        _following = results[1];
        if (_isOwnProfile) {
          _incoming = results[2];
          _outgoing = results[3];
        }
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = SupabaseErrorMapper.friendlyMessage(error);
      });
    }
  }

  Future<void> _openUser(SocialUserSummary user) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => UserProfileScreen(
          userId: user.id,
          currentUser: widget.currentUser,
          socialService: _socialService,
          blockService: _blockService,
        ),
      ),
    );
    if (mounted) _loadAll();
  }

  Future<void> _runAction(String id, Future<void> Function() action) async {
    if (_busyIds.contains(id)) return;
    setState(() => _busyIds.add(id));
    try {
      await action();
      await _loadAll();
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(error),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busyIds.remove(id));
    }
  }

  Widget _buildList(
    List<SocialUserSummary> items, {
    required String emptyText,
    required Widget Function(SocialUserSummary user) trailingBuilder,
  }) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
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
                onPressed: _loadAll,
              ),
            ],
          ),
        ),
      );
    }
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🫧', style: TextStyle(fontSize: 32)),
                const SizedBox(height: 10),
                Text(
                  emptyText,
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final user = items[index];
          return ResponsiveCenter(
            maxWidth: 640,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                onTap: () => _openUser(user),
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      AvatarBadge(
                        emoji: user.emojiAvatar,
                        avatarUrl: user.avatarUrl,
                        size: 46,
                        emojiSize: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    user.name,
                                    style:
                                        Theme.of(context).textTheme.titleSmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (user.isVerified) ...[
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.verified_rounded,
                                    size: 15,
                                    color: context.accentColor,
                                  ),
                                ],
                              ],
                            ),
                            Text(
                              [
                                if (user.handle != null) '@${user.handle}',
                                user.college,
                                AppStrings.formatAcademicYear(user.year),
                              ].join(' • '),
                              style: Theme.of(context).textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      trailingBuilder(user),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isOwnProfile ? 'Followers & Requests' : widget.targetUserName,
        ),
        backgroundColor: context.bgColor,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: _isOwnProfile,
          tabs: [
            Tab(text: 'Followers (${_followers.length})'),
            Tab(text: 'Following (${_following.length})'),
            if (_isOwnProfile) Tab(text: 'Requests (${_incoming.length})'),
            if (_isOwnProfile) Tab(text: 'Sent (${_outgoing.length})'),
          ],
        ),
      ),
      body: AuroraBackground(
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildList(
              _followers,
              emptyText: 'No followers yet.',
              trailingBuilder: (user) => _isOwnProfile
                  ? OutlinedButton(
                      onPressed: _busyIds.contains(user.id)
                          ? null
                          : () => _runAction(user.id, () async {
                              await _socialService.removeFollower(user.id);
                              if (!mounted) return;
                              showAppSnackBar(
                                this.context,
                                'Removed ${user.name}',
                              );
                            }),
                      child: const Text('Remove'),
                    )
                  : const Icon(Icons.chevron_right_rounded),
            ),
            _buildList(
              _following,
              emptyText: 'Not following anyone yet.',
              trailingBuilder: (user) => _isOwnProfile
                  ? OutlinedButton(
                      onPressed: _busyIds.contains(user.id)
                          ? null
                          : () => _runAction(user.id, () async {
                              await _socialService.unfollowUser(user.id);
                              if (!mounted) return;
                              showAppSnackBar(
                                this.context,
                                'Unfollowed ${user.name}',
                              );
                            }),
                      child: const Text('Unfollow'),
                    )
                  : const Icon(Icons.chevron_right_rounded),
            ),
            if (_isOwnProfile)
              _buildList(
                _incoming,
                emptyText: 'No pending follow requests.',
                trailingBuilder: (user) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: AppStrings.declineButton,
                      onPressed: _busyIds.contains(user.id)
                          ? null
                          : () => _runAction(
                              user.id,
                              () => _socialService.respondFollowRequest(
                                user.id,
                                accept: false,
                              ),
                            ),
                      icon: const Icon(Icons.close_rounded, color: AppColors.error),
                    ),
                    FilledButton(
                      onPressed: _busyIds.contains(user.id)
                          ? null
                          : () => _runAction(
                              user.id,
                              () => _socialService.respondFollowRequest(
                                user.id,
                                accept: true,
                              ),
                            ),
                      child: const Text(AppStrings.acceptButton),
                    ),
                  ],
                ),
              ),
            if (_isOwnProfile)
              _buildList(
                _outgoing,
                emptyText: 'No outgoing follow requests.',
                trailingBuilder: (user) => OutlinedButton(
                  onPressed: _busyIds.contains(user.id)
                      ? null
                      : () => _runAction(
                          user.id,
                          () => _socialService.cancelFollowRequest(user.id),
                        ),
                  child: const Text(AppStrings.cancel),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
