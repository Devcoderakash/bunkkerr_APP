import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/conversation.dart';
import '../models/mentor_request.dart';
import '../models/mentor_status.dart';
import '../services/block_service.dart';
import '../services/chat_service.dart';
import '../services/senior_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/glass_container.dart';
import '../widgets/gradient_button.dart';
import '../widgets/responsive_center.dart';
import 'chat_screen.dart';

/// Approved mentors inbox for accepting or declining junior 1-on-1 chat requests.
class MentorInboxScreen extends StatefulWidget {
  const MentorInboxScreen({
    super.key,
    this.seniorService,
    this.chatService,
    this.blockService,
  });

  final SeniorService? seniorService;
  final ChatService? chatService;
  final BlockService? blockService;

  @override
  State<MentorInboxScreen> createState() => _MentorInboxScreenState();
}

class _MentorInboxScreenState extends State<MentorInboxScreen> {
  late final SeniorService _seniorService;
  late final ChatService _chatService;
  late final BlockService _blockService;

  Stream<List<MentorRequest>>? _stream;
  bool _isCheckingMentor = true;
  bool _isApprovedMentor = false;
  String? _statusError;
  final Set<String> _respondingIds = <String>{};

  @override
  void initState() {
    super.initState();
    _seniorService = widget.seniorService ?? const SeniorService();
    _chatService = widget.chatService ?? const ChatService();
    _blockService = widget.blockService ?? const BlockService();
    _blockService.changes.addListener(_onBlockChanged);
    _verifyMentorRole();
  }

  @override
  void dispose() {
    _blockService.changes.removeListener(_onBlockChanged);
    super.dispose();
  }

