import 'dart:async';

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
import '../widgets/verified_action_guard.dart';
import 'user_profile_screen.dart';

/// Global student discovery across @handles, names, college peers, and seniors.
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.currentUser,
    this.socialService,
    this.blockService,
  });

  final AppUser currentUser;
  final SocialService? socialService;
  final BlockService? blockService;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final SocialService _socialService;
  late final BlockService _blockService;
  final _controller = TextEditingController();

  Timer? _debounce;
  String _category = 'all';
  bool _loading = false;
  String? _error;
  List<SocialUserSummary> _results = const [];
  final Set<String> _busyIds = <String>{};

  static const _categories = [
    ('all', 'All'),
    ('handles', 'Bunkkerrs IDs'),
    ('names', 'Names'),
    ('college', 'My College'),
    ('seniors', 'Seniors'),
  ];

  @override
  void initState() {
    super.initState();
    _socialService = widget.socialService ?? const SocialService();
    _blockService = widget.blockService ?? const BlockService();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _triggerSearch({bool immediate = false}) {
    _debounce?.cancel();
    final q = _controller.text.trim();
    if (q.isEmpty && _category != 'seniors') {
      setState(() {
        _loading = false;
        _error = null;
        _results = const [];
      });
      return;
    }
    if (immediate) {
      _runSearch(q, _category);
    } else {
      _debounce = Timer(
        const Duration(milliseconds: 260),
        () => _runSearch(q, _category),
      );
    }
  }

  Future<void> _runSearch(String query, String category) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _socialService.searchUsers(query, category: category);
      if (!mounted) return;
      if (_controller.text.trim() != query || _category != category) return;
      setState(() {
        _results = list;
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

  Future<void> _toggleFollow(SocialUserSummary item) async {
    if (_busyIds.contains(item.id)) return;
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    setState(() => _busyIds.add(item.id));
    try {
      late FollowState next;
      if (item.followState == FollowState.none) {
        next = await _socialService.followUser(item.id);
      } else if (item.followState == FollowState.requested) {
        await _socialService.cancelFollowRequest(item.id);
        next = FollowState.none;
      } else {
        await _socialService.unfollowUser(item.id);
        next = FollowState.none;
      }
      if (!mounted) return;
      setState(() {
        _results = [
          for (final r in _results)
            if (r.id == item.id) r.copyWith(followState: next) else r,
        ];
      });
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(error),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busyIds.remove(item.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasQuery = _controller.text.trim().isNotEmpty || _category == 'seniors';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Find Students'),
        backgroundColor: context.bgColor,
        elevation: 0,
      ),
      body: AuroraBackground(
        child: SafeArea(
          child: ResponsiveCenter(
            maxWidth: 680,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
                  child: TextField(
                    controller: _controller,
                    autofocus: true,
                    onChanged: (_) => _triggerSearch(),
                    decoration: InputDecoration(
                      hintText: 'Search @handle, name, or branch...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _controller.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _controller.clear();
                                _triggerSearch(immediate: true);
                              },
                              icon: const Icon(Icons.close_rounded),
                            )
                          : null,
                    ),
                  ),
                ),
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, index) {
                      final (id, label) = _categories[index];
                      return PillChip(
                        label: label,
                        isSelected: _category == id,
                        onTap: () {
                          setState(() => _category = id);
                          _triggerSearch(immediate: true);
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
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
                                  onPressed: () =>
                                      _triggerSearch(immediate: true),
                                ),
                              ],
                            ),
                          ),
                        )
                      : !hasQuery
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: GlassCard(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('🔍', style: TextStyle(fontSize: 32)),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Search verified campus students',
                                    style: textTheme.titleMedium,
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Type a Bunkkerrs @handle, full name, branch, or switch to Seniors.',
                                    style: textTheme.bodySmall,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : _results.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: GlassCard(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'No verified students found matching "${_controller.text.trim()}".',
                                style: textTheme.bodyMedium,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
                          itemCount: _results.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, index) {
                            final item = _results[index];
                            final busy = _busyIds.contains(item.id);
                            return Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusLarge,
                                ),
                                onTap: () async {
                                  await Navigator.of(context).push<bool>(
                                    MaterialPageRoute<bool>(
                                      builder: (_) => UserProfileScreen(
                                        userId: item.id,
                                        currentUser: widget.currentUser,
                                        socialService: _socialService,
                                        blockService: _blockService,
                                      ),
                                    ),
                                  );
                                  if (mounted) _triggerSearch(immediate: true);
                                },
                                child: GlassCard(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  child: Row(
                                    children: [
                                      AvatarBadge(
                                        emoji: item.emojiAvatar,
                                        avatarUrl: item.avatarUrl,
                                        size: 48,
                                        emojiSize: 22,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    item.name,
                                                    style: textTheme.titleSmall,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                if (item.isVerified) ...[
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
                                                if (item.handle != null)
                                                  '@${item.handle}',
                                                item.college,
                                                if (item.isSenior) 'Senior',
                                                if (item.branch != null &&
                                                    item.branch!.isNotEmpty)
                                                  item.branch!,
                                              ].join(' • '),
                                              style: textTheme.bodySmall,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            if (item.followsMe ||
                                                item.mutualCount > 0) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                [
                                                  if (item.followsMe)
                                                    'Follows you',
                                                  if (item.mutualCount > 0)
                                                    '${item.mutualCount} mutual',
                                                ].join(' • '),
                                                style: textTheme.bodySmall
                                                    ?.copyWith(
                                                      color:
                                                          context.accentColor,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      item.followState == FollowState.none
                                          ? FilledButton(
                                              style: FilledButton.styleFrom(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 14,
                                                    ),
                                                minimumSize: const Size(0, 40),
                                              ),
                                              onPressed: busy
                                                  ? null
                                                  : () => _toggleFollow(item),
                                              child: const Text('Follow'),
                                            )
                                          : OutlinedButton(
                                              style: OutlinedButton.styleFrom(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 12,
                                                    ),
                                                minimumSize: const Size(0, 40),
                                              ),
                                              onPressed: busy
                                                  ? null
                                                  : () => _toggleFollow(item),
                                              child: Text(
                                                item.followState ==
                                                        FollowState.requested
                                                    ? 'Requested'
                                                    : 'Following',
                                              ),
                                            ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
