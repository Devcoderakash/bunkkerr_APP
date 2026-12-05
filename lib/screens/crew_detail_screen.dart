import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/community_models.dart';
import '../services/block_service.dart';
import '../services/community_service.dart';
import '../services/social_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';

/// Private Crew chat, member invite/management (3–6 members), and weekly challenge view.
class CrewDetailScreen extends StatefulWidget {
  const CrewDetailScreen({
    super.key,
    required this.crewId,
    required this.currentUser,
    this.communityService,
    this.socialService,
    this.blockService,
  });

  final String crewId;
  final AppUser currentUser;
  final CommunityService? communityService;
  final SocialService? socialService;
  final BlockService? blockService;

  @override
  State<CrewDetailScreen> createState() => _CrewDetailScreenState();
}

class _CrewDetailScreenState extends State<CrewDetailScreen> {
  late final CommunityService _communityService;
  late final SocialService _socialService;
  final _msgController = TextEditingController();

  CrewDetail? _detail;
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _communityService = widget.communityService ?? const CommunityService();
    _socialService = widget.socialService ?? const SocialService();
    _communityService.changes.addListener(_refreshQuietly);
    _load();
  }

  @override
  void dispose() {
    _communityService.changes.removeListener(_refreshQuietly);
    _msgController.dispose();
    super.dispose();
  }

  void _refreshQuietly() {
    if (!mounted) return;
    _load(showSpinner: false);
  }

  Future<void> _load({bool showSpinner = true}) async {
    if (showSpinner) setState(() => _loading = true);
    try {
      final d = await _communityService.getCrewDetail(widget.crewId);
      if (!mounted) return;
      setState(() {
        _detail = d;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = SupabaseErrorMapper.friendlyMessage(
          e,
          fallback: 'Only crew members can view private crew content.',
        );
      });
    }
  }

  Future<void> _send() async {
    final clean = _msgController.text.trim();
    if (clean.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await _communityService.sendCrewMessage(widget.crewId, clean);
      if (!mounted) return;
      _msgController.clear();
      setState(() => _sending = false);
      await _load(showSpinner: false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(e),
        isError: true,
      );
    }
  }

  Future<void> _removeMember(String userId, String name) async {
    try {
      await _communityService.removeCrewMember(widget.crewId, userId);
      if (!mounted) return;
      showAppSnackBar(context, 'Removed $name from crew.');
      await _load(showSpinner: false);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(e),
        isError: true,
      );
    }
  }

  Future<void> _openInviteSheet() async {
    final searchCtrl = TextEditingController();
    List<SocialUserSummary> results = const [];
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.viewInsetsOf(ctx).bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Invite friend (max 6 members)',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: searchCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Search by @handle or name...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                  onChanged: (q) async {
                    final res = await _socialService.searchUsers(q);
                    if (ctx.mounted) setLocal(() => results = res);
                  },
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: results.length,
                    itemBuilder: (_, i) {
                      final u = results[i];
                      return ListTile(
                        leading: Text(
                          u.emojiAvatar,
                          style: const TextStyle(fontSize: 22),
                        ),
                        title: Text(u.name),
                        subtitle: Text(
                          u.handle != null ? '@${u.handle}' : u.college,
                        ),
                        trailing: FilledButton(
                          onPressed: () async {
                            try {
                              await _communityService.inviteToCrew(
                                widget.crewId,
                                u.id,
                              );
                              if (!ctx.mounted) return;
                              Navigator.of(ctx).pop();
                              if (!mounted) return;
                              showAppSnackBar(context, 'Invited ${u.name}');
                            } catch (e) {
                              if (!mounted) return;
                              showAppSnackBar(
                                context,
                                SupabaseErrorMapper.friendlyMessage(e),
                                isError: true,
                              );
                            }
                          },
                          child: const Text('Invite'),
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
    searchCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final detail = _detail;
    final amOwner =
        detail?.members.any(
          (m) => m.userId == widget.currentUser.id && m.role == 'owner',
        ) ??
        false;

    return LiquidScaffold(
      appBar: liquidAppBar(
        context,
        title: Text(detail?.name ?? 'Crew'),
        actions: [
          if (detail != null)
            IconButton(
              tooltip: 'Invite friend',
              onPressed: _openInviteSheet,
              icon: const Icon(Icons.person_add_alt_1_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 760,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null || detail == null
              ? Center(child: Text(_error ?? 'Crew unavailable'))
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                      child: GlassCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${detail.avatarEmoji} Weekly Challenge: ${detail.weeklyChallenge}',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final m in detail.members)
                                  Chip(
                                    label: Text(
                                      m.status == 'invited'
                                          ? '${m.name} (Invited)'
                                          : m.name,
                                    ),
                                    onDeleted: amOwner &&
                                            m.userId != widget.currentUser.id
                                        ? () => _removeMember(m.userId, m.name)
                                        : null,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: detail.messages.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, index) {
                          final msg = detail.messages[index];
                          if (msg.isSystem) {
                            return Center(
                              child: Text(msg.text, style: textTheme.bodySmall),
                            );
                          }
                          final isMine = msg.senderId == widget.currentUser.id;
                          return Align(
                            alignment: isMine
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: GlassCard(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              tintColor: isMine
                                  ? context.accentColor
                                  : context.surfaceColor,
                              tintOpacity: isMine ? 0.92 : 0.9,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (!isMine)
                                    Text(
                                      msg.senderName,
                                      style: textTheme.labelSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  Text(
                                    msg.text,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: isMine
                                          ? Colors.white
                                          : context.primaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _msgController,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _send(),
                              decoration: const InputDecoration(
                                hintText: 'Message your crew...',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            onPressed: _sending ? null : _send,
                            icon: const Icon(Icons.send_rounded),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
