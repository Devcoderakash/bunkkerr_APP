import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/app_user.dart';
import '../models/question.dart';
import '../models/senior_topic.dart';
import '../services/senior_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/glass_container.dart';
import '../widgets/gradient_button.dart';
import '../widgets/responsive_center.dart';

/// Screen for posting a new campus Q&A question with live character counters and safety checks.
class AskQuestionScreen extends StatefulWidget {
  const AskQuestionScreen({
    super.key,
    required this.currentUser,
    this.initialTopic = SeniorTopic.placements,
    this.seniorService,
  });

  final AppUser currentUser;
  final SeniorTopic initialTopic;
  final SeniorService? seniorService;

  @override
  State<AskQuestionScreen> createState() => _AskQuestionScreenState();
}

class _AskQuestionScreenState extends State<AskQuestionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  late final SeniorService _seniorService;
  late SeniorTopic _selectedTopic;
  bool _isPosting = false;

  @override
  void initState() {
    super.initState();
    _seniorService = widget.seniorService ?? const SeniorService();
    _selectedTopic = widget.initialTopic;
    _titleController.addListener(() => setState(() {}));
    _bodyController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _handlePost() async {
    if (_isPosting) return;
    if (!_formKey.currentState!.validate()) return;

    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();
    final safetyErr =
        SeniorService.validateSafety(title) ??
        SeniorService.validateSafety(body);
    if (safetyErr != null) {
      showAppSnackBar(context, safetyErr, isError: true);
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isPosting = true);
    try {
      final createdId = await _seniorService.postQuestion(
        _selectedTopic,
        title,
        body,
      );
      Question? created;
      try {
        created = await _seniorService.getQuestion(createdId);
      } catch (_) {
        created = Question(
          id: createdId,
          authorId: widget.currentUser.id,
          authorName: widget.currentUser.name,
          authorEmoji: widget.currentUser.emojiAvatar,
          topic: _selectedTopic,
          title: title,
          body: body,
          createdAt: DateTime.now(),
          upvotes: 0,
          answersCount: 0,
          answers: const [],
        );
      }
      if (!mounted) return;
      showAppSnackBar(context, AppStrings.questionPostedToast);
      Navigator.of(context).pop<Question?>(
        created ??
            Question(
              id: createdId,
              authorId: widget.currentUser.id,
              authorName: widget.currentUser.name,
              authorEmoji: widget.currentUser.emojiAvatar,
              topic: _selectedTopic,
              title: title,
              body: body,
              createdAt: DateTime.now(),
              upvotes: 0,
              answersCount: 0,
              answers: const [],
            ),
      );
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        SeniorService.mapServerError(error),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isPosting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: context.primaryText,
        elevation: 0,
        title: const Text(AppStrings.askQuestionTitle),
      ),
      body: ThreeDAmbientBackdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: ResponsiveCenter(
              maxWidth: 620,
              child: GlassContainer(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                blurSigma: 18,
                tintOpacity: 0.86,
                borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        AppStrings.questionTopicLabel,
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: SeniorTopic.values.map((topic) {
                          final selected = topic == _selectedTopic;
                          return PillChip(
                            label: topic.label,
                            emoji: topic.emoji,
                            isSelected: selected,
                            onTap: () => setState(() => _selectedTopic = topic),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              AppStrings.questionTitleLabel,
                              style: textTheme.titleMedium,
                            ),
                          ),
                          Text(
                            '${_titleController.text.length}/80',
                            style: textTheme.bodySmall?.copyWith(
                              color: context.secondaryText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _titleController,
                        maxLength: 80,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        cursorColor: context.accentColor,
                        style: textTheme.bodyLarge?.copyWith(
                          color: context.primaryText,
                        ),
                        decoration: InputDecoration(
                          hintText: AppStrings.questionTitleHint,
                          counterText: '',
                          fillColor: context.mutedSurface,
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Please write a short question title';
                          }
                          if (trimmed.length < 5) {
                            return 'Title should be at least 5 characters';
                          }
                          return SeniorService.validateSafety(trimmed);
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              AppStrings.questionDetailsLabel,
                              style: textTheme.titleMedium,
                            ),
                          ),
                          Text(
                            '${_bodyController.text.length}/400',
                            style: textTheme.bodySmall?.copyWith(
                              color: context.secondaryText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _bodyController,
                        maxLength: 400,
                        minLines: 4,
                        maxLines: 6,
                        textCapitalization: TextCapitalization.sentences,
                        cursorColor: context.accentColor,
                        style: textTheme.bodyLarge?.copyWith(
                          color: context.primaryText,
                        ),
                        decoration: InputDecoration(
                          hintText: AppStrings.questionDetailsHint,
                          counterText: '',
                          fillColor: context.mutedSurface,
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          return SeniorService.validateSafety(trimmed);
                        },
                      ),
                      const SizedBox(height: 22),
                      GradientButton(
                        label: AppStrings.postQuestionButton,
                        trailingIcon: Icons.send_rounded,
                        isLoading: _isPosting,
                        onPressed: _handlePost,
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn(duration: 240.ms),
            ),
          ),
        ),
      ),
    );
  }
}
