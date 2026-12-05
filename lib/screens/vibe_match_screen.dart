import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/vibe.dart';
import '../services/block_service.dart';
import '../services/social_service.dart';
import '../services/supabase_error_mapper.dart';
import '../services/vibe_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/avatar_badge.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';
import '../widgets/verified_action_guard.dart';
import 'invite_friends_screen.dart';
import 'user_profile_screen.dart';

/// Full Vibe Match discovery screen backed by real shared-signal server scoring.
class VibeMatchScreen extends StatefulWidget {
  const VibeMatchScreen({
    super.key,
    required this.currentUser,
    this.vibeService,
    this.socialService,
    this.blockService,
  });

  final AppUser currentUser;
  final VibeService? vibeService;
  final SocialService? socialService;
  final BlockService? blockService;

  @override
  State<VibeMatchScreen> createState() => _VibeMatchScreenState();
}

class _VibeMatchScreenState extends State<VibeMatchScreen> {
  late final VibeService _vibeService;
  late final SocialService _socialService;
  late final BlockService _blockService;

  List<VibeMatchSuggestion> _suggestions = const [];
  final Map<String, FollowState> _followStates = <String, FollowState>{};
  final Set<String> _busyUserIds = <String>{};
  bool _girlsOnly = false;
  bool _loading = true;
  String? _error;

  bool get _canShowGirlsOnly =>
      widget.currentUser.isApproved &&
      widget.currentUser.gender?.toLowerCase() == 'female';

  @override
  void initState() {
    super.initState();
    _vibeService = widget.vibeService ?? const VibeService();
    _socialService = widget.socialService ?? const SocialService();
    _blockService = widget.blockService ?? const BlockService();
    _blockService.changes.addListener(_refreshQuietly);
    _load();
  }

  @override
  void dispose() {
    _blockService.changes.removeListener(_refreshQuietly);
    super.dispose();
  }

  void _refreshQuietly() {
    if (!mounted) return;
    _load(showSpinner: false);
  }

  Future<void> _load({bool showSpinner = true}) async {
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final list = await _vibeService.getVibeMatches(
        girlsOnly: _girlsOnly && _canShowGirlsOnly,
      );
      if (!mounted) return;
      setState(() {
        _suggestions = list;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = SupabaseErrorMapper.friendlyMessage(
          e,
          fallback: 'Could not load Vibe Match recommendations.',
        );
      });
    }
  }

  Future<void> _toggleFollow(VibeMatchSuggestion user) async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    if (_busyUserIds.contains(user.id)) return;
    final current = _followStates[user.id] ?? FollowState.none;
    setState(() => _busyUserIds.add(user.id));
    try {
      if (current == FollowState.requested) {
        await _socialService.cancelFollowRequest(user.id);
        if (!mounted) return;
        setState(() {
          _followStates[user.id] = FollowState.none;
          _busyUserIds.remove(user.id);
        });
      } else if (current == FollowState.none) {
        final next = await _socialService.followUser(user.id);
        if (!mounted) return;
        setState(() {
          _followStates[user.id] = next;
          _busyUserIds.remove(user.id);
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyUserIds.remove(user.id));
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(e),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        title: const Text('Vibe Match'),
        actions: [
          IconButton(
            tooltip: 'Invite friends',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      InviteFriendsScreen(currentUser: widget.currentUser),
                ),
              );
            },
            icon: const Icon(Icons.person_add_alt_1_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 760,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Suggested from your real campus overlaps — shared interests, branch, events, mutuals, and current vibes.',
                style: textTheme.bodySmall,
              ),
              if (_canShowGirlsOnly) ...[
                const SizedBox(height: 12),
                GlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.verified_user_rounded,
                        size: 18,
                        color: context.accentColor,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          AppStrings.girlsOnlyMode,
                          style: textTheme.titleSmall,
                        ),
                      ),
                      Switch(
                        value: _girlsOnly,
                        activeThumbColor: context.accentColor,
                        onChanged: _loading
                            ? null
                            : (val) {
                                setState(() => _girlsOnly = val);
                                _load();
                              },
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: _load,
                              child: const Text(AppStrings.retry),
                            ),
                          ],
                        ),
                      )
                    : _suggestions.isEmpty
                    ? SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: Center(
                          child: GlassCard(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Mascot(mood: MascotMood.happy, size: 68),
                                const SizedBox(height: 14),
                                Text(
                                  'Not enough connections yet. Invite your friends.',
                                  textAlign: TextAlign.center,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Update your interests, set a vibe, follow peers, or join events to unlock real recommendations.',
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodySmall,
                                ),
                                const SizedBox(height: 16),
                                InkButton(
                                  label: 'Invite friends',
                                  trailingIcon: Icons.open_in_new_rounded,
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => InviteFriendsScreen(
                                          currentUser: widget.currentUser,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () => _load(showSpinner: false),
                        child: ListView.separated(
                          padding: const EdgeInsets.only(bottom: 24),
                          itemCount: _suggestions.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final item = _suggestions[index];
                            final state =
                                _followStates[item.id] ?? FollowState.none;
                            final busy = _busyUserIds.contains(item.id);
                            return GlassCard(
                              padding: const EdgeInsets.all(16),
                              onTap: () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => UserProfileScreen(
                                      userId: item.id,
                                      currentUser: widget.currentUser,
                                      socialService: _socialService,
                                      blockService: _blockService,
                                    ),
                                  ),
                                );
                                _refreshQuietly();
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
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
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: textTheme.titleMedium
                                                        ?.copyWith(
                                                          fontWeight:
                                                              FontWeight.w800,
                                                        ),
                                                  ),
                                                ),
                                                if (item.isVerified) ...[
                                                  const SizedBox(width: 4),
                                                  Icon(
                                                    Icons.verified_rounded,
                                                    size: 16,
                                                    color: context.accentColor,
                                                  ),
                                                ],
                                              ],
                                            ),
                                            Text(
                                              [
                                                if (item.handle?.isNotEmpty ==
                                                    true)
                                                  '@${item.handle}',
                                                if (item.branch?.isNotEmpty ==
                                                    true)
                                                  item.branch!,
                                                AppStrings.formatAcademicYear(
                                                  item.year,
                                                ),
                                              ].join(' • '),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      FilledButton(
                                        onPressed:
                                            busy ||
                                                state == FollowState.following
                                            ? null
                                            : () => _toggleFollow(item),
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              state == FollowState.none
                                              ? context.accentColor
                                              : context.mutedSurface,
                                          foregroundColor:
                                              state == FollowState.none
                                              ? Colors.white
                                              : context.primaryText,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                        ),
                                        child: Text(switch (state) {
                                          FollowState.following => 'Following',
                                          FollowState.requested => 'Requested',
                                          _ => 'Follow',
                                        }),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  if (item.currentVibe != null) ...[
                                    PillChip(
                                      label: item.currentVibe!.label,
                                      emoji: item.currentVibe!.emoji,
                                      tone: item.currentVibe!.tone,
                                      isSelected: true,
                                      onTap: () {},
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      for (final reason in item.matchReasons)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: context.chipTintBg,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          child: Text(
                                            reason,
                                            style: textTheme.bodySmall?.copyWith(
                                              color: context.chipTintFg,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
