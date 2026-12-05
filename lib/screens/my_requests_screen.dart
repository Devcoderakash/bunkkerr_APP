import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/conversation.dart';
import '../models/mentor_request.dart';
import '../services/block_service.dart';
import '../services/chat_service.dart';
import '../services/senior_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/glass_container.dart';
import '../widgets/gradient_button.dart';
import '../widgets/responsive_center.dart';
import 'chat_screen.dart';
import 'senior_profile_screen.dart';

/// Displays the current user's outgoing 1-on-1 senior chat requests with live status updates.
class MyRequestsScreen extends StatefulWidget {
  const MyRequestsScreen({
    super.key,
    this.seniorService,
    this.chatService,
    this.blockService,
  });

  final SeniorService? seniorService;
  final ChatService? chatService;
  final BlockService? blockService;

  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen> {
  late final SeniorService _seniorService;
  late final ChatService _chatService;
  late final BlockService _blockService;

  Stream<List<MentorRequest>>? _stream;
  String? _openingRequestId;

  @override
  void initState() {
    super.initState();
    _seniorService = widget.seniorService ?? const SeniorService();
    _chatService = widget.chatService ?? const ChatService();
    _blockService = widget.blockService ?? const BlockService();
    _stream = _seniorService.watchMyRequests();
    _blockService.changes.addListener(_onBlockChanged);
  }

  @override
  void dispose() {
    _blockService.changes.removeListener(_onBlockChanged);
    super.dispose();
  }

  void _onBlockChanged() {
    if (mounted) setState(() {});
  }

  void _retry() {
    setState(() {
      _stream = _seniorService.watchMyRequests();
    });
  }

  Future<void> _openChat(MentorRequest req) async {
    if (_openingRequestId != null) return;
    setState(() => _openingRequestId = req.id);
    try {
      final convId = req.conversationId;
      final conversation = (convId != null && convId.isNotEmpty)
          ? Conversation(
              id: convId,
              student: req.senior.toStudent(),
              lastMessage: '',
              lastMessageAt: req.respondedAt ?? req.createdAt,
              unreadCount: 0,
            )
          : await _chatService.startConversationWith(req.senior.toStudent());
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatScreen(
            conversation: conversation,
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
        setState(() => _openingRequestId = null);
      }
    }
  }

  Future<void> _openSenior(MentorRequest req) async {
    try {
      final full = await _seniorService.getSenior(req.otherUserId);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SeniorProfileScreen(
            senior: full ?? req.senior,
            seniorService: _seniorService,
            chatService: _chatService,
            blockService: _blockService,
          ),
        ),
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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: context.bgColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: const Text(AppStrings.myRequestsTitle),
      ),
      body: ThreeDAmbientBackdrop(
        child: SafeArea(
          child: ResponsiveCenter(
            maxWidth: 680,
            child: StreamBuilder<List<MentorRequest>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    itemCount: 3,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, _) => GlassContainer(
                      padding: const EdgeInsets.all(16),
                      blurSigma: 12,
                      tintOpacity: 0.72,
                      borderRadius: BorderRadius.circular(
                        AppTheme.radiusXLarge,
                      ),
                      child: SizedBox(
                        height: 86,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 150,
                              height: 14,
                              decoration: BoxDecoration(
                                color: context.mutedSurface,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              height: 12,
                              decoration: BoxDecoration(
                                color: context.mutedSurface,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.wifi_off_rounded,
                            size: 40,
                            color: context.secondaryText,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            SeniorService.mapServerError(snapshot.error!),
                            style: textTheme.bodyLarge?.copyWith(
                              color: context.secondaryText,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: 170,
                            child: GradientButton(
                              label: AppStrings.retry,
                              onPressed: _retry,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final outgoing = (snapshot.data ?? const <MentorRequest>[])
                    .where(
                      (r) =>
                          r.direction == MentorRequestDirection.outgoing &&
                          !_blockService.isBlocked(r.otherUserId),
                    )
                    .toList();

                if (outgoing.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const ThreeDEmojiBadge(
                            emoji: '✉️',
                            size: 64,
                            emojiSize: 30,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            AppStrings.noOutgoingRequestsEmpty,
                            style: textTheme.bodyLarge?.copyWith(
                              color: context.secondaryText,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  itemCount: outgoing.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final req = outgoing[index];
                    return _OutgoingRequestCard(
                          request: req,
                          isOpeningChat: _openingRequestId == req.id,
                          onOpenSenior: () => _openSenior(req),
                          onOpenChat: () => _openChat(req),
                        )
                        .animate()
                        .fadeIn(delay: (index * 45).ms, duration: 220.ms)
                        .slideY(begin: 0.04, end: 0);
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _OutgoingRequestCard extends StatelessWidget {
  const _OutgoingRequestCard({
    required this.request,
    required this.isOpeningChat,
    required this.onOpenSenior,
    required this.onOpenChat,
  });

  final MentorRequest request;
  final bool isOpeningChat;
  final VoidCallback onOpenSenior;
  final VoidCallback onOpenChat;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (badgeLabel, badgeBg, badgeFg) = switch (request.status) {
      MentorRequestStatus.pending => (
        AppStrings.statusPending,
        context.chipTintBg,
        context.chipTintFg,
      ),
      MentorRequestStatus.accepted => (
        AppStrings.statusAccepted,
        context.successTintBg,
        AppColors.success,
      ),
      MentorRequestStatus.declined => (
        AppStrings.statusDeclined,
        AppColors.error.withValues(alpha: 0.14),
        AppColors.error,
      ),
    };

    final yearLabel = AppStrings.formatAcademicYear(request.otherYear);

    return GlassContainer(
      padding: const EdgeInsets.all(16),
      blurSigma: 16,
      tintOpacity: 0.85,
      borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onOpenSenior,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: context.mutedSurface,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      request.otherEmoji,
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          request.otherName,
                          style: textTheme.titleMedium?.copyWith(
                            color: context.primaryText,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          yearLabel,
                          style: textTheme.bodySmall?.copyWith(
                            color: context.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeLabel,
                      style: textTheme.labelSmall?.copyWith(
                        color: badgeFg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            request.message,
            style: textTheme.bodyMedium?.copyWith(
              color: context.primaryText,
              height: 1.4,
            ),
          ),
          if (request.status == MentorRequestStatus.accepted) ...[
            const SizedBox(height: 14),
            GradientButton(
              label: AppStrings.openChatButton,
              trailingIcon: Icons.chat_bubble_rounded,
              isLoading: isOpeningChat,
              onPressed: onOpenChat,
            ),
          ],
        ],
      ),
    );
  }
}
