import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/answer.dart';
import '../models/mentor_status.dart';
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
import '../widgets/report_sheet.dart';
import '../widgets/responsive_center.dart';
import 'senior_profile_screen.dart';

/// Displays a campus Q&A question with upvote/report actions, senior answers, and approved-mentor reply box.
class QuestionDetailScreen extends StatefulWidget {
  const QuestionDetailScreen({
    super.key,
    required this.question,
    this.seniorService,
    this.chatService,
    this.blockService,
  });

  final Question question;
  final SeniorService? seniorService;
  final ChatService? chatService;
  final BlockService? blockService;

  @override
  State<QuestionDetailScreen> createState() => _QuestionDetailScreenState();
}

class _QuestionDetailScreenState extends State<QuestionDetailScreen> {
  late final SeniorService _seniorService;
  late final ChatService _chatService;
  late final BlockService _blockService;

  final _answerController = TextEditingController();
  final _answerFormKey = GlobalKey<FormState>();

  late Question _question;
  List<Answer> _answers = const [];
  bool _isLoadingAnswers = true;
  String? _answersError;
  bool _isApprovedMentor = false;
  bool _isPostingAnswer = false;
  bool _isTogglingQuestionUpvote = false;
  final Set<String> _togglingAnswerIds = <String>{};

  @override
  void initState() {
    super.initState();
    _seniorService = widget.seniorService ?? const SeniorService();
    _chatService = widget.chatService ?? const ChatService();
    _blockService = widget.blockService ?? const BlockService();
    _question = widget.question;
    _answerController.addListener(() => setState(() {}));
    _blockService.changes.addListener(_onBlockChanged);
    _loadInitialData();
  }

  @override
  void dispose() {
    _blockService.changes.removeListener(_onBlockChanged);
    _answerController.dispose();
    super.dispose();
  }

  void _onBlockChanged() {
    if (!mounted) return;
    setState(() {
      _answers = _answers
          .where((a) => !_blockService.isBlocked(a.senior.id))
          .toList();
    });
  }

  Future<void> _loadInitialData() async {
    await Future.wait([_loadAnswers(), _checkMentorRole()]);
  }

  Future<void> _checkMentorRole() async {
    try {
      final profile = await _seniorService.getMyMentorStatus();
      if (!mounted) return;
      setState(() {
        _isApprovedMentor = profile.status == MentorStatus.approved;
      });
    } catch (_) {
      // Non-mentors simply keep answer box hidden.
    }
  }

  Future<void> _loadAnswers({bool showSpinner = true}) async {
    if (showSpinner && mounted) {
      setState(() {
        _isLoadingAnswers = true;
        _answersError = null;
      });
    }
    try {
      final results = await Future.wait([
        _seniorService.getAnswers(_question.id),
        _seniorService.getQuestion(_question.id),
      ]);
      if (!mounted) return;
      final fetchedAnswers = (results[0] as List<Answer>)
          .where((a) => !_blockService.isBlocked(a.senior.id))
          .toList();
      final refreshedQ = results[1] as Question?;
      setState(() {
        _answers = fetchedAnswers;
        _question = (refreshedQ ?? _question).copyWith(
          answers: fetchedAnswers,
          answersCount: fetchedAnswers.length,
        );
        _isLoadingAnswers = false;
        _answersError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingAnswers = false;
        _answersError = SeniorService.mapServerError(error);
      });
    }
  }

