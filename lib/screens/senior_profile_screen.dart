import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/conversation.dart';
import '../models/mentor_request.dart';
import '../models/senior.dart';
import '../models/senior_topic.dart';
import '../services/block_service.dart';
import '../services/chat_service.dart';
import '../services/senior_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/glass_container.dart';
import '../widgets/gradient_button.dart';
import '../widgets/report_sheet.dart';
import '../widgets/responsive_center.dart';
import 'chat_screen.dart';

/// Detailed profile of a senior mentor with live Request Chat status, Report, and Block actions.
class SeniorProfileScreen extends StatefulWidget {
  const SeniorProfileScreen({
    super.key,
    required this.senior,
    this.seniorService,
    this.chatService,
    this.blockService,
  });

  final Senior senior;
  final SeniorService? seniorService;
  final ChatService? chatService;
  final BlockService? blockService;

  @override
  State<SeniorProfileScreen> createState() => _SeniorProfileScreenState();
}

class _SeniorProfileScreenState extends State<SeniorProfileScreen> {
  late final SeniorService _seniorService;
  late final ChatService _chatService;
  late final BlockService _blockService;

  StreamSubscription<List<MentorRequest>>? _requestsSub;
  MentorRequest? _request;
  bool _isOpeningChat = false;

  @override
  void initState() {
    super.initState();
    _seniorService = widget.seniorService ?? const SeniorService();
    _chatService = widget.chatService ?? const ChatService();
    _blockService = widget.blockService ?? const BlockService();
    _requestsSub = _seniorService.watchMyRequests().listen(
      _onRequestsUpdated,
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _requestsSub?.cancel();
    super.dispose();
  }

  void _onRequestsUpdated(List<MentorRequest> requests) {
    if (!mounted) return;
    MentorRequest? matching;
    for (final r in requests) {
      final isOutgoingMatch =
          r.direction == MentorRequestDirection.outgoing &&
          (r.mentorId == widget.senior.id || r.otherUserId == widget.senior.id);
      if (isOutgoingMatch) {
        matching = r;
        break;
      }
    }
    setState(() {
      _request = matching;
    });
  }

  Future<void> _openRequestSheet() async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RequestChatSheet(
        seniorName: widget.senior.name,
        seniorId: widget.senior.id,
        seniorService: _seniorService,
        hostContext: context,
      ),
    );
    if (!mounted || sent != true) return;
    try {
      final latest = await _seniorService.getMyRequests();
      _onRequestsUpdated(latest);
    } catch (_) {
      // Realtime stream also delivers update cleanly.
    }
  }

  Future<void> _openChat() async {
    if (_isOpeningChat) return;
    setState(() => _isOpeningChat = true);
    try {
      final convId = _request?.conversationId;
      final conv = (convId != null && convId.isNotEmpty)
          ? Conversation(
              id: convId,
              student: widget.senior.toStudent(),
              lastMessage: '',
              lastMessageAt: _request?.respondedAt ?? DateTime.now(),
              unreadCount: 0,
            )
          : await _chatService.startConversationWith(widget.senior.toStudent());
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatScreen(
            conversation: conv,
            chatService: _chatService,
            blockService: _blockService,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, AppStrings.chatStartError, isError: true);
    } finally {
      if (mounted) {
        setState(() => _isOpeningChat = false);
      }
    }
  }

  Future<void> _handleReport() async {
    final reason = await showReportReasonSheet(
      context,
      targetLabel: widget.senior.name,
    );
    if (!mounted || reason == null) return;
    try {
      await _seniorService.reportContent(
        type: 'mentor',
        id: widget.senior.id,
        reason: reason,
      );
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppStrings.seniorReportToast(widget.senior.name),
      );
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SeniorService.mapServerError(error),
        isError: true,
      );
    }
  }

  Future<void> _handleBlock() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
        ),
        title: Text(AppStrings.blockStudentTitle(widget.senior.name)),
        content: const Text(AppStrings.blockSeniorBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              AppStrings.cancel,
              style: TextStyle(color: context.primaryText),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.blockMenuItem),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await _blockService.blockUser(widget.senior.toStudent());
    await _chatService.removeConversationByStudentId(widget.senior.id);
    _seniorService.notifyChanged();
    if (!mounted) return;
    showAppSnackBar(
      context,
      AppStrings.studentBlockedToast(widget.senior.name),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final senior = widget.senior;
    final dark = context.isDark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: context.primaryText,
        elevation: 0,
        title: Text(senior.name),
        actions: [
          PopupMenuButton<String>(
            color: context.surfaceColor,
            icon: Icon(Icons.more_vert_rounded, color: context.primaryText),
            onSelected: (value) {
              if (value == 'report') _handleReport();
              if (value == 'block') _handleBlock();
            },
            itemBuilder: (_) => const [
              PopupMenuItem<String>(
                value: 'report',
                child: Text(AppStrings.reportMenuItem),
              ),
              PopupMenuItem<String>(
                value: 'block',
                child: Text(
                  AppStrings.blockMenuItem,
                  style: TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ),
        ],
      ),
      body: ThreeDAmbientBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: ResponsiveCenter(
                    maxWidth: 640,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GlassContainer(
                          padding: const EdgeInsets.all(20),
                          blurSigma: 18,
                          tintOpacity: 0.86,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusXLarge,
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: AppColors.accentGradient,
                                ),
                                child: Container(
                                  width: 90,
                                  height: 90,
                                  decoration: BoxDecoration(
                                    color: context.surfaceColor,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    senior.emojiAvatar,
                                    style: const TextStyle(fontSize: 44),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      senior.name,
                                      style: textTheme.headlineMedium,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  if (senior.isVerified) ...[
                                    const SizedBox(width: 6),
                                    Icon(
                                      Icons.verified_rounded,
                                      color: context.accentColor,
                                      size: 20,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${senior.branch} • ${AppStrings.formatAcademicYear(senior.year)} • ${senior.college}',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: context.secondaryText,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              if (senior.isVerified ||
                                  senior.isAvailableNow) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    if (senior.isVerified)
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
                                          AppStrings.verifiedSeniorBadge,
                                          style: textTheme.bodySmall?.copyWith(
                                            color: context.chipTintFg,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    if (senior.isAvailableNow)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: context.successTintBg,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 7,
                                              height: 7,
                                              decoration: const BoxDecoration(
                                                color: AppColors.success,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              AppStrings.availableNow,
                                              style: textTheme.bodySmall
                                                  ?.copyWith(
                                                    color: AppColors.success,
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 12,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 16),
                              Text(
                                senior.bio,
                                style: textTheme.bodyLarge?.copyWith(
                                  color: context.primaryText,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: _SeniorStatPill(
                                      icon: Icons.schedule_rounded,
                                      label: AppStrings.availabilityLabel,
                                      value: senior.availability,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _SeniorStatPill(
                                      icon: Icons.volunteer_activism_rounded,
                                      label: 'Mentoring',
                                      value: AppStrings.helpedJuniors(
                                        senior.helpedCount,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ).animate().fadeIn(duration: 240.ms),
                        const SizedBox(height: 14),
                        GlassContainer(
                          padding: const EdgeInsets.all(18),
                          blurSigma: 16,
                          tintOpacity: 0.84,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusLarge,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.canHelpWithTitle,
                                style: textTheme.titleMedium,
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: senior.topics.map((topic) {
                                  final colors = topic.gradientColors;
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          colors.first.withValues(
                                            alpha: dark ? 0.25 : 0.14,
                                          ),
                                          colors.last.withValues(
                                            alpha: dark ? 0.16 : 0.08,
                                          ),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        AppTheme.radiusMedium,
                                      ),
                                      border: Border.all(
                                        color: colors.first.withValues(
                                          alpha: 0.35,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      '${topic.emoji} ${topic.label}',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: context.primaryText,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ).animate().fadeIn(delay: 60.ms, duration: 240.ms),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: context.mutedSurface.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusMedium,
                            ),
                            border: Border.all(color: context.borderColor),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.shield_outlined,
                                size: 18,
                                color: context.accentColor,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  AppStrings.seniorSafetyNote,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: context.secondaryText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: BoxDecoration(
                  color: context.surfaceColor.withValues(alpha: 0.94),
                  border: Border(top: BorderSide(color: context.borderColor)),
                ),
                child: SafeArea(
                  top: false,
                  child: ResponsiveCenter(
                    maxWidth: 640,
                    child: _buildStickyCta(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStickyCta(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final req = _request;
    if (req == null) {
      return GradientButton(
        label: AppStrings.requestChatButton,
        trailingIcon: Icons.chat_bubble_outline_rounded,
        onPressed: _openRequestSheet,
      );
    }

    if (req.status == MentorRequestStatus.pending) {
      return Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: context.chipTintBg,
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          border: Border.all(color: context.accentColor.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: context.chipTintFg,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                AppStrings.requestSentBanner,
                style: textTheme.bodyMedium?.copyWith(
                  color: context.chipTintFg,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );
    }

    if (req.status == MentorRequestStatus.accepted) {
      return GradientButton(
        label: AppStrings.openChatButton,
        trailingIcon: Icons.chat_bubble_rounded,
        isLoading: _isOpeningChat,
        onPressed: _openChat,
      );
    }

    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      alignment: Alignment.center,
      child: Text(
        AppStrings.requestDeclinedBanner,
        style: textTheme.bodyMedium?.copyWith(color: context.secondaryText),
      ),
    );
  }
}

class _SeniorStatPill extends StatelessWidget {
  const _SeniorStatPill({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: context.mutedSurface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: context.accentColor),
              const SizedBox(width: 5),
              Text(
                label,
                style: textTheme.bodySmall?.copyWith(
                  color: context.secondaryText,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: textTheme.bodyMedium?.copyWith(
              color: context.primaryText,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _RequestChatSheet extends StatefulWidget {
  const _RequestChatSheet({
    required this.seniorName,
    required this.seniorId,
    required this.seniorService,
    required this.hostContext,
  });

  final String seniorName;
  final String seniorId;
  final SeniorService seniorService;
  final BuildContext hostContext;

  @override
  State<_RequestChatSheet> createState() => _RequestChatSheetState();
}

class _RequestChatSheetState extends State<_RequestChatSheet> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSending) return;
    if (!_formKey.currentState!.validate()) return;

    HapticFeedback.mediumImpact();
    setState(() => _isSending = true);
    try {
      await widget.seniorService.sendMentorRequest(
        widget.seniorId,
        _controller.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSending = false);
      if (widget.hostContext.mounted) {
        showAppSnackBar(
          widget.hostContext,
          SeniorService.mapServerError(error),
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 24, 12, bottomInset + 12),
      child: SingleChildScrollView(
        child: GlassContainer(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          blurSigma: 22,
          tintOpacity: 0.94,
          borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
          child: SafeArea(
            top: false,
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.borderColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${AppStrings.requestChatButton} • ${widget.seniorName}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _controller,
                    maxLength: 150,
                    minLines: 2,
                    maxLines: 4,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    cursorColor: context.accentColor,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: context.primaryText),
                    decoration: InputDecoration(
                      hintText: AppStrings.requestChatHint,
                      fillColor: context.mutedSurface,
                    ),
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.isEmpty) {
                        return 'Write a quick note for ${widget.seniorName}';
                      }
                      return SeniorService.validateSafety(trimmed);
                    },
                  ),
                  const SizedBox(height: 12),
                  GradientButton(
                    label: AppStrings.sendRequestButton,
                    isLoading: _isSending,
                    onPressed: _submit,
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
