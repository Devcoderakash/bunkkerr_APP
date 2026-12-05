import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/community_models.dart';
import '../services/community_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/avatar_badge.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';
import '../widgets/verified_action_guard.dart';

/// Hackathon Team Finder: browse real team requests matched with profile skills,
/// create team requests, apply to join, and review applicants.
class HackathonTeamsScreen extends StatefulWidget {
  const HackathonTeamsScreen({
    super.key,
    required this.currentUser,
    this.communityService,
  });

  final AppUser currentUser;
  final CommunityService? communityService;

  @override
  State<HackathonTeamsScreen> createState() => _HackathonTeamsScreenState();
}

class _HackathonTeamsScreenState extends State<HackathonTeamsScreen> {
  late final CommunityService _communityService;
  List<HackathonTeamRequest> _teams = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _communityService = widget.communityService ?? const CommunityService();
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
      final list = await _communityService.getHackathonTeams();
      if (!mounted) return;
      setState(() {
        _teams = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _openCreateDialog() async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    final hackCtrl = TextEditingController();
    final skillsCtrl = TextEditingController(
      text: widget.currentUser.interests.take(3).join(', '),
    );
    final descCtrl = TextEditingController();
    final contactCtrl = TextEditingController(text: 'Bunkkerrs Chat');
    var teamSize = 4;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: context.surfaceColor,
          title: const Text('Find Hackathon Teammates'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: hackCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Hackathon name',
                    hintText: 'Smart India Hackathon / EthIndia',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: skillsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Skills needed (comma-separated)',
                    hintText: 'Flutter, React, ML, UI/UX',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: teamSize,
                  decoration: const InputDecoration(labelText: 'Team size'),
                  items: [2, 3, 4, 5, 6]
                      .map((n) => DropdownMenuItem(value: n, child: Text('$n members')))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => teamSize = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  maxLength: 300,
                  decoration: const InputDecoration(
                    labelText: 'Role / project note',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: contactCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Preferred contact method',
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
              child: const Text('Post request'),
            ),
          ],
        ),
      ),
    );

    final hackName = hackCtrl.text.trim();
    final skills = skillsCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final desc = descCtrl.text.trim();
    final contact = contactCtrl.text.trim();
    hackCtrl.dispose();
    skillsCtrl.dispose();
    descCtrl.dispose();
    contactCtrl.dispose();

    if (confirmed != true || hackName.length < 3 || desc.length < 5) return;
    try {
      await _communityService.createHackathonTeam(
        hackathonName: hackName,
        skillsNeeded: skills,
        teamSize: teamSize,
        description: desc,
        contactMethod: contact,
      );
      if (!mounted) return;
      showAppSnackBar(context, 'Team request posted!');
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

  Future<void> _apply(HackathonTeamRequest req) async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: context.surfaceColor,
        title: Text('Join ${req.hackathonName}?'),
        content: TextField(
          controller: noteCtrl,
          maxLength: 200,
          decoration: const InputDecoration(
            labelText: 'Your stack / intro',
            hintText: 'Flutter dev — built 2 hackathon apps',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Send request'),
          ),
        ],
      ),
    );
    final note = noteCtrl.text.trim();
    noteCtrl.dispose();
    if (ok != true) return;
    try {
      await _communityService.applyHackathonTeam(req.id, note: note);
      if (!mounted) return;
      showAppSnackBar(context, 'Team request sent to ${req.creatorName}');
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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        title: const Text('Hackathon Team Finder'),
        actions: [
          IconButton(
            tooltip: 'Post team request',
            onPressed: _openCreateDialog,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 760,
          padding: const EdgeInsets.all(16),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _teams.isEmpty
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
                          const Text('👾', style: TextStyle(fontSize: 44)),
                          const SizedBox(height: 12),
                          Text(
                            'No open team requests yet',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Looking for a React, ML, Flutter, or UI/UX teammate? Post your team request.',
                            style: textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 14),
                          InkButton(
                            label: 'Post team request',
                            expand: false,
                            onPressed: _openCreateDialog,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  itemCount: _teams.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final req = _teams[index];
                    final isCreator = req.creatorId == widget.currentUser.id;
                    return GlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AvatarBadge(
                                emoji: req.creatorEmoji,
                                size: 42,
                                emojiSize: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      req.hackathonName,
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      '${req.creatorName} • Team of ${req.teamSize} • ${req.contactMethod}',
                                      style: textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(req.description, style: textTheme.bodyMedium),
                          if (req.skillsNeeded.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final skill in req.skillsNeeded)
                                  Chip(
                                    label: Text(skill),
                                    visualDensity: VisualDensity.compact,
                                  ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 10),
                          if (!isCreator)
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton(
                                onPressed: req.myJoinStatus == 'none'
                                    ? () => _apply(req)
                                    : null,
                                child: Text(switch (req.myJoinStatus) {
                                  'pending' => 'Requested',
                                  'accepted' => 'Accepted ✓',
                                  _ => 'Request to join',
                                }),
                              ),
                            )
                          else if (req.applicants.isNotEmpty) ...[
                            const Divider(height: 18),
                            Text('Applicants', style: textTheme.labelLarge),
                            for (final a in req.applicants)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(a.name),
                                subtitle: Text(
                                  a.note.isEmpty ? a.status : '${a.note} (${a.status})',
                                ),
                                trailing: a.status == 'pending'
                                    ? Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: const Icon(
                                              Icons.close_rounded,
                                              color: AppColors.error,
                                            ),
                                            onPressed: () => _communityService
                                                .respondHackathonApplicant(
                                                  req.id,
                                                  a.applicantId,
                                                  accept: false,
                                                ),
                                          ),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.check_circle_rounded,
                                              color: AppColors.success,
                                            ),
                                            onPressed: () => _communityService
                                                .respondHackathonApplicant(
                                                  req.id,
                                                  a.applicantId,
                                                  accept: true,
                                                ),
                                          ),
                                        ],
                                      )
                                    : Text(a.status),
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
