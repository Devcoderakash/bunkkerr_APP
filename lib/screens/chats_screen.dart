import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/conversation.dart';
import '../services/chat_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/conversation_tile.dart';
import '../widgets/design/design_system.dart';
import '../widgets/notification_panel.dart';
import '../widgets/responsive_center.dart';
import 'chat_screen.dart';

/// Shows active campus buddy chats with unread badges and pull-to-refresh.
class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key, this.chatService});

  final ChatService? chatService;

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  late final ChatService _chatService;
  List<Conversation> _conversations = const [];
  bool _isLoading = true;
  bool _isFetching = false;
  bool _pendingReload = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _chatService = widget.chatService ?? const ChatService();
    _chatService.changes.addListener(_onServiceChanged);
    _loadConversations();
  }

  @override
  void dispose() {
    _chatService.changes.removeListener(_onServiceChanged);
    super.dispose();
  }

  void _onServiceChanged() {
    if (!mounted) return;
    if (_isFetching) {
      _pendingReload = true;
      return;
    }
    _loadConversations(showLoadingSpinner: false);
  }

  Future<void> _loadConversations({bool showLoadingSpinner = true}) async {
    if (_isFetching) {
      _pendingReload = true;
      return;
    }
    _isFetching = true;
    if (showLoadingSpinner) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final list = await _chatService.getConversations();
      if (!mounted) return;
      setState(() {
        _conversations = list;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = AppStrings.chatsLoadError;
      });
    } finally {
      _isFetching = false;
      if (_pendingReload && mounted) {
        _pendingReload = false;
        _loadConversations(showLoadingSpinner: false);
      }
    }
  }

  Future<void> _openChat(Conversation conversation) async {
    try {
      await _chatService.markAsRead(conversation.id);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              ChatScreen(conversation: conversation, chatService: _chatService),
        ),
      );
      if (mounted) {
        _loadConversations(showLoadingSpinner: false);
      }
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppStrings.chatOpenError,
        isError: true,
        onRetry: () => _openChat(conversation),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final unread = _chatService.totalUnreadCount;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ResponsiveCenter(
          maxWidth: 760,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.chatsTitle,
                          style: textTheme.headlineLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppStrings.chatsSubtitle,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (unread > 0) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: context.chipTintBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        AppStrings.unreadBadge(unread),
                        style: textTheme.bodySmall?.copyWith(
                          color: context.chipTintFg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  NotificationBellButton(
                    size: 48,
                    onTap: () => showNotificationPanel(context),
                  ),
                ],
              ).animate().fadeIn(duration: 280.ms),
              const SizedBox(height: 18),
              Expanded(child: _buildBody(textTheme)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(TextTheme textTheme) {
    if (_isLoading) {
      return ListView.separated(
        padding: const EdgeInsets.only(bottom: AppTheme.bottomNavClearance),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => SkeletonBox(
          height: 82,
          borderRadius: BorderRadius.circular(AppTheme.radiusBento),
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Mascot(mood: MascotMood.sleepy, size: 70),
            const SizedBox(height: 14),
            Text(
              _errorMessage!,
              style: textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            InkButton(
              label: AppStrings.retry,
              expand: false,
              onPressed: _loadConversations,
            ),
          ],
        ),
      );
    }

    if (_conversations.isEmpty) {
      return RefreshIndicator(
        color: context.accentColor,
        backgroundColor: context.surfaceColor,
        onRefresh: () => _loadConversations(showLoadingSpinner: false),
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppTheme.bottomNavClearance),
          children: [
            SizedBox(height: MediaQuery.sizeOf(context).height * 0.14),
            const Center(child: Mascot(mood: MascotMood.happy, size: 76)),
            const SizedBox(height: 18),
            Text(
              AppStrings.chatsEmptyTitle,
              style: textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                AppStrings.chatsEmptySubtitle,
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: context.accentColor,
      backgroundColor: context.surfaceColor,
      onRefresh: () => _loadConversations(showLoadingSpinner: false),
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: AppTheme.bottomNavClearance),
        itemCount: _conversations.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final conversation = _conversations[index];
          return ConversationTile(
                conversation: conversation,
                onTap: () => _openChat(conversation),
              )
              .animate()
              .fadeIn(delay: (45 * index).ms, duration: 280.ms)
              .slideY(begin: 0.05, end: 0, duration: 280.ms);
        },
      ),
    );
  }
}
