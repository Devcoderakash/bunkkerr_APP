import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/community_models.dart';
import '../services/block_service.dart';
import '../services/community_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';
import '../widgets/verified_action_guard.dart';
import 'crew_detail_screen.dart';

/// Private Crews screen (3–6 members) with pending invites, creation, and group chat access.
class CrewsScreen extends StatefulWidget {
  const CrewsScreen({
    super.key,
    required this.currentUser,
    this.communityService,
    this.blockService,
  });

  final AppUser currentUser;
  final CommunityService? communityService;
  final BlockService? blockService;

  @override
  State<CrewsScreen> createState() => _CrewsScreenState();
}

class _CrewsScreenState extends State<CrewsScreen> {
  late final CommunityService _communityService;
  late final BlockService _blockService;
  List<CrewSummary> _crews = const [];
  final Set<String> _busyInviteIds = <String>{};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _communityService = widget.communityService ?? const CommunityService();
    _blockService = widget.blockService ?? const BlockService();
    _communityService.changes.addListener(_refreshQuietly);
    _load();
  }

  @override
  void dispose() {
    _communityService.changes.removeListener(_refreshQuietly);
    super.dispose();
  }

  void _refreshQuietly() {
    if (!mounted) return;
    _load(showSpinner: false);
  }

  Future<void> _load({bool showSpinner = true}) async {
    if (showSpinner) setState(() => _loading = true);
    try {
      final list = await _communityService.getMyCrews();
      if (!mounted) return;
      setState(() {
        _crews = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _openCreateCrewDialog() async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    final nameCtrl = TextEditingController();
    final challengeCtrl = TextEditingController(
      text: 'Meet up on campus at least once this week',
    );
    var emoji = '🪩';

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: context.surfaceColor,
          title: const Text('Create a Crew (3–6 members)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                maxLength: 50,
                decoration: const InputDecoration(
                  labelText: 'Crew name',
                  hintText: 'Backbenchers / Hostel 4 Squad',
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['🪩', '⚡', '🧋', '🎧', '🦋', '🚀']
                    .map(
                      (e) => ChoiceChip(
                        label: Text(e),
                        selected: emoji == e,
                        onSelected: (_) => setLocal(() => emoji = e),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: challengeCtrl,
                maxLength: 140,
                decoration: const InputDecoration(
                  labelText: 'Weekly challenge goal',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Create crew'),
            ),
          ],
        ),
      ),
    );

    final name = nameCtrl.text.trim();
    final challenge = challengeCtrl.text.trim();
    nameCtrl.dispose();
    challengeCtrl.dispose();

    if (created != true || name.length < 2) return;
    try {
      await _communityService.createCrew(
        name: name,
        avatarEmoji: emoji,
        weeklyChallenge: challenge,
      );
      if (!mounted) return;
      showAppSnackBar(context, 'Crew "$name" created!');
      _load(showSpinner: false);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(e),
        isError: true,
      );
    }
  }

  Future<void> _respondInvite(String crewId, {required bool accept}) async {
    if (_busyInviteIds.contains(crewId)) return;
    setState(() => _busyInviteIds.add(crewId));
    try {
      await _communityService.respondCrewInvite(crewId, accept: accept);
      if (!mounted) return;
      showAppSnackBar(
        context,
        accept ? 'Joined crew!' : 'Crew invite declined.',
      );
      await _load(showSpinner: false);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(e),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busyInviteIds.remove(crewId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LiquidScaffold(
      appBar: liquidAppBar(
        context,
        title: const Text('My Crews'),
        actions: [
          IconButton(
            tooltip: 'Create crew',
            onPressed: _openCreateCrewDialog,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 720,
          padding: const EdgeInsets.all(16),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _crews.isEmpty
              ? SingleChildScrollView(
                  padding: const EdgeInsets.only(
                    bottom: AppTheme.bottomNavClearance,
                  ),
                  child: Center(
                    child: GlassCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🪩', style: TextStyle(fontSize: 44)),
                          const SizedBox(height: 12),
                          Text(
                            'No crews yet',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Create a private friend group of 3–6 members for group chats, check-ins, and weekly challenges.',
                            style: textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 14),
                          InkButton(
                            label: 'Create a crew',
                            expand: false,
                            onPressed: _openCreateCrewDialog,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  itemCount: _crews.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final crew = _crews[index];
                    return GlassCard(
                      padding: const EdgeInsets.all(16),
                      onTap: crew.isInvited
                          ? null
                          : () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => CrewDetailScreen(
                                    crewId: crew.id,
                                    currentUser: widget.currentUser,
                                    communityService: _communityService,
                                    blockService: _blockService,
                                  ),
                                ),
                              );
                              if (mounted) _load(showSpinner: false);
                            },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Blob3D(
                                emoji: crew.avatarEmoji,
                                tone: CandyTone.lavender,
                                size: 46,
                                borderRadius: 15,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      crew.name,
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      '${crew.memberCount}/6 members • ${crew.isReadyGroup ? 'Active crew' : 'Invite ${3 - crew.memberCount} more (3–6 goal)'}',
                                      style: textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Weekly challenge: ${crew.weeklyChallenge}',
                            style: textTheme.bodySmall?.copyWith(
                              color: context.primaryText,
                            ),
                          ),
                          if (crew.isInvited) ...[
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: _busyInviteIds.contains(crew.id)
                                      ? null
                                      : () => _respondInvite(
                                          crew.id,
                                          accept: false,
                                        ),
                                  child: const Text('Decline'),
                                ),
                                const SizedBox(width: 8),
                                FilledButton(
                                  onPressed: _busyInviteIds.contains(crew.id)
                                      ? null
                                      : () => _respondInvite(
                                          crew.id,
                                          accept: true,
                                        ),
                                  child: const Text('Accept invite'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
