import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/meetup_plan.dart';
import '../models/plan_type.dart';
import '../models/student.dart';
import '../services/block_service.dart';
import '../services/meetup_plan_service.dart';
import '../services/social_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/report_sheet.dart';
import '../widgets/responsive_center.dart';
import 'user_profile_screen.dart';

/// Real group chat restricted strictly to accepted participants and host.
/// Enforces read-only retention after cancellation, completion, or expiration.
class PlanChatScreen extends StatefulWidget {
  const PlanChatScreen({
    super.key,
    required this.plan,
    required this.currentUser,
    this.planService,
    this.blockService,
  });

  final MeetupPlan plan;
  final AppUser currentUser;
  final MeetupPlanService? planService;
  final BlockService? blockService;

  @override
  State<PlanChatScreen> createState() => _PlanChatScreenState();
}

class _PlanChatScreenState extends State<PlanChatScreen> {
  late final MeetupPlanService _planService;
  late final BlockService _blockService;
  final _msgController = TextEditingController();
  final _scrollController = ScrollController();

  List<PlanChatMessage> _messages = const [];
  List<PlanParticipant> _members = const [];
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _planService = widget.planService ?? const MeetupPlanService();
    _blockService = widget.blockService ?? const BlockService();
    _planService.changes.addListener(_refreshQuietly);
    _load();
  }

  @override
  void dispose() {
    _planService.changes.removeListener(_refreshQuietly);
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _refreshQuietly() {
    if (!mounted || _loading) return;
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
      final results = await Future.wait([
        _planService.getMessages(widget.plan.id),
        _planService.getParticipantsAndRequests(widget.plan.id),
      ]);
      if (!mounted) return;
      setState(() {
        _messages = results[0] as List<PlanChatMessage>;
        _members = (results[1] as List<PlanParticipant>)
            .where((p) => p.status == PlanJoinStatus.accepted)
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = SupabaseErrorMapper.friendlyMessage(
          e,
          fallback: 'Group chat unavailable — accepted members only.',
        );
      });
    }
  }

  Future<void> _send() async {
    final clean = _msgController.text.trim();
    if (clean.isEmpty || _sending || widget.plan.status.isClosed) return;
    setState(() => _sending = true);
    try {
      await _planService.sendMessage(widget.plan.id, clean);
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

  Future<void> _reportOrBlockMember(PlanParticipant member) async {
    if (member.userId == widget.currentUser.id) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.person_outline_rounded),
              title: Text('View ${member.name}'),
              onTap: () => Navigator.of(ctx).pop('profile'),
            ),
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: Text('Report ${member.name}'),
              onTap: () => Navigator.of(ctx).pop('report'),
            ),
            ListTile(
              leading: const Icon(Icons.block_rounded, color: AppColors.error),
              title: Text(
                'Block ${member.name}',
                style: const TextStyle(color: AppColors.error),
              ),
              onTap: () => Navigator.of(ctx).pop('block'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'profile') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => UserProfileScreen(
            userId: member.userId,
            currentUser: widget.currentUser,
            blockService: _blockService,
          ),
        ),
      );
    } else if (action == 'report') {
      final reason = await showReportReasonSheet(
        context,
        targetLabel: member.name,
      );
      if (!mounted || reason == null) return;
      await const SocialService().reportUser(member.userId, reason);
      if (!mounted) return;
      showAppSnackBar(context, 'Reported ${member.name}');
    } else if (action == 'block') {
      await _blockService.blockUser(
        Student(
          id: member.userId,
          name: member.name,
          college: member.college,
          year: member.year,
          gender: 'Other',
          bio: '',
          emojiAvatar: member.emojiAvatar,
          planType: PlanType.chill,
          isVerified: member.isVerified,
          mutualInterests: const [],
        ),
      );
      if (!mounted) return;
      showAppSnackBar(context, 'Blocked ${member.name}');
      _load(showSpinner: false);
    }
  }

  void _showMembersSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Plan Members (${_members.length}/${widget.plan.maxParticipants})',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              for (final m in _members)
                ListTile(
                  leading: Text(
                    m.emojiAvatar,
                    style: const TextStyle(fontSize: 22),
                  ),
                  title: Text(
                    m.userId == widget.plan.hostId
                        ? '${m.name} (Host)'
                        : m.name,
                  ),
                  subtitle: Text(m.college),
                  trailing: m.userId == widget.currentUser.id
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.more_horiz_rounded),
                          onPressed: () {
                            Navigator.of(context).pop();
                            _reportOrBlockMember(m);
                          },
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final closed = widget.plan.status.isClosed;

    return Scaffold(
      backgroundColor: context.chatCanvasColor,
      appBar: AppBar(
        backgroundColor: context.surfaceColor,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.plan.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '${widget.plan.venueName} • ${widget.plan.planTime}',
              style: textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Members',
            onPressed: _showMembersSheet,
            icon: const Icon(Icons.group_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 760,
          child: Column(
            children: [
              if (closed)
                Container(
                  width: double.infinity,
                  color: context.mutedSurface,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Text(
                    'This plan is ${widget.plan.status.label.toLowerCase()}. New messages are disabled (retention view only).',
                    style: textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(_error!, textAlign: TextAlign.center),
                        ),
                      )
                    : ListView.separated(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          if (msg.isSystem) {
                            return Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: context.chipTintBg,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  msg.text,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: context.chipTintFg,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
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
                                vertical: 10,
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
                                        color: context.accentColor,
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
              if (!closed && _error == null)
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
                            hintText: 'Message your meetup group...',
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
