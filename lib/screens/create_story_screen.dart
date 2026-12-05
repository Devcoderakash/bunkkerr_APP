import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_user.dart';
import '../models/story.dart';
import '../services/story_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';
import '../widgets/verified_action_guard.dart';

/// Composer screen for posting a 24-hour campus text story (max 200 chars, max 5/day).
class CreateStoryScreen extends StatefulWidget {
  const CreateStoryScreen({
    super.key,
    required this.currentUser,
    this.storyService,
  });

  final AppUser currentUser;
  final StoryService? storyService;

  @override
  State<CreateStoryScreen> createState() => _CreateStoryScreenState();
}

class _CreateStoryScreenState extends State<CreateStoryScreen> {
  late final StoryService _storyService;
  final _textController = TextEditingController();

  StoryGradient _gradient = StoryGradient.violetPulse;
  StoryMood _mood = StoryMood.chilling;
  StoryAudience _audience = StoryAudience.college;
  bool _submitting = false;

  bool get _isEligibleFemale =>
      widget.currentUser.isApproved &&
      widget.currentUser.gender?.toLowerCase() == 'female';

  @override
  void initState() {
    super.initState();
    _storyService = widget.storyService ?? const StoryService();
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    final clean = _textController.text.trim();
    if (clean.isEmpty) {
      showAppSnackBar(
        context,
        'Write a short campus update before sharing.',
        isError: true,
      );
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _submitting = true);
    try {
      final created = await _storyService.createStory(
        text: clean,
        gradient: _gradient,
        mood: _mood,
        audience: _audience,
      );
      if (!mounted) return;
      showAppSnackBar(context, 'Story shared for 24 hours');
      Navigator.of(context).pop(created);
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: 'Could not publish story right now.',
        ),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final availableAudiences = [
      StoryAudience.college,
      StoryAudience.followers,
      StoryAudience.buddies,
      if (_isEligibleFemale) StoryAudience.girlsOnly,
    ];
    final previewText = _textController.text.trim();

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        title: const Text('New campus story'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: _submitting ? null : _publish,
              child: _submitting
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.accentColor,
                      ),
                    )
                  : const Text(
                      'Share',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          child: ResponsiveCenter(
            maxWidth: 620,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Live story preview card
                Container(
                  constraints: const BoxConstraints(minHeight: 220),
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: _gradient.colors,
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusBento),
                    boxShadow: context.softTintedShadow(_gradient.colors.first),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        runAlignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${_mood.emoji} ${_mood.label}',
                              style: textTheme.labelMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _audience.icon,
                                  size: 13,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  _audience.label,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        previewText.isEmpty
                            ? 'What’s the scene on campus right now?'
                            : previewText,
                        textAlign: TextAlign.center,
                        style: textTheme.headlineSmall?.copyWith(
                          color: Colors.white.withValues(
                            alpha: previewText.isEmpty ? 0.65 : 1.0,
                          ),
                          fontWeight: FontWeight.w700,
                          height: 1.32,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        '${widget.currentUser.name} • 24h story',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _textController,
                        maxLength: 200,
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Your 24-hour story (max 200 chars)',
                          hintText: 'Grabbing cold coffee near library...',
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text('Background', style: textTheme.labelLarge),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final g in StoryGradient.values)
                            Semantics(
                              button: true,
                              label: g.label,
                              selected: _gradient == g,
                              child: GestureDetector(
                                onTap: () => setState(() => _gradient = g),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(colors: g.colors),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _gradient == g
                                          ? context.primaryText
                                          : Colors.white.withValues(alpha: 0.5),
                                      width: _gradient == g ? 3 : 1.5,
                                    ),
                                  ),
                                  child: _gradient == g
                                      ? const Icon(
                                          Icons.check_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text('Mood tag', style: textTheme.labelLarge),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final mood in StoryMood.values)
                            PillChip(
                              label: mood.label,
                              emoji: mood.emoji,
                              isSelected: _mood == mood,
                              onTap: () => setState(() => _mood = mood),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text('Who can see this', style: textTheme.labelLarge),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final aud in availableAudiences)
                            PillChip(
                              label: aud.label,
                              icon: aud.icon,
                              tone: aud == StoryAudience.girlsOnly
                                  ? CandyTone.pink
                                  : CandyTone.lavender,
                              isSelected: _audience == aud,
                              onTap: () => setState(() => _audience = aud),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Stories automatically expire after 24 hours (max 5 per day).',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                InkButton(
                  label: 'Post story',
                  leadingIcon: Icons.auto_awesome_rounded,
                  isLoading: _submitting,
                  onPressed: _submitting ? null : _publish,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
