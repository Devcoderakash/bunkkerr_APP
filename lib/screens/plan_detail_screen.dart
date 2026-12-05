import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/meetup_plan.dart';
import '../services/block_service.dart';
import '../services/meetup_plan_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/avatar_badge.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';
import '../widgets/verified_action_guard.dart';
import 'plan_chat_screen.dart';
import 'user_profile_screen.dart';

/// Plan detail screen supporting Join requests, Host approval/removal/cancellation,
/// Manual Check-in, "We met" mutual confirmation, and Group Chat access.
class PlanDetailScreen extends StatefulWidget {
  const PlanDetailScreen({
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
  State<PlanDetailScreen> createState() => _PlanDetailScreenState();
}

class _PlanDetailScreenState extends State<PlanDetailScreen> {
  late final MeetupPlanService _planService;
  late final BlockService _blockService;
  late MeetupPlan _plan;
  List<PlanParticipant> _entries = const [];
  bool _loading = true;
  bool _busy = false;

  bool get _isHost => _plan.isHost(widget.currentUser.id);
  bool get _isAcceptedMember =>
      _isHost ||
      _entries.any(
        (e) =>
            e.userId == widget.currentUser.id &&
            e.status == PlanJoinStatus.accepted,
      ) ||
      _plan.myJoinStatus == PlanJoinStatus.accepted;

  PlanParticipant? get _myEntry => _entries
      .where((e) => e.userId == widget.currentUser.id)
      .firstOrNull;

  @override
  void initState() {
    super.initState();
    _planService = widget.planService ?? const MeetupPlanService();
    _blockService = widget.blockService ?? const BlockService();
    _plan = widget.plan;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await _planService.getParticipantsAndRequests(_plan.id);
      final refreshedPlans = await _planService.getPlans();
      final latest = refreshedPlans.where((p) => p.id == _plan.id).firstOrNull;
      if (!mounted) return;
      setState(() {
        _entries = list;
        if (latest != null) _plan = latest;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _requestJoin() async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    final controller = TextEditingController();
    final msg = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: context.surfaceColor,
        title: Text('Join "${_plan.title}"?'),
        content: TextField(
          controller: controller,
          maxLength: 200,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Intro message for host (optional)',
            hintText: 'Hey! Free after 3 PM and heading that way.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(controller.text),
            child: Text(
              _plan.requireApproval ? 'Send request' : 'Join now',
            ),
          ),
        ],
      ),
    );
    controller.dispose();
    if (msg == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final status = await _planService.requestJoin(_plan.id, message: msg);
      if (!mounted) return;
      showAppSnackBar(
        context,
        status == PlanJoinStatus.accepted
            ? 'You joined the plan! Group chat unlocked.'
            : 'Join request sent to ${_plan.hostName}',
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(e),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runAction(Future<void> Function() op, String toast) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await op();
      if (!mounted) return;
      showAppSnackBar(context, toast);
      await _load();
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(e),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openChat() {
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => PlanChatScreen(
              plan: _plan,
              currentUser: widget.currentUser,
              planService: _planService,
              blockService: _blockService,
            ),
          ),
        )
        .then((_) {
          if (mounted) _load();
        });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accepted = _entries
        .where((e) => e.status == PlanJoinStatus.accepted)
        .toList();
    final pending = _entries
        .where((e) => e.status == PlanJoinStatus.pending)
        .toList();
    final myStatus = _myEntry?.status ?? _plan.myJoinStatus;

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        title: Text(_plan.category.label),
        actions: [
          if (_isHost && !_plan.status.isClosed)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => _runAction(
                      () => _planService.cancelPlan(_plan.id),
                      'Plan cancelled',
                    ),
              child: const Text(
                'Cancel plan',
                style: TextStyle(color: AppColors.error),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  child: ResponsiveCenter(
                    maxWidth: 720,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GlassCard(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Blob3D(
                                    emoji: _plan.category.emoji,
                                    tone: _plan.category.tone,
                                    size: 52,
                                    borderRadius: 16,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _plan.title,
                                          style: textTheme.titleLarge?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          '${_plan.status.label} • ${accepted.isEmpty ? _plan.acceptedCount : accepted.length}/${_plan.maxParticipants} participants',
                                          style: textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(_plan.description, style: textTheme.bodyLarge),
                              const SizedBox(height: 12),
                              Text(
                                'Venue: ${_plan.venueName} (${_plan.area})',
                                style: textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                'When: ${_plan.planDate.day}/${_plan.planDate.month}/${_plan.planDate.year} at ${_plan.planTime}',
                                style: textTheme.bodySmall,
                              ),
                              Text(
                                'Cost: ${_plan.isFree ? 'Free' : _plan.costEstimate} • Audience: ${_plan.audience.label}',
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        if (_isAcceptedMember) ...[
                          InkButton(
                            label: _plan.status.isClosed
                                ? 'View plan group chat (read-only)'
                                : 'Open plan group chat',
                            leadingIcon: Icons.chat_bubble_rounded,
                            onPressed: _openChat,
                          ),
                          const SizedBox(height: 10),
                          if (!_plan.status.isClosed) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _busy ||
                                            _myEntry?.checkedInAt != null
                                        ? null
                                        : () => _runAction(
                                            () => _planService.manualCheckIn(
                                              _plan.id,
                                            ),
                                            'Checked in at ${_plan.venueName}',
                                          ),
                                    icon: const Icon(Icons.location_on_rounded),
                                    label: Text(
                                      _myEntry?.checkedInAt != null
                                          ? 'Checked in'
                                          : 'Check in manually',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: _busy ||
                                            _myEntry?.confirmedMet == true
                                        ? null
                                        : () => _runAction(
                                            () => _planService.confirmWeMet(
                                              _plan.id,
                                            ),
                                            'Confirmed "We met"!',
                                          ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.success,
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: const Icon(Icons.handshake_rounded),
                                    label: Text(
                                      _myEntry?.confirmedMet == true
                                          ? 'Met ✓'
                                          : 'We met',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (!_isHost) ...[
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => _runAction(
                                        () => _planService.leavePlan(_plan.id),
                                        'Left plan',
                                      ),
                                child: const Text(
                                  'Leave plan',
                                  style: TextStyle(color: AppColors.error),
                                ),
                              ),
                            ],
                          ],
                        ] else if (myStatus == PlanJoinStatus.pending) ...[
                          OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _runAction(
                                    () => _planService.cancelJoinRequest(
                                      _plan.id,
                                    ),
                                    'Request cancelled',
                                  ),
                            child: const Text('Pending approval • Cancel request'),
                          ),
                        ] else if (!_plan.status.isClosed &&
                            _plan.status != PlanStatus.full) ...[
                          InkButton(
                            label: _plan.requireApproval
                                ? 'Request to join'
                                : 'Join plan',
                            leadingIcon: Icons.group_add_rounded,
                            isLoading: _busy,
                            onPressed: _busy ? null : _requestJoin,
                          ),
                        ],

                        if (_isHost && pending.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          Text(
                            'Join requests (${pending.length})',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final req in pending)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: GlassCard(
                                padding: const EdgeInsets.all(14),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => UserProfileScreen(
                                      userId: req.userId,
                                      currentUser: widget.currentUser,
                                      blockService: _blockService,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    AvatarBadge(
                                      emoji: req.emojiAvatar,
                                      avatarUrl: req.avatarUrl,
                                      size: 42,
                                      emojiSize: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            req.name,
                                            style: textTheme.titleSmall,
                                          ),
                                          if (req.message.isNotEmpty)
                                            Text(
                                              req.message,
                                              style: textTheme.bodySmall,
                                            ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Decline',
                                      onPressed: _busy
                                          ? null
                                          : () => _runAction(
                                              () => _planService
                                                  .respondToJoinRequest(
                                                    _plan.id,
                                                    req.userId,
                                                    accept: false,
                                                  ),
                                              'Declined ${req.name}',
                                            ),
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        color: AppColors.error,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Accept',
                                      onPressed: _busy
                                          ? null
                                          : () => _runAction(
                                              () => _planService
                                                  .respondToJoinRequest(
                                                    _plan.id,
                                                    req.userId,
                                                    accept: true,
                                                  ),
                                              'Accepted ${req.name}',
                                            ),
                                      icon: const Icon(
                                        Icons.check_circle_rounded,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],

                        const SizedBox(height: 18),
                        Text(
                          'Participants (${accepted.length})',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final member in accepted)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: GlassCard(
                              padding: const EdgeInsets.all(12),
                              onTap: member.userId == widget.currentUser.id
                                  ? null
                                  : () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => UserProfileScreen(
                                          userId: member.userId,
                                          currentUser: widget.currentUser,
                                          blockService: _blockService,
                                        ),
                                      ),
                                    ),
                              child: Row(
                                children: [
                                  AvatarBadge(
                                    emoji: member.emojiAvatar,
                                    avatarUrl: member.avatarUrl,
                                    size: 40,
                                    emojiSize: 18,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          member.userId == _plan.hostId
                                              ? '${member.name} (Host)'
                                              : member.name,
                                          style: textTheme.titleSmall,
                                        ),
                                        Text(
                                          [
                                            member.college,
                                            if (member.checkedInAt != null)
                                              'Checked in',
                                            if (member.confirmedMet) 'Met ✓',
                                          ].join(' • '),
                                          style: textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (_isHost &&
                                      member.userId != widget.currentUser.id &&
                                      !_plan.status.isClosed)
                                    TextButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _runAction(
                                              () => _planService
                                                  .removeParticipant(
                                                    _plan.id,
                                                    member.userId,
                                                  ),
                                              'Removed ${member.name}',
                                            ),
                                      child: const Text(
                                        'Remove',
                                        style: TextStyle(color: AppColors.error),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
