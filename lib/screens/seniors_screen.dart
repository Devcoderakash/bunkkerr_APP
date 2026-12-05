import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/app_user.dart';
import '../models/question.dart';
import '../models/senior.dart';
import '../models/senior_topic.dart';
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
import '../widgets/senior_card.dart';
import '../widgets/verified_action_guard.dart';
import 'ask_question_screen.dart';
import 'my_requests_screen.dart';
import 'question_detail_screen.dart';
import 'senior_profile_screen.dart';

/// Hub screen for "Ask a Senior" with Mentors discovery and Q&A forum tabs.
class SeniorsScreen extends StatefulWidget {
  const SeniorsScreen({
    super.key,
    required this.currentUser,
    this.seniorService,
    this.chatService,
    this.blockService,
    this.initialTabIndex = 0,
  });

  final AppUser currentUser;
  final SeniorService? seniorService;
  final ChatService? chatService;
  final BlockService? blockService;
  final int initialTabIndex;

  @override
  State<SeniorsScreen> createState() => _SeniorsScreenState();
}

class _SeniorsScreenState extends State<SeniorsScreen>
    with SingleTickerProviderStateMixin {
  late final SeniorService _seniorService;
  late final ChatService _chatService;
  late final BlockService _blockService;
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  Timer? _searchDebounce;

  // Mentors tab state
  List<Senior> _seniors = const [];
  bool _isLoadingSeniors = true;
  String? _seniorsError;
  SeniorTopic? _selectedMentorTopic;
  bool _femaleOnly = false;
  int _mentorsLoadSeq = 0;

  // Q&A tab state
  List<Question> _questions = const [];
  bool _isLoadingQuestions = true;
  String? _questionsError;
  SeniorTopic? _selectedQuestionTopic;
  int _questionsLoadSeq = 0;

  bool get _isCurrentUserFemale =>
      widget.currentUser.gender?.trim().toLowerCase() == 'female';

  @override
  void initState() {
    super.initState();
    _seniorService = widget.seniorService ?? const SeniorService();
    _chatService = widget.chatService ?? const ChatService();
    _blockService = widget.blockService ?? const BlockService();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 1),
    )..addListener(_onTabChanged);

    _blockService.changes.addListener(_onExternalChange);
    _seniorService.changes.addListener(_onExternalChange);

    _loadSeniors();
    _loadQuestions();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _tabController
      ..removeListener(_onTabChanged)
      ..dispose();
    _searchController.dispose();
    _blockService.changes.removeListener(_onExternalChange);
    _seniorService.changes.removeListener(_onExternalChange);
    super.dispose();
  }

  void _onTabChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _onExternalChange() {
    if (!mounted) return;
    _loadSeniors(showSpinner: false);
    _loadQuestions(showSpinner: false);
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(
      const Duration(milliseconds: 400),
      () => _loadSeniors(showSpinner: false),
    );
  }

  Future<void> _loadSeniors({bool showSpinner = true}) async {
    final seq = ++_mentorsLoadSeq;
    if (showSpinner && mounted) {
      setState(() {
        _isLoadingSeniors = true;
        _seniorsError = null;
      });
    }
    try {
      final results = await _seniorService.getSeniors(
        topic: _selectedMentorTopic,
        femaleOnly: _isCurrentUserFemale ? _femaleOnly : false,
        query: _searchController.text,
      );
      if (!mounted || seq != _mentorsLoadSeq) return;
      setState(() {
        _seniors = results
            .where((s) => !_blockService.isBlocked(s.id))
            .toList();
        _isLoadingSeniors = false;
        _seniorsError = null;
      });
    } catch (error) {
      if (!mounted || seq != _mentorsLoadSeq) return;
      setState(() {
        _isLoadingSeniors = false;
        _seniorsError = SeniorService.mapServerError(error);
      });
    }
  }

  Future<void> _loadQuestions({bool showSpinner = true}) async {
    final seq = ++_questionsLoadSeq;
    if (showSpinner && mounted) {
      setState(() {
        _isLoadingQuestions = true;
        _questionsError = null;
      });
    }
    try {
      final results = await _seniorService.getQuestions(
        topic: _selectedQuestionTopic,
      );
      if (!mounted || seq != _questionsLoadSeq) return;
      setState(() {
        _questions = results
            .where((q) => !_blockService.isBlocked(q.authorId))
            .toList();
        _isLoadingQuestions = false;
        _questionsError = null;
      });
    } catch (error) {
      if (!mounted || seq != _questionsLoadSeq) return;
      setState(() {
        _isLoadingQuestions = false;
        _questionsError = SeniorService.mapServerError(error);
      });
    }
  }

  Future<void> _openSeniorProfile(Senior senior) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SeniorProfileScreen(
          senior: senior,
          seniorService: _seniorService,
          chatService: _chatService,
          blockService: _blockService,
        ),
      ),
    );
    if (!mounted) return;
    _loadSeniors(showSpinner: false);
  }

  Future<void> _openAskQuestion() async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    final created = await Navigator.of(context).push<Question?>(
      MaterialPageRoute<Question?>(
        builder: (_) => AskQuestionScreen(
          currentUser: widget.currentUser,
          initialTopic: _selectedQuestionTopic ?? SeniorTopic.placements,
          seniorService: _seniorService,
        ),
      ),
    );
    if (!mounted || created == null) return;
    if (_selectedQuestionTopic != null &&
        _selectedQuestionTopic != created.topic) {
      _selectedQuestionTopic = null;
    }
    await _loadQuestions(showSpinner: false);
  }

  Future<void> _openQuestionDetail(Question question) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => QuestionDetailScreen(
          question: question,
          seniorService: _seniorService,
          chatService: _chatService,
          blockService: _blockService,
        ),
      ),
    );
    if (!mounted) return;
    _loadQuestions(showSpinner: false);
  }

  void _openMyRequests() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MyRequestsScreen(
          seniorService: _seniorService,
          chatService: _chatService,
          blockService: _blockService,
        ),
      ),
    );
  }

  Future<void> _toggleQuestionUpvote(Question question) async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    HapticFeedback.lightImpact();
    try {
      final result = await _seniorService.toggleVote(
        type: 'question',
        id: question.id,
      );
      if (!mounted) return;
      setState(() {
        _questions = _questions
            .map(
              (q) => q.id == question.id
                  ? q.copyWith(
                      upvotes: result.upvotes,
                      isUpvotedByMe: result.isUpvoted,
                    )
                  : q,
            )
            .toList();
      });
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SeniorService.mapServerError(error),
        isError: true,
      );
    }
  }

  String _formatRelativeTime(DateTime createdAt) {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${(diff.inDays / 7).floor()}w ago';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final showAskFab = _tabController.index == 1 && _questions.isNotEmpty;

    return Scaffold(
      backgroundColor: context.bgColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: const Text(AppStrings.seniorsTitle),
        actions: [
          Semantics(
            button: true,
            label: AppStrings.myRequestsTitle,
            child: IconButton(
              tooltip: AppStrings.myRequestsTitle,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: _openMyRequests,
              icon: Icon(
                Icons.mark_chat_unread_outlined,
                color: context.primaryText,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: showAskFab
          ? Opacity(
                  opacity: widget.currentUser.isApproved ? 1.0 : 0.62,
                  child: InkButton(
                    label: AppStrings.askQuestionButton,
                    trailingIcon: Icons.edit_note_rounded,
                    expand: false,
                    onPressed: _openAskQuestion,
                  ),
                )
                .animate()
                .fadeIn(duration: 180.ms)
                .scale(begin: const Offset(0.92, 0.92))
          : null,
      body: AuroraBackground(
        child: SafeArea(
          child: ResponsiveCenter(
            maxWidth: 720,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: GlassCard(
                    padding: const EdgeInsets.all(4),
                    borderRadius: BorderRadius.circular(999),
                    child: TabBar(
                      controller: _tabController,
                      dividerColor: Colors.transparent,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicator: BoxDecoration(
                        color: context.inkBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      labelColor: context.onInkFg,
                      unselectedLabelColor: context.secondaryText,
                      labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                      labelStyle: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      tabs: const [
                        Tab(
                          height: 48,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('🎓 ', style: TextStyle(fontSize: 15)),
                                Text(AppStrings.mentorsTab),
                              ],
                            ),
                          ),
                        ),
                        Tab(
                          height: 48,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('💬 ', style: TextStyle(fontSize: 15)),
                                Text(AppStrings.qaTab),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [_buildMentorsTab(context), _buildQaTab(context)],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMentorsTab(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return RefreshIndicator(
      color: context.accentColor,
      onRefresh: () => _loadSeniors(showSpinner: false),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _searchController,
                    style: textTheme.bodyMedium?.copyWith(
                      color: context.primaryText,
                    ),
                    textInputAction: TextInputAction.search,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: AppStrings.searchSeniorsHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              tooltip: 'Clear search',
                              onPressed: () {
                                _searchDebounce?.cancel();
                                _searchController.clear();
                                _loadSeniors(showSpinner: false);
                              },
                              icon: const Icon(Icons.close_rounded),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _TopicFilterStrip(
                    selectedTopic: _selectedMentorTopic,
                    onSelected: (topic) {
                      setState(() => _selectedMentorTopic = topic);
                      _loadSeniors(showSpinner: false);
                    },
                  ),
                  if (_isCurrentUserFemale) ...[
                    const SizedBox(height: 10),
                    GlassContainer(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      blurSigma: 12,
                      tintOpacity: 0.78,
                      borderRadius: BorderRadius.circular(16),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                AppStrings.femaleSeniorsOnly,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: context.primaryText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Switch.adaptive(
                              value: _femaleOnly,
                              activeTrackColor: context.accentColor,
                              onChanged: (value) {
                                setState(() => _femaleOnly = value);
                                _loadSeniors(showSpinner: false);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_isLoadingSeniors)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              sliver: SliverList.separated(
                itemCount: 3,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, _) =>
                    const _LoadingPlaceholderCard(height: 158),
              ),
            )
          else if (_seniorsError != null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _ErrorStateView(
                message: _seniorsError!,
                onRetry: () => _loadSeniors(),
              ),
            )
          else if (_seniors.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyStateView(
                emoji: '🔍',
                title: AppStrings.noSeniorsEmpty,
                actionLabel:
                    (_selectedMentorTopic != null ||
                        _femaleOnly ||
                        _searchController.text.isNotEmpty)
                    ? AppStrings.resetFilters
                    : null,
                onAction: () {
                  _searchDebounce?.cancel();
                  _searchController.clear();
                  setState(() {
                    _selectedMentorTopic = null;
                    _femaleOnly = false;
                  });
                  _loadSeniors();
                },
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
              sliver: SliverList.separated(
                itemCount: _seniors.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final senior = _seniors[index];
                  return SeniorCard(
                        senior: senior,
                        onViewProfile: () => _openSeniorProfile(senior),
                      )
                      .animate()
                      .fadeIn(delay: (index * 45).ms, duration: 220.ms)
                      .slideY(begin: 0.04, end: 0, duration: 220.ms);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQaTab(BuildContext context) {
    return RefreshIndicator(
      color: context.accentColor,
      onRefresh: () => _loadQuestions(showSpinner: false),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            sliver: SliverToBoxAdapter(
              child: _TopicFilterStrip(
                selectedTopic: _selectedQuestionTopic,
                onSelected: (topic) {
                  setState(() => _selectedQuestionTopic = topic);
                  _loadQuestions(showSpinner: false);
                },
              ),
            ),
          ),
          if (_isLoadingQuestions)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
              sliver: SliverList.separated(
                itemCount: 3,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, _) =>
                    const _LoadingPlaceholderCard(height: 132),
              ),
            )
          else if (_questionsError != null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _ErrorStateView(
                message: _questionsError!,
                onRetry: () => _loadQuestions(),
              ),
            )
          else if (_questions.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyStateView(
                emoji: '💭',
                title: AppStrings.noQuestionsEmpty,
                actionLabel: AppStrings.askQuestionButton,
                onAction: _openAskQuestion,
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
              sliver: SliverList.separated(
                itemCount: _questions.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final question = _questions[index];
                  return _QuestionCard(
                        question: question,
                        timeLabel: _formatRelativeTime(question.createdAt),
                        onTap: () => _openQuestionDetail(question),
                        onUpvote: () => _toggleQuestionUpvote(question),
                      )
                      .animate()
                      .fadeIn(delay: (index * 45).ms, duration: 220.ms)
                      .slideY(begin: 0.04, end: 0, duration: 220.ms);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _TopicFilterStrip extends StatelessWidget {
  const _TopicFilterStrip({
    required this.selectedTopic,
    required this.onSelected,
  });

  final SeniorTopic? selectedTopic;
  final ValueChanged<SeniorTopic?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _TopicChip(
            label: AppStrings.allCategoryFilter,
            isSelected: selectedTopic == null,
            onTap: () => onSelected(null),
          ),
          ...SeniorTopic.values.map(
            (topic) => Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _TopicChip(
                label: '${topic.emoji} ${topic.label}',
                isSelected: selectedTopic == topic,
                onTap: () => onSelected(selectedTopic == topic ? null : topic),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicChip extends StatelessWidget {
  const _TopicChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PillChip(label: label, isSelected: isSelected, onTap: onTap);
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.timeLabel,
    required this.onTap,
    required this.onUpvote,
  });

  final Question question;
  final String timeLabel;
  final VoidCallback onTap;
  final VoidCallback onUpvote;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = question.topic.gradientColors;

    return GlassContainer(
      blurSigma: 16,
      tintOpacity: 0.85,
      borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            colors.first.withValues(alpha: 0.2),
                            colors.last.withValues(alpha: 0.12),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: colors.first.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        '${question.topic.emoji} ${question.topic.label}',
                        style: textTheme.labelSmall?.copyWith(
                          color: context.isDark ? Colors.white : colors.first,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${question.authorEmoji} ${question.authorName} • $timeLabel',
                      style: textTheme.bodySmall?.copyWith(
                        color: context.secondaryText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  question.title,
                  style: textTheme.titleMedium?.copyWith(
                    color: context.primaryText,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Semantics(
                      button: true,
                      label: 'Upvote question ${question.title}',
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Material(
                          color: question.isUpvotedByMe
                              ? context.chipTintBg
                              : context.mutedSurface,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: onUpvote,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    question.isUpvotedByMe
                                        ? Icons.thumb_up_alt_rounded
                                        : Icons.thumb_up_off_alt_rounded,
                                    size: 16,
                                    color: question.isUpvotedByMe
                                        ? context.chipTintFg
                                        : context.secondaryText,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${question.upvotes}',
                                    style: textTheme.labelMedium?.copyWith(
                                      color: question.isUpvotedByMe
                                          ? context.chipTintFg
                                          : context.primaryText,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(
                      Icons.forum_outlined,
                      size: 16,
                      color: context.secondaryText,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      AppStrings.answersCountLabel(
                        question.resolvedAnswersCount,
                      ),
                      style: textTheme.labelMedium?.copyWith(
                        color: context.secondaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: context.secondaryText,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingPlaceholderCard extends StatelessWidget {
  const _LoadingPlaceholderCard({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      padding: const EdgeInsets.all(16),
      blurSigma: 12,
      tintOpacity: 0.72,
      borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
      child: SizedBox(
        height: height - 32,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: context.mutedSurface,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 140,
                        height: 14,
                        decoration: BoxDecoration(
                          color: context.mutedSurface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: 100,
                        height: 10,
                        decoration: BoxDecoration(
                          color: context.mutedSurface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Spacer(),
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
    );
  }
}

class _EmptyStateView extends StatelessWidget {
  const _EmptyStateView({
    required this.emoji,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String emoji;
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: context.chipTintBg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(emoji, style: const TextStyle(fontSize: 32)),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: textTheme.bodyLarge?.copyWith(
                color: context.secondaryText,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: 210,
                child: GradientButton(label: actionLabel!, onPressed: onAction),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorStateView extends StatelessWidget {
  const _ErrorStateView({required this.message, required this.onRetry});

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
