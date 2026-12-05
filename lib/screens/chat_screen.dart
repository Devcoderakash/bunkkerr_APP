import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/conversation.dart';
import '../models/message.dart';
import '../services/block_service.dart';
import '../services/chat_service.dart';
import '../services/social_service.dart';
import '../services/supabase_config.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/avatar_badge.dart';
import '../widgets/glass_container.dart';
import '../widgets/message_bubble.dart';
import '../widgets/report_sheet.dart';
import '../widgets/responsive_center.dart';

/// One-to-one chat screen with light lavender canvas, safety banner, auto-reply, and block menu.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.conversation,
    this.chatService,
    this.blockService,
  });

  final Conversation conversation;
  final ChatService? chatService;
  final BlockService? blockService;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final ChatService _chatService;
  late final BlockService _blockService;
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  late final FocusNode _inputFocusNode;

  List<Message> _messages = const [];
  bool _isLoading = true;
  bool _isSending = false;
  bool _isTyping = false;
  bool _hasText = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _chatService = widget.chatService ?? const ChatService();
    _blockService = widget.blockService ?? const BlockService();
    _inputFocusNode = FocusNode(
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent &&
            (event.logicalKey == LogicalKeyboardKey.enter ||
                event.logicalKey == LogicalKeyboardKey.numpadEnter) &&
            !HardwareKeyboard.instance.isShiftPressed) {
          _handleSend();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
    );
    _messageController.addListener(() {
      final hasText = _messageController.text.trim().isNotEmpty;
      if (hasText != _hasText) {
        setState(() => _hasText = hasText);
      }
    });
    _chatService.changes.addListener(_onRealtimeChatChange);
    _initChat();
  }

  @override
  void dispose() {
    _chatService.changes.removeListener(_onRealtimeChatChange);
    _inputFocusNode.dispose();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _onRealtimeChatChange() async {
    if (!mounted || !SupabaseConfig.isEnabled || _isLoading) return;
    try {
      final msgs = await _chatService.getMessages(widget.conversation.id);
      await _chatService.markAsRead(widget.conversation.id);
      if (!mounted) return;
      final hadMore = msgs.length > _messages.length;
      setState(() => _messages = msgs);
      if (hadMore) _scrollToBottom();
    } catch (_) {
      // Ignore transient realtime refresh errors.
    }
  }

  Future<void> _initChat() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final msgs = await _chatService.getMessages(widget.conversation.id);
      await _chatService.markAsRead(widget.conversation.id);
      if (!mounted) return;
      setState(() {
        _messages = msgs;
        _isLoading = false;
      });
      _scrollToBottom();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _errorMessage == null) {
          _inputFocusNode.requestFocus();
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = AppStrings.messagesLoadError;
      });
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _handleSend() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    HapticFeedback.selectionClick();
    _messageController.clear();
    _inputFocusNode.requestFocus();
    setState(() => _isSending = true);

    try {
      final sent = await _chatService.sendMessage(widget.conversation.id, text);
      if (!mounted) return;
      setState(() {
        _messages = [..._messages, sent];
        _isSending = false;
        _isTyping = !SupabaseConfig.isEnabled;
      });
      _scrollToBottom();

      // Simulate auto-reply in offline demo mode; Supabase mode receives real replies via Realtime.
      final reply = await _chatService.simulateAutoReply(
        widget.conversation.id,
      );
      if (!mounted) return;
      setState(() {
        _isTyping = false;
        if (reply != null) {
          _messages = [..._messages, reply];
        }
      });
      _scrollToBottom();
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSending = false;
          _isTyping = false;
        });
        showAppSnackBar(
          context,
          AppStrings.messageSendError,
          isError: true,
          onRetry: () {
            _messageController.text = text;
            _handleSend();
          },
        );
      }
    }
  }

  Future<void> _handleReport() async {
    final student = widget.conversation.student;
    final reason = await showReportReasonSheet(
      context,
      targetLabel: student.name,
    );
    if (!mounted || reason == null) return;
    try {
      await const SocialService().reportUser(student.id, reason);
      if (!mounted) return;
      showAppSnackBar(context, AppStrings.reportChatToast);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: 'Could not submit report right now.',
        ),
        isError: true,
      );
    }
  }

  Future<void> _handleBlock() async {
    final student = widget.conversation.student;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
        ),
        title: Text(AppStrings.blockStudentTitle(student.name)),
        content: const Text(AppStrings.blockChatBody),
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

    try {
      await _blockService.blockUser(student);
      await _chatService.removeConversation(widget.conversation.id);
      if (!mounted) return;

      showAppSnackBar(context, AppStrings.studentBlockedToast(student.name));
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppStrings.blockError,
        isError: true,
        onRetry: _handleBlock,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final student = widget.conversation.student;

    return Scaffold(
      backgroundColor: context.chatCanvasColor,
      appBar: AppBar(
        backgroundColor: context.surfaceColor,
        elevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            Semantics(
              label: '${student.name} avatar',
              child: AvatarBadge(
                emoji: student.emojiAvatar,
                avatarUrl: student.avatarUrl,
                size: 38,
                emojiSize: 20,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    student.name,
                    style: textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${student.college} • ${AppStrings.formatAcademicYear(student.year)}',
                    style: textTheme.bodySmall?.copyWith(
                      color: context.secondaryText,
                      fontSize: 11.5,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            color: context.surfaceColor,
            icon: Icon(Icons.more_vert_rounded, color: context.primaryText),
            onSelected: (value) {
              if (value == 'report') {
                _handleReport();
              } else if (value == 'block') {
                _handleBlock();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem<String>(
                value: 'report',
                child: Text(AppStrings.reportMenuItem),
              ),
              PopupMenuItem<String>(
                value: 'block',
                child: Text(AppStrings.blockMenuItem),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 760,
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  border: Border.all(
                    color: context.borderColor.withValues(alpha: 0.7),
                  ),
                  boxShadow: context.adaptiveShadow,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      color: context.accentColor,
                      size: 16,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        AppStrings.chatSafetyBanner,
                        style: textTheme.bodySmall?.copyWith(
                          color: context.secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _isLoading
                    ? Center(
                        child: CircularProgressIndicator(
                          color: context.accentColor,
                        ),
                      )
                    : _errorMessage != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_errorMessage!, style: textTheme.bodyLarge),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: _initChat,
                              child: const Text(AppStrings.retry),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        controller: _scrollController,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        itemCount: _messages.length + (_isTyping ? 1 : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          if (_isTyping && index == _messages.length) {
                            return Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: context.surfaceColor,
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusLarge,
                                  ),
                                  border: Border.all(
                                    color: context.borderColor.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                  boxShadow: context.adaptiveShadow,
                                ),
                                child: Text(
                                  AppStrings.typingIndicator,
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ).animate().fadeIn(duration: 200.ms),
                            );
                          }

                          final msg = _messages[index];
                          final isMine =
                              msg.senderId == _chatService.currentUserSenderId;
                          return MessageBubble(message: msg, isMine: isMine)
                              .animate()
                              .fadeIn(duration: 200.ms)
                              .slideY(begin: 0.08, end: 0, duration: 200.ms);
                        },
                      ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _inputFocusNode.requestFocus,
                child: GlassContainer(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  blurSigma: 18,
                  tintOpacity: 0.88,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppTheme.radiusLarge),
                  ),
                  borderColor: context.borderColor.withValues(alpha: 0.9),
                  boxShadow: context.adaptiveShadow,
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          focusNode: _inputFocusNode,
                          autofocus: true,
                          keyboardType: TextInputType.text,
                          minLines: 1,
                          maxLines: 4,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _handleSend(),
                          cursorColor: context.accentColor,
                          style: textTheme.bodyLarge?.copyWith(
                            color: context.primaryText,
                          ),
                          decoration: InputDecoration(
                            hintText: AppStrings.messageInputHint,
                            hintStyle: textTheme.bodyMedium?.copyWith(
                              color: context.secondaryText,
                            ),
                            fillColor: context.mutedSurface,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide(
                                color: context.borderColor.withValues(
                                  alpha: 0.6,
                                ),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide(
                                color: context.accentColor,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: _hasText && !_isSending ? 1.0 : 0.45,
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: context.inkBg,
                            shape: BoxShape.circle,
                            boxShadow: _hasText ? context.adaptiveShadow : null,
                          ),
                          child: IconButton(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            tooltip: 'Send message',
                            onPressed: _hasText && !_isSending
                                ? _handleSend
                                : null,
                            icon: Icon(
                              Icons.send_rounded,
                              color: context.onInkFg,
                              size: 20,
                            ),
                          ),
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
    );
  }
}
