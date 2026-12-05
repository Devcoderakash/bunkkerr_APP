import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/app_user.dart';
import '../models/mentor_status.dart';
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
import 'mentor_inbox_screen.dart';

/// Application & status screen allowing 3rd/4th year and Alumni students to become verified mentors.
class BecomeMentorScreen extends StatefulWidget {
  const BecomeMentorScreen({
    super.key,
    required this.currentUser,
    this.seniorService,
    this.chatService,
    this.blockService,
  });

  final AppUser currentUser;
  final SeniorService? seniorService;
  final ChatService? chatService;
  final BlockService? blockService;

  @override
  State<BecomeMentorScreen> createState() => _BecomeMentorScreenState();
}

class _BecomeMentorScreenState extends State<BecomeMentorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _branchController = TextEditingController();
  final _bioController = TextEditingController();
  final _availabilityController = TextEditingController(
    text: 'Weekday evenings',
  );

  late final SeniorService _seniorService;
  final List<SeniorTopic> _selectedTopics = <SeniorTopic>[];

  bool _isLoadingStatus = true;
  String? _loadError;
  MyMentorProfile _mentorProfile = const MyMentorProfile(
    status: MentorStatus.none,
  );
  bool _isSubmitting = false;
  bool _isUpdatingAvailability = false;

  bool get _isEligible {
    final yr = widget.currentUser.year.trim().toLowerCase();
    return yr == '3rd' || yr == '4th' || yr == 'alumni';
  }

  @override
  void initState() {
    super.initState();
    _seniorService = widget.seniorService ?? const SeniorService();
    _branchController.addListener(() => setState(() {}));
    _bioController.addListener(() => setState(() {}));
    _availabilityController.addListener(() => setState(() {}));
    if (_isEligible) {
      _loadStatus();
    } else {
      _isLoadingStatus = false;
    }
  }

  @override
  void dispose() {
    _branchController.dispose();
    _bioController.dispose();
    _availabilityController.dispose();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    setState(() {
      _isLoadingStatus = true;
      _loadError = null;
    });
    try {
      final profile = await _seniorService.getMyMentorStatus();
      if (!mounted) return;
      setState(() {
        _mentorProfile = profile;
        if (profile.branch.isNotEmpty) {
          _branchController.text = profile.branch;
        }
        if (profile.bio.isNotEmpty) {
          _bioController.text = profile.bio;
        }
        if (profile.availability.isNotEmpty) {
          _availabilityController.text = profile.availability;
        }
        if (profile.topics.isNotEmpty) {
          _selectedTopics
            ..clear()
            ..addAll(profile.topics.take(4));
        }
        _isLoadingStatus = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingStatus = false;
        _loadError = SeniorService.mapServerError(error);
      });
    }
  }

  void _toggleTopic(SeniorTopic topic) {
    setState(() {
      if (_selectedTopics.contains(topic)) {
        _selectedTopics.remove(topic);
      } else if (_selectedTopics.length < 4) {
        _selectedTopics.add(topic);
      } else {
        showAppSnackBar(
          context,
          'You can choose up to 4 topics',
          isError: true,
        );
      }
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (_selectedTopics.isEmpty) {
      showAppSnackBar(
        context,
        'Pick at least one topic to help juniors with',
        isError: true,
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final branch = _branchController.text.trim();
    final bio = _bioController.text.trim();
    final availability = _availabilityController.text.trim();

    final safetyError =
        SeniorService.validateSafety(bio) ??
        SeniorService.validateSafety(branch) ??
        SeniorService.validateSafety(availability);
    if (safetyError != null) {
      showAppSnackBar(context, safetyError, isError: true);
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isSubmitting = true);
    try {
      final newStatus = await _seniorService.applyAsMentor(
        branch: branch,
        topics: List<SeniorTopic>.from(_selectedTopics),
        bio: bio,
        availability: availability,
      );
      if (!mounted) return;
      setState(() {
        _mentorProfile = MyMentorProfile(
          status: newStatus,
          branch: branch,
          topics: List<SeniorTopic>.from(_selectedTopics),
          bio: bio,
          availability: availability,
          isAvailableNow: _mentorProfile.isAvailableNow,
        );
      });
      if (newStatus == MentorStatus.pending) {
        showAppSnackBar(context, AppStrings.mentorApplicationSent);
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
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _toggleAvailableNow(bool value) async {
    if (_isUpdatingAvailability) return;
    HapticFeedback.selectionClick();
    final previous = _mentorProfile.isAvailableNow;
    setState(() {
      _isUpdatingAvailability = true;
      _mentorProfile = MyMentorProfile(
        status: _mentorProfile.status,
        branch: _mentorProfile.branch,
        topics: _mentorProfile.topics,
        bio: _mentorProfile.bio,
        availability: _mentorProfile.availability,
        isAvailableNow: value,
      );
    });
    try {
      await _seniorService.updateAvailability(
        isAvailableNow: value,
        availability: _availabilityController.text.trim(),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _mentorProfile = MyMentorProfile(
          status: _mentorProfile.status,
          branch: _mentorProfile.branch,
          topics: _mentorProfile.topics,
          bio: _mentorProfile.bio,
          availability: _mentorProfile.availability,
          isAvailableNow: previous,
        );
      });
      showAppSnackBar(
        context,
        SeniorService.mapServerError(error),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdatingAvailability = false);
      }
    }
  }

  void _openMentorInbox() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MentorInboxScreen(
          seniorService: _seniorService,
          chatService: widget.chatService,
          blockService: widget.blockService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final status = _mentorProfile.status;
    final showForm =
        _isEligible &&
        !_isLoadingStatus &&
        _loadError == null &&
        (status == MentorStatus.none || status == MentorStatus.rejected);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: context.primaryText,
        elevation: 0,
        title: const Text(AppStrings.becomeMentorTitle),
      ),
      body: ThreeDAmbientBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: ResponsiveCenter(
                maxWidth: 580,
                child: !_isEligible
                    ? _StatusMessageCard(
                        emoji: '🎓',
                        title: AppStrings.mentoringOpensThirdYear,
                        subtitle: AppStrings.mentoringEligibilityHint,
                      )
                    : _isLoadingStatus
                    ? const Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(),
                      )
                    : _loadError != null
                    ? GlassContainer(
                        padding: const EdgeInsets.all(24),
                        blurSigma: 18,
                        tintOpacity: 0.86,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusXLarge,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _loadError!,
                              style: textTheme.bodyLarge?.copyWith(
                                color: context.secondaryText,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            GradientButton(
                              label: AppStrings.retry,
                              onPressed: _loadStatus,
                            ),
                          ],
                        ),
                      )
                    : status == MentorStatus.pending
                    ? _StatusMessageCard(
                        emoji: '⏳',
                        title: AppStrings.mentorApplicationSent,
                        subtitle:
                            '${_mentorProfile.branch} • ${_mentorProfile.availability}',
                      )
                    : status == MentorStatus.approved
                    ? _ApprovedMentorPanel(
                        profile: _mentorProfile,
                        isUpdatingAvailability: _isUpdatingAvailability,
                        onToggleAvailable: _toggleAvailableNow,
                        onOpenInbox: _openMentorInbox,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (status == MentorStatus.rejected) ...[
                            GlassContainer(
                              padding: const EdgeInsets.all(16),
                              blurSigma: 16,
                              tintOpacity: 0.86,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusLarge,
                              ),
                              borderColor: AppColors.error.withValues(
                                alpha: 0.45,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.info_outline_rounded,
                                    color: AppColors.error,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      AppStrings.mentorRejectedBanner,
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: context.primaryText,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ).animate().fadeIn(duration: 200.ms),
                            const SizedBox(height: 14),
                          ],
                          if (showForm) _buildApplicationForm(context),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildApplicationForm(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GlassContainer(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      blurSigma: 18,
      tintOpacity: 0.86,
      borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const ThreeDEmojiBadge(emoji: '🙌', size: 46, emojiSize: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.currentUser.name,
                        style: textTheme.titleMedium,
                      ),
                      Text(
                        '${AppStrings.formatAcademicYear(widget.currentUser.year)} • ${widget.currentUser.college}',
                        style: textTheme.bodySmall?.copyWith(
                          color: context.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(AppStrings.mentorBranchLabel, style: textTheme.titleMedium),
            const SizedBox(height: 8),
            TextFormField(
              controller: _branchController,
              maxLength: 60,
              textCapitalization: TextCapitalization.words,
              cursorColor: context.accentColor,
              style: textTheme.bodyLarge?.copyWith(color: context.primaryText),
              decoration: InputDecoration(
                hintText: AppStrings.mentorBranchHint,
                counterText: '',
                fillColor: context.mutedSurface,
              ),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return 'Enter your branch or stream';
                }
                return SeniorService.validateSafety(trimmed);
              },
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.mentorTopicsPrompt,
                    style: textTheme.titleMedium,
                  ),
                ),
                Text(
                  '${_selectedTopics.length}/4',
                  style: textTheme.bodySmall?.copyWith(
                    color: context.secondaryText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: SeniorTopic.values.map((topic) {
                final selected = _selectedTopics.contains(topic);
                return PillChip(
                  label: topic.label,
                  emoji: topic.emoji,
                  isSelected: selected,
                  onTap: () => _toggleTopic(topic),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.bioLabel,
                    style: textTheme.titleMedium,
                  ),
                ),
                Text(
                  '${_bioController.text.length}/150',
                  style: textTheme.bodySmall?.copyWith(
                    color: context.secondaryText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _bioController,
              maxLength: 150,
              minLines: 3,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              cursorColor: context.accentColor,
              style: textTheme.bodyLarge?.copyWith(color: context.primaryText),
              decoration: InputDecoration(
                hintText: AppStrings.mentorBioHint,
                counterText: '',
                fillColor: context.mutedSurface,
              ),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return 'Write a short bio so juniors know how you can help';
                }
                return SeniorService.validateSafety(trimmed);
              },
            ),
            const SizedBox(height: 18),
            Text(
              AppStrings.mentorAvailabilityLabel,
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _availabilityController,
              maxLength: 60,
              textCapitalization: TextCapitalization.sentences,
              cursorColor: context.accentColor,
              style: textTheme.bodyLarge?.copyWith(color: context.primaryText),
              decoration: InputDecoration(
                hintText: AppStrings.mentorAvailabilityHint,
                counterText: '',
                fillColor: context.mutedSurface,
              ),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return 'Share when juniors can usually reach you';
                }
                return SeniorService.validateSafety(trimmed);
              },
            ),
            const SizedBox(height: 22),
            GradientButton(
              label: _mentorProfile.status == MentorStatus.rejected
                  ? AppStrings.updateApplicationButton
                  : AppStrings.applyButton,
              trailingIcon: Icons.check_circle_outline_rounded,
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 240.ms);
  }
}

class _StatusMessageCard extends StatelessWidget {
  const _StatusMessageCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
  });

  final String emoji;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GlassContainer(
      padding: const EdgeInsets.all(24),
      blurSigma: 18,
      tintOpacity: 0.86,
      borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ThreeDEmojiBadge(emoji: emoji, size: 64, emojiSize: 32),
          const SizedBox(height: 16),
          Text(title, style: textTheme.titleLarge, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: textTheme.bodyMedium?.copyWith(color: context.secondaryText),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ).animate().fadeIn(duration: 240.ms);
  }
}

class _ApprovedMentorPanel extends StatelessWidget {
  const _ApprovedMentorPanel({
    required this.profile,
    required this.isUpdatingAvailability,
    required this.onToggleAvailable,
    required this.onOpenInbox,
  });

  final MyMentorProfile profile;
  final bool isUpdatingAvailability;
  final ValueChanged<bool> onToggleAvailable;
  final VoidCallback onOpenInbox;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GlassContainer(
      padding: const EdgeInsets.all(24),
      blurSigma: 18,
      tintOpacity: 0.86,
      borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Center(
            child: ThreeDEmojiBadge(
              emoji: '✅',
              size: 64,
              emojiSize: 30,
              colors: [Color(0xFF10B981), Color(0xFF0EA5A4)],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            AppStrings.mentorApprovedBanner,
            style: textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            '${profile.branch} • ${profile.availability}',
            style: textTheme.bodyMedium?.copyWith(color: context.secondaryText),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: context.mutedSurface,
              borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      AppStrings.availableNowToggle,
                      style: textTheme.titleSmall?.copyWith(
                        color: context.primaryText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Switch.adaptive(
                    value: profile.isAvailableNow,
                    activeTrackColor: AppColors.success,
                    onChanged: isUpdatingAvailability
                        ? null
                        : onToggleAvailable,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          GradientButton(
            label: AppStrings.openMentorInbox,
            trailingIcon: Icons.inbox_rounded,
            onPressed: onOpenInbox,
          ),
        ],
      ),
    ).animate().fadeIn(duration: 240.ms);
  }
}