  Future<void> _toggleQuestionUpvote() async {
    if (_isTogglingQuestionUpvote) return;
    HapticFeedback.lightImpact();
    setState(() => _isTogglingQuestionUpvote = true);
    try {
      final result = await _seniorService.toggleVote(
        type: 'question',
        id: _question.id,
      );
      if (!mounted) return;
      setState(() {
        _question = _question.copyWith(
          upvotes: result.upvotes,
          isUpvotedByMe: result.isUpvoted,
        );
      });
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SeniorService.mapServerError(error),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isTogglingQuestionUpvote = false);
      }
    }
  }

  Future<void> _toggleAnswerUpvote(Answer answer) async {
    if (_togglingAnswerIds.contains(answer.id)) return;
    HapticFeedback.lightImpact();
    setState(() => _togglingAnswerIds.add(answer.id));
    try {
      final result = await _seniorService.toggleVote(
        type: 'answer',
        id: answer.id,
      );
      if (!mounted) return;
      setState(() {
        _answers = _answers
            .map(
              (a) => a.id == answer.id
                  ? a.copyWith(
                      upvotes: result.upvotes,
                      isUpvotedByMe: result.isUpvoted,
                    )
                  : a,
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
    } finally {
      if (mounted) {
        setState(() => _togglingAnswerIds.remove(answer.id));
      }
    }
  }

  Future<void> _postAnswer() async {
    if (_isPostingAnswer) return;
    if (!_answerFormKey.currentState!.validate()) return;

    final body = _answerController.text.trim();
    final safetyErr = SeniorService.validateSafety(body);
    if (safetyErr != null) {
      showAppSnackBar(context, safetyErr, isError: true);
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isPostingAnswer = true);
    try {
      await _seniorService.postAnswer(_question.id, body);
      if (!mounted) return;
      _answerController.clear();
      showAppSnackBar(context, AppStrings.answerPostedToast);
      await _loadAnswers(showSpinner: false);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SeniorService.mapServerError(error),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isPostingAnswer = false);
      }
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
    if (mounted) {
      await _loadAnswers(showSpinner: false);
    }
  }

  Future<void> _reportQuestion() async {
    final reason = await showReportReasonSheet(
      context,
      targetLabel: 'this question',
    );
    if (!mounted || reason == null) return;
    try {
      await _seniorService.reportContent(
        type: 'question',
        id: _question.id,
        reason: reason,
      );
      if (!mounted) return;
      showAppSnackBar(context, AppStrings.contentReportedToast);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SeniorService.mapServerError(error),
        isError: true,
      );
    }
  }

  Future<void> _reportAnswer(Answer answer) async {
    final reason = await showReportReasonSheet(
      context,
      targetLabel: "${answer.senior.name}'s answer",
    );
    if (!mounted || reason == null) return;
    try {
      await _seniorService.reportContent(
        type: 'answer',
        id: answer.id,
        reason: reason,
      );
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppStrings.seniorReportToast(answer.senior.name),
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

  Future<void> _blockSenior(Senior senior) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
        ),
        title: Text(AppStrings.blockStudentTitle(senior.name)),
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
    await _blockService.blockUser(senior.toStudent());
    await _chatService.removeConversationByStudentId(senior.id);
    _seniorService.notifyChanged();
    if (!mounted) return;
    showAppSnackBar(context, AppStrings.studentBlockedToast(senior.name));
    setState(() {
      _answers = _answers
          .where((a) => !_blockService.isBlocked(a.senior.id))
          .toList();
    });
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
    final topicColors = _question.topic.gradientColors;

    return Scaffold(
      backgroundColor: context.bgColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: const Text(AppStrings.qaTab),
        actions: [
          IconButton(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            tooltip: AppStrings.reportMenuItem,
            onPressed: _reportQuestion,
            icon: Icon(Icons.flag_outlined, color: context.primaryText),
          ),
        ],
      ),
      body: ThreeDAmbientBackdrop(
        child: SafeArea(
          child: ResponsiveCenter(
            maxWidth: 720,
            child: RefreshIndicator(
              color: context.accentColor,
              onRefresh: () => _loadAnswers(showSpinner: false),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  GlassContainer(
                    padding: const EdgeInsets.all(18),
                    blurSigma: 18,
                    tintOpacity: 0.88,
                    borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    topicColors.first.withValues(alpha: 0.2),
                                    topicColors.last.withValues(alpha: 0.14),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: topicColors.first.withValues(
                                    alpha: 0.4,
                                  ),
                                ),
                              ),
                              child: Text(
                                '${_question.topic.emoji} ${_question.topic.label}',
                                style: textTheme.labelMedium?.copyWith(
                                  color: context.isDark
                                      ? Colors.white
                                      : topicColors.first,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              '${_question.authorEmoji} ${_question.authorName} • ${_formatRelativeTime(_question.createdAt)}',
                              style: textTheme.bodySmall?.copyWith(
                                color: context.secondaryText,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _question.title,
                          style: textTheme.titleLarge?.copyWith(
                            color: context.primaryText,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                          ),
                        ),
                        if (_question.body.trim().isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            _question.body,
                            style: textTheme.bodyMedium?.copyWith(
                              color: context.primaryText.withValues(alpha: 0.9),
                              height: 1.5,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Semantics(
                              button: true,
                              label: 'Upvote question',
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 48,
                                ),
                                child: Material(
                                  color: _question.isUpvotedByMe
                                      ? context.chipTintBg
                                      : context.mutedSurface,
                                  borderRadius: BorderRadius.circular(14),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: _toggleQuestionUpvote,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 10,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _question.isUpvotedByMe
                                                ? Icons.thumb_up_alt_rounded
                                                : Icons
                                                      .thumb_up_off_alt_rounded,
                                            size: 18,
                                            color: _question.isUpvotedByMe
                                                ? context.chipTintFg
                                                : context.secondaryText,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            '${_question.upvotes}',
                                            style: textTheme.labelLarge
                                                ?.copyWith(
                                                  color: _question.isUpvotedByMe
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
                            Text(
                              AppStrings.answersCountLabel(_answers.length),
                              style: textTheme.labelLarge?.copyWith(
                                color: context.secondaryText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 240.ms).slideY(begin: 0.04, end: 0),
                  if (_isApprovedMentor) ...[
                    const SizedBox(height: 14),
                    GlassContainer(
                      padding: const EdgeInsets.all(16),
                      blurSigma: 16,
                      tintOpacity: 0.85,
                      borderRadius: BorderRadius.circular(
                        AppTheme.radiusXLarge,
                      ),
                      child: Form(
                        key: _answerFormKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    AppStrings.writeAnswerLabel,
                                    style: textTheme.titleSmall?.copyWith(
                                      color: context.primaryText,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${_answerController.text.length}/1000',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: context.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _answerController,
                              maxLength: 1000,
                              minLines: 2,
                              maxLines: 5,
                              textCapitalization: TextCapitalization.sentences,
                              cursorColor: context.accentColor,
                              style: textTheme.bodyMedium?.copyWith(
                                color: context.primaryText,
                              ),
                              decoration: InputDecoration(
                                hintText: AppStrings.writeAnswerHint,
                                counterText: '',
                                fillColor: context.mutedSurface,
                              ),
                              validator: (value) {
                                final trimmed = value?.trim() ?? '';
                                if (trimmed.isEmpty) {
                                  return 'Write a helpful answer first';
                                }
                                return SeniorService.validateSafety(trimmed);
                              },
                            ),
                            const SizedBox(height: 12),
                            GradientButton(
                              label: AppStrings.postAnswerButton,
                              trailingIcon: Icons.send_rounded,
                              isLoading: _isPostingAnswer,
                              onPressed: _postAnswer,
                            ),
                          ],
                        ),
                      ),
                    ).animate().fadeIn(duration: 200.ms),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    AppStrings.answersCountLabel(_answers.length),
                    style: textTheme.titleMedium?.copyWith(
                      color: context.primaryText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_isLoadingAnswers)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        children: [
                          SkeletonBox(
                            height: 112,
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusBento,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SkeletonBox(
                            height: 112,
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusBento,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (_answersError != null)
                    GlassContainer(
                      padding: const EdgeInsets.all(20),
                      blurSigma: 14,
                      tintOpacity: 0.82,
                      borderRadius: BorderRadius.circular(
                        AppTheme.radiusXLarge,
                      ),
                      child: Column(
                        children: [
                          Text(
                            _answersError!,
                            style: textTheme.bodyMedium?.copyWith(
                              color: context.secondaryText,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          GradientButton(
                            label: AppStrings.retry,
                            onPressed: _loadAnswers,
                          ),
                        ],
                      ),
                    )
                  else if (_answers.isEmpty)
                    GlassContainer(
                      padding: const EdgeInsets.all(24),
                      blurSigma: 14,
                      tintOpacity: 0.8,
                      borderRadius: BorderRadius.circular(
                        AppTheme.radiusXLarge,
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: context.chipTintBg,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              '🎓',
                              style: TextStyle(fontSize: 28),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            AppStrings.noAnswersEmpty,
                            style: textTheme.bodyMedium?.copyWith(
                              color: context.secondaryText,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 240.ms)
                  else
                    ..._answers.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final answer = entry.value;
                      return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _AnswerCard(
                              answer: answer,
                              timeLabel: _formatRelativeTime(answer.createdAt),
                              onTapSenior: () =>
                                  _openSeniorProfile(answer.senior),
                              onUpvote: () => _toggleAnswerUpvote(answer),
                              onReport: () => _reportAnswer(answer),
                              onBlock: () => _blockSenior(answer.senior),
                            ),
                          )
                          .animate()
                          .fadeIn(delay: (idx * 50).ms, duration: 220.ms)
                          .slideY(begin: 0.04, end: 0, duration: 220.ms);
                    }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({
    required this.answer,
    required this.timeLabel,
    required this.onTapSenior,
    required this.onUpvote,
    required this.onReport,
    required this.onBlock,
  });

  final Answer answer;
  final String timeLabel;
  final VoidCallback onTapSenior;
  final VoidCallback onUpvote;
  final VoidCallback onReport;
  final VoidCallback onBlock;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final senior = answer.senior;
    final yearText = AppStrings.formatAcademicYear(senior.year);

    return GlassContainer(
      padding: const EdgeInsets.all(16),
      blurSigma: 14,
      tintOpacity: 0.84,
      borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  label: 'View ${senior.name} profile',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: onTapSenior,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: AppColors.accentGradient,
                            ),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: context.surfaceColor,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                senior.emojiAvatar,
                                style: const TextStyle(fontSize: 20),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        senior.name,
                                        style: textTheme.titleSmall?.copyWith(
                                          color: context.primaryText,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (senior.isVerified) ...[
                                      const SizedBox(width: 5),
                                      Semantics(
                                        label: AppStrings.verifiedSeniorBadge,
                                        child: Icon(
                                          Icons.verified_rounded,
                                          size: 16,
                                          color: context.accentColor,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                Text(
                                  '${senior.branch} • $yearText • $timeLabel',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: context.secondaryText,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: context.secondaryText,
                ),
                tooltip: 'More options',
                color: context.surfaceColor,
                onSelected: (value) {
                  if (value == 'report') {
                    onReport();
                  } else if (value == 'block') {
                    onBlock();
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'report',
                    child: Text(AppStrings.reportMenuItem),
                  ),
                  PopupMenuItem(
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
          const SizedBox(height: 10),
          Text(
            answer.text,
            style: textTheme.bodyMedium?.copyWith(
              color: context.primaryText,
              height: 1.48,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Semantics(
                button: true,
                label: 'Upvote answer by ${senior.name}',
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Material(
                    color: answer.isUpvotedByMe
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
                              answer.isUpvotedByMe
                                  ? Icons.thumb_up_alt_rounded
                                  : Icons.thumb_up_off_alt_rounded,
                              size: 16,
                              color: answer.isUpvotedByMe
                                  ? context.chipTintFg
                                  : context.secondaryText,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${answer.upvotes}',
                              style: textTheme.labelMedium?.copyWith(
                                color: answer.isUpvotedByMe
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
              const Spacer(),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: context.accentColor,
                ),
                onPressed: onTapSenior,
                child: const Text(AppStrings.viewProfile),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