  void _onBlockChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _verifyMentorRole() async {
    setState(() {
      _isCheckingMentor = true;
      _statusError = null;
    });
    try {
      final profile = await _seniorService.getMyMentorStatus();
      if (!mounted) return;
      final approved = profile.status == MentorStatus.approved;
      setState(() {
        _isApprovedMentor = approved;
        _isCheckingMentor = false;
        if (approved) {
          _stream = _seniorService.watchMyRequests();
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isCheckingMentor = false;
        _statusError = SeniorService.mapServerError(error);
      });
    }
  }

  Future<void> _respond(MentorRequest req, bool accept) async {
    if (_respondingIds.contains(req.id)) return;
    HapticFeedback.mediumImpact();
    setState(() => _respondingIds.add(req.id));
    try {
      final convId = await _seniorService.respondToRequest(req.id, accept);
      if (!mounted) return;
      if (accept && convId != null && convId.isNotEmpty) {
        await _openConversation(req, convId);
      } else if (accept) {
        final conv = await _chatService.startConversationWith(
          req.senior.toStudent(),
        );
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
      }
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SeniorService.mapServerError(error),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _respondingIds.remove(req.id));
      }
    }
  }

  Future<void> _openConversation(MentorRequest req, String convId) async {
    final conv = Conversation(
      id: convId,
      student: req.senior.toStudent(),
      lastMessage: '',
      lastMessageAt: req.respondedAt ?? req.createdAt,
      unreadCount: 0,
    );
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(
          conversation: conv,
          chatService: _chatService,
          blockService: _blockService,
        ),
      ),
    );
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
        title: const Text(AppStrings.mentorInboxTitle),
      ),
      body: ThreeDAmbientBackdrop(
        child: SafeArea(
          child: ResponsiveCenter(
            maxWidth: 680,
            child: _isCheckingMentor
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        SkeletonBox(
                          height: 118,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusBento,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SkeletonBox(
                          height: 118,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusBento,
                          ),
                        ),
                      ],
                    ),
                  )
                : _statusError != null
                ? _InboxErrorState(
                    message: _statusError!,
                    onRetry: _verifyMentorRole,
                  )
                : !_isApprovedMentor
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: GlassContainer(
                        padding: const EdgeInsets.all(24),
                        blurSigma: 16,
                        tintOpacity: 0.85,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusXLarge,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const ThreeDEmojiBadge(
                              emoji: '🔒',
                              size: 64,
                              emojiSize: 30,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              AppStrings.notAMentorError,
                              style: textTheme.titleMedium?.copyWith(
                                color: context.primaryText,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : StreamBuilder<List<MentorRequest>>(
                    stream: _stream,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              SkeletonBox(
                                height: 118,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusBento,
                                ),
                              ),
                              const SizedBox(height: 12),
                              SkeletonBox(
                                height: 118,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusBento,
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      if (snapshot.hasError) {
                        return _InboxErrorState(
                          message: SeniorService.mapServerError(
                            snapshot.error!,
                          ),
                          onRetry: () {
                            setState(() {
                              _stream = _seniorService.watchMyRequests();
                            });
                          },
                        );
                      }

                      final incoming =
                          (snapshot.data ?? const <MentorRequest>[])
                              .where(
                                (r) =>
                                    r.direction ==
                                        MentorRequestDirection.incoming &&
                                    !_blockService.isBlocked(r.otherUserId),
                              )
                              .toList();

                      if (incoming.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const ThreeDEmojiBadge(
                                  emoji: '📥',
                                  size: 64,
                                  emojiSize: 30,
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  AppStrings.noIncomingRequestsEmpty,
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
                        itemCount: incoming.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final req = incoming[index];
                          final isBusy = _respondingIds.contains(req.id);
                          return _InboxRequestCard(
                                request: req,
                                isBusy: isBusy,
                                onAccept: () => _respond(req, true),
                                onDecline: () => _respond(req, false),
                                onOpenChat: () {
                                  final convId = req.conversationId;
                                  if (convId != null && convId.isNotEmpty) {
                                    _openConversation(req, convId);
                                  }
                                },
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

class _InboxRequestCard extends StatelessWidget {
  const _InboxRequestCard({
    required this.request,
    required this.isBusy,
    required this.onAccept,
    required this.onDecline,
    required this.onOpenChat,
  });

  final MentorRequest request;
  final bool isBusy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onOpenChat;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final yearText = AppStrings.formatAcademicYear(request.otherYear);

    return GlassContainer(
      padding: const EdgeInsets.all(16),
      blurSigma: 16,
      tintOpacity: 0.86,
      borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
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
                      yearText,
                      style: textTheme.bodySmall?.copyWith(
                        color: context.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              if (request.status != MentorRequestStatus.pending)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: request.status == MentorRequestStatus.accepted
                        ? context.successTintBg
                        : AppColors.error.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    request.status == MentorRequestStatus.accepted
                        ? AppStrings.statusAccepted
                        : AppStrings.statusDeclined,
                    style: textTheme.labelSmall?.copyWith(
                      color: request.status == MentorRequestStatus.accepted
                          ? AppColors.success
                          : AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            request.message,
            style: textTheme.bodyMedium?.copyWith(
              color: context.primaryText,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          if (request.status == MentorRequestStatus.pending)
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    button: true,
                    label:
                        '${AppStrings.declineRequestButton} ${request.otherName}',
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: context.primaryText,
                        side: BorderSide(color: context.borderColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusLarge,
                          ),
                        ),
                      ),
                      onPressed: isBusy ? null : onDecline,
                      child: const Text(AppStrings.declineRequestButton),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: GradientButton(
                    label: AppStrings.acceptRequestButton,
                    isLoading: isBusy,
                    onPressed: onAccept,
                  ),
                ),
              ],
            )
          else if (request.status == MentorRequestStatus.accepted)
            GradientButton(
              label: AppStrings.openChatButton,
              trailingIcon: Icons.chat_bubble_rounded,
              onPressed: onOpenChat,
            ),
        ],
      ),
    );
  }
}

class _InboxErrorState extends StatelessWidget {
  const _InboxErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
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
              message,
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
                onPressed: onRetry,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
