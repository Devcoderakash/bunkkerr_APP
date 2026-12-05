import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_user.dart';
import '../models/conversation.dart';
import '../models/plan_type.dart';
import '../models/story.dart';
import '../models/student.dart';
import '../services/block_service.dart';
import '../services/chat_service.dart';
import '../services/story_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/avatar_badge.dart';
import '../widgets/design/design_system.dart';
import '../widgets/report_sheet.dart';
import '../widgets/responsive_center.dart';
import 'chat_screen.dart';
import 'user_profile_screen.dart';

/// Full-screen 24h campus story viewer with progress bars, reactions,
/// owner-only viewer list, reply-to-chat integration, report & delete.
class StoryViewerScreen extends StatefulWidget {
  const StoryViewerScreen({
    super.key,
    required this.groups,
    required this.initialGroupIndex,
    required this.currentUser,
    this.storyService,
    this.chatService,
    this.blockService,
  });

  final List<StoryAuthorGroup> groups;
  final int initialGroupIndex;
  final AppUser currentUser;
  final StoryService? storyService;
  final ChatService? chatService;
  final BlockService? blockService;

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen>
    with SingleTickerProviderStateMixin {
  late final StoryService _storyService;
  late final ChatService _chatService;
  late final BlockService _blockService;
  late final AnimationController _progressController;
  final _replyController = TextEditingController();
  final _replyFocusNode = FocusNode();

  late List<StoryAuthorGroup> _groups;
  late int _groupIndex;
  int _storyIndex = 0;
  bool _sendingReply = false;
  bool _deleting = false;
  bool _mutatingReaction = false;

  CampusStory get _currentStory => _groups[_groupIndex].stories[_storyIndex];
  StoryAuthorGroup get _currentGroup => _groups[_groupIndex];
  bool get _isOwner => _currentGroup.authorId == widget.currentUser.id;

  @override
  void initState() {
    super.initState();
    _storyService = widget.storyService ?? const StoryService();
    _chatService = widget.chatService ?? const ChatService();
    _blockService = widget.blockService ?? const BlockService();
    _groups = List<StoryAuthorGroup>.from(widget.groups);
    _groupIndex = widget.initialGroupIndex.clamp(0, _groups.length - 1);
    final stories = _groups[_groupIndex].stories;
    final firstUnseen = stories.indexWhere((s) => !s.hasViewed);
    _storyIndex = firstUnseen == -1 ? 0 : firstUnseen;

    _progressController =
        AnimationController(vsync: this, duration: const Duration(seconds: 6))
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) {
              _nextStory();
            }
          });
    _replyFocusNode.addListener(_onReplyFocusChanged);
    _startCurrentStory();
  }

  @override
  void dispose() {
    _replyFocusNode.removeListener(_onReplyFocusChanged);
    _replyFocusNode.dispose();
    _replyController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  void _onReplyFocusChanged() {
    if (_replyFocusNode.hasFocus) {
      _progressController.stop();
    } else if (mounted) {
      _progressController.forward();
    }
  }

  void _startCurrentStory() {
    if (_groups.isEmpty) return;
    _progressController.forward(from: 0);
    final story = _currentStory;
    if (!story.hasViewed && !_isOwner) {
      _markViewedLocally(story.id);
      unawaited(_storyService.recordView(story.id).catchError((_) {}));
    }
  }

  void _markViewedLocally(String storyId) {
    final group = _groups[_groupIndex];
    final updatedStories = [
      for (final s in group.stories)
        if (s.id == storyId) s.copyWith(hasViewed: true) else s,
    ];
    _groups[_groupIndex] = StoryAuthorGroup(
      authorId: group.authorId,
      authorName: group.authorName,
      authorHandle: group.authorHandle,
      authorEmoji: group.authorEmoji,
      authorAvatarUrl: group.authorAvatarUrl,
      authorCollege: group.authorCollege,
      authorVerified: group.authorVerified,
      isOwn: group.isOwn,
      stories: updatedStories,
    );
  }

  void _nextStory() {
    if (!mounted || _groups.isEmpty) return;
    if (_storyIndex + 1 < _currentGroup.stories.length) {
      setState(() => _storyIndex++);
      _startCurrentStory();
    } else if (_groupIndex + 1 < _groups.length) {
      setState(() {
        _groupIndex++;
        final nextStories = _groups[_groupIndex].stories;
        final unseen = nextStories.indexWhere((s) => !s.hasViewed);
        _storyIndex = unseen == -1 ? 0 : unseen;
      });
      _startCurrentStory();
    } else {
      Navigator.of(context).pop();
    }
  }

  void _previousStory() {
    if (!mounted || _groups.isEmpty) return;
    if (_storyIndex > 0) {
      setState(() => _storyIndex--);
      _startCurrentStory();
    } else if (_groupIndex > 0) {
      setState(() {
        _groupIndex--;
        _storyIndex = _groups[_groupIndex].stories.length - 1;
      });
      _startCurrentStory();
    } else {
      _startCurrentStory();
    }
  }

  void _updateStoryInPlace(CampusStory updated) {
    final g = _groups[_groupIndex];
    _groups[_groupIndex] = StoryAuthorGroup(
      authorId: g.authorId,
      authorName: g.authorName,
      authorHandle: g.authorHandle,
      authorEmoji: g.authorEmoji,
      authorAvatarUrl: g.authorAvatarUrl,
      authorCollege: g.authorCollege,
      authorVerified: g.authorVerified,
      isOwn: g.isOwn,
      stories: [
        for (final s in g.stories) if (s.id == updated.id) updated else s,
      ],
    );
  }

  Future<void> _handleReact(String emoji) async {
    if (_isOwner || _mutatingReaction) return;
    HapticFeedback.selectionClick();
    final current = _currentStory;
    final previousReaction = current.myReaction;
    final isToggleOff = previousReaction == emoji;

    final nextCounts = Map<String, int>.from(current.reactionCounts);
    if (previousReaction != null && nextCounts.containsKey(previousReaction)) {
      final dec = (nextCounts[previousReaction]! - 1).clamp(0, 9999);
      if (dec == 0) {
        nextCounts.remove(previousReaction);
      } else {
        nextCounts[previousReaction] = dec;
      }
    }
    if (!isToggleOff) {
      nextCounts[emoji] = (nextCounts[emoji] ?? 0) + 1;
    }

    setState(() {
      _mutatingReaction = true;
      _updateStoryInPlace(
        current.copyWith(
          myReaction: isToggleOff ? null : emoji,
          clearMyReaction: isToggleOff,
          reactionCounts: nextCounts,
        ),
      );
    });

    try {
      await _storyService.reactToStory(current.id, emoji);
      if (!mounted) return;
      setState(() => _mutatingReaction = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _mutatingReaction = false;
        _updateStoryInPlace(current);
      });
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: 'Could not react to story right now.',
        ),
        isError: true,
      );
    }
  }

  Future<void> _handleReply() async {
    final text = _replyController.text.trim();
    if (text.isEmpty || _sendingReply || _isOwner) return;
    final story = _currentStory;

    setState(() => _sendingReply = true);
    try {
      final result = await _storyService.replyToStory(story: story, text: text);
      if (!mounted) return;
      _replyController.clear();
      _replyFocusNode.unfocus();
      setState(() => _sendingReply = false);

      final peer = Student(
        id: story.authorId,
        name: story.authorName,
        college: story.authorCollege,
        year: story.authorYear,
        gender: 'Other',
        bio: '',
        emojiAvatar: story.authorEmoji,
        avatarUrl: story.authorAvatarUrl,
        planType: PlanType.chill,
        isVerified: story.authorVerified,
        mutualInterests: const [],
      );
      final conv = Conversation(
        id: result.conversationId,
        student: peer,
        lastMessage: text,
        lastMessageAt: result.sentAt,
        unreadCount: 0,
      );

      _progressController.stop();
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatScreen(
            conversation: conv,
            chatService: _chatService,
            blockService: _blockService,
          ),
        ),
      );
      if (mounted) {
        _progressController.forward();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _sendingReply = false);
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: 'Could not reply to this story.',
        ),
        isError: true,
      );
    }
  }

  Future<void> _openViewersSheet() async {
    if (!_isOwner) return;
    _progressController.stop();
    final storyId = _currentStory.id;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(12),
        child: GlassCard(
          enableBlur: true,
          tintColor: context.surfaceColor,
          tintOpacity: 0.96,
          borderRadius: BorderRadius.circular(AppTheme.radiusBento),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
          child: SafeArea(
            top: false,
            child: FutureBuilder<List<StoryViewer>>(
              future: _storyService.getViewers(storyId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(
                    height: 160,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return SizedBox(
                    height: 140,
                    child: Center(
                      child: Text(
                        'Viewer list could not be loaded.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  );
                }
                final viewers = snapshot.data ?? const <StoryViewer>[];
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Seen by ${viewers.length}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    if (viewers.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          'No views yet — only you can see who views your stories.',
                          style: Theme.of(context).textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 300),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: viewers.length,
                          separatorBuilder: (_, _) => const Divider(height: 16),
                          itemBuilder: (_, index) {
                            final v = viewers[index];
                            return Row(
                              children: [
                                AvatarBadge(
                                  emoji: v.emojiAvatar,
                                  avatarUrl: v.avatarUrl,
                                  size: 40,
                                  emojiSize: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        v.name,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleSmall,
                                      ),
                                      if (v.handle?.isNotEmpty == true)
                                        Text(
                                          '@${v.handle}',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodySmall,
                                        ),
                                    ],
                                  ),
                                ),
                                if (v.reactionEmoji != null)
                                  Text(
                                    v.reactionEmoji!,
                                    style: const TextStyle(fontSize: 20),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );

    if (mounted) {
      _progressController.forward();
    }
  }

  Future<void> _handleReportStory() async {
    _progressController.stop();
    final story = _currentStory;
    final reason = await showReportReasonSheet(
      context,
      targetLabel: "${story.authorName}'s story",
    );
    if (!mounted) return;
    if (reason == null) {
      _progressController.forward();
      return;
    }
    try {
      await _storyService.reportStory(story.id, reason);
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Story reported. Our team will review it shortly.',
      );
      _nextStory();
    } catch (error) {
      if (!mounted) return;
      _progressController.forward();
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

  Future<void> _handleDeleteStory() async {
    if (!_isOwner || _deleting) return;
    _progressController.stop();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: context.surfaceColor,
        title: const Text('Delete story?'),
        content: const Text(
          'This removes your story immediately from campus feeds.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      if (mounted) _progressController.forward();
      return;
    }

    setState(() => _deleting = true);
    try {
      final storyId = _currentStory.id;
      await _storyService.deleteStory(storyId);
      if (!mounted) return;
      showAppSnackBar(context, 'Story deleted');

      final group = _groups[_groupIndex];
      final remaining = group.stories.where((s) => s.id != storyId).toList();
      if (remaining.isEmpty) {
        _groups.removeAt(_groupIndex);
        if (_groups.isEmpty) {
          Navigator.of(context).pop(true);
          return;
        }
        if (_groupIndex >= _groups.length) {
          _groupIndex = _groups.length - 1;
        }
        _storyIndex = 0;
      } else {
        _groups[_groupIndex] = StoryAuthorGroup(
          authorId: group.authorId,
          authorName: group.authorName,
          authorHandle: group.authorHandle,
          authorEmoji: group.authorEmoji,
          authorAvatarUrl: group.authorAvatarUrl,
          authorCollege: group.authorCollege,
          authorVerified: group.authorVerified,
          isOwn: group.isOwn,
          stories: remaining,
        );
        if (_storyIndex >= remaining.length) {
          _storyIndex = remaining.length - 1;
        }
      }
      setState(() => _deleting = false);
      _startCurrentStory();
    } catch (error) {
      if (!mounted) return;
      setState(() => _deleting = false);
      _progressController.forward();
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: 'Could not delete story.',
        ),
        isError: true,
      );
    }
  }

  String _relativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }

  void _openAuthorProfile() {
    if (_isOwner) return;
    _progressController.stop();
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => UserProfileScreen(
              userId: _currentGroup.authorId,
              currentUser: widget.currentUser,
              blockService: _blockService,
              chatService: _chatService,
            ),
          ),
        )
        .then((_) {
          if (mounted) _progressController.forward();
        });
  }

  @override
  Widget build(BuildContext context) {
    if (_groups.isEmpty) {
      return const Scaffold(body: SizedBox.shrink());
    }
    final story = _currentStory;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.black,
      body: ResponsiveCenter(
        maxWidth: 520,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: story.gradient.colors,
            ),
          ),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top progress bars
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                  child: Row(
                    children: [
                      for (var i = 0; i < _currentGroup.stories.length; i++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: AnimatedBuilder(
                              animation: _progressController,
                              builder: (_, _) {
                                final value = i < _storyIndex
                                    ? 1.0
                                    : i == _storyIndex
                                    ? _progressController.value
                                    : 0.0;
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: value,
                                    minHeight: 3,
                                    backgroundColor: Colors.white.withValues(
                                      alpha: 0.28,
                                    ),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                          Colors.white,
                                        ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Author header
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: _openAuthorProfile,
                          child: Row(
                            children: [
                              AvatarBadge(
                                emoji: _currentGroup.authorEmoji,
                                avatarUrl: _currentGroup.authorAvatarUrl,
                                size: 40,
                                emojiSize: 20,
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.2,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            _currentGroup.authorName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: textTheme.titleSmall
                                                ?.copyWith(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                        ),
                                        if (_currentGroup.authorVerified) ...[
                                          const SizedBox(width: 4),
                                          const Icon(
                                            Icons.verified_rounded,
                                            size: 15,
                                            color: Colors.white,
                                          ),
                                        ],
                                      ],
                                    ),
                                    Text(
                                      [
                                        if (_currentGroup
                                                .authorHandle
                                                ?.isNotEmpty ==
                                            true)
                                          '@${_currentGroup.authorHandle}',
                                        _relativeTime(story.createdAt),
                                        story.audience.label,
                                      ].join(' • '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: Colors.white.withValues(
                                          alpha: 0.85,
                                        ),
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      PopupMenuButton<String>(
                        icon: const Icon(
                          Icons.more_horiz_rounded,
                          color: Colors.white,
                        ),
                        onSelected: (value) {
                          if (value == 'delete') {
                            _handleDeleteStory();
                          } else if (value == 'report') {
                            _handleReportStory();
                          }
                        },
                        itemBuilder: (_) => [
                          if (_isOwner)
                            const PopupMenuItem<String>(
                              value: 'delete',
                              child: Text('Delete story'),
                            )
                          else
                            const PopupMenuItem<String>(
                              value: 'report',
                              child: Text('Report story'),
                            ),
                        ],
                      ),
                      IconButton(
                        tooltip: 'Close story',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),

                // Main interactive story body (left tap = prev, right tap = next, long-press = pause)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onLongPressStart: (_) => _progressController.stop(),
                    onLongPressEnd: (_) => _progressController.forward(),
                    onTapUp: (details) {
                      final width = MediaQuery.sizeOf(context).width;
                      if (details.localPosition.dx < width * 0.34) {
                        _previousStory();
                      } else {
                        _nextStory();
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 26),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${story.mood.emoji} ${story.mood.label}',
                              style: textTheme.labelLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            story.text,
                            textAlign: TextAlign.center,
                            style: textTheme.headlineMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              height: 1.32,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Bottom bar: Owner viewer/reaction stats OR Viewer reactions + reply
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                  child: _isOwner
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (story.reactionCounts.isNotEmpty) ...[
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                alignment: WrapAlignment.center,
                                children: story.reactionCounts.entries.map((e) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.18,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '${e.key} ${e.value}',
                                      style: textTheme.labelMedium?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 10),
                            ],
                            InkWell(
                              onTap: _openViewersSheet,
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.28),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.visibility_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Seen by ${story.viewCount}',
                                      style: textTheme.labelLarge?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  for (final emoji in kStoryReactionEmojis)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      child: GestureDetector(
                                        onTap: () => _handleReact(emoji),
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 160,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: story.myReaction == emoji
                                                ? Colors.white
                                                : Colors.black.withValues(
                                                    alpha: 0.28,
                                                  ),
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            border: Border.all(
                                              color: story.myReaction == emoji
                                                  ? Colors.white
                                                  : Colors.white.withValues(
                                                      alpha: 0.25,
                                                    ),
                                            ),
                                          ),
                                          child: Text(
                                            emoji,
                                            style: const TextStyle(
                                              fontSize: 18,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _replyController,
                                    focusNode: _replyFocusNode,
                                    style: const TextStyle(color: Colors.white),
                                    textInputAction: TextInputAction.send,
                                    onSubmitted: (_) => _handleReply(),
                                    decoration: InputDecoration(
                                      hintText:
                                          'Reply to ${_currentGroup.authorName.split(' ').first}...',
                                      hintStyle: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.72,
                                        ),
                                      ),
                                      filled: true,
                                      fillColor: Colors.black.withValues(
                                        alpha: 0.3,
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 12,
                                          ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        borderSide: BorderSide(
                                          color: Colors.white.withValues(
                                            alpha: 0.28,
                                          ),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        borderSide: BorderSide(
                                          color: Colors.white.withValues(
                                            alpha: 0.28,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 46,
                                  height: 46,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: AppColors.accentPurple,
                                      padding: EdgeInsets.zero,
                                      shape: const CircleBorder(),
                                    ),
                                    onPressed: _sendingReply
                                        ? null
                                        : _handleReply,
                                    child: _sendingReply
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.send_rounded,
                                            size: 20,
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
