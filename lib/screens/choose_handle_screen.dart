import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/app_user.dart';
import '../services/social_service.dart';
import '../services/supabase_error_mapper.dart';
import '../services/verification_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/app_text_field.dart';
import '../widgets/design/design_system.dart';
import '../widgets/gradient_button.dart';
import '../widgets/onboarding_router.dart';
import '../widgets/responsive_center.dart';

/// Mandatory Bunkkerrs ID (`@handle`) selector during onboarding and handle changes.
class ChooseHandleScreen extends StatefulWidget {
  const ChooseHandleScreen({
    super.key,
    required this.user,
    this.isEditing = false,
    this.afterEmailConfirmation = false,
    this.socialService,
    this.verificationService,
  });

  final AppUser user;
  final bool isEditing;
  final bool afterEmailConfirmation;
  final SocialService? socialService;
  final VerificationService? verificationService;

  @override
  State<ChooseHandleScreen> createState() => _ChooseHandleScreenState();
}

class _ChooseHandleScreenState extends State<ChooseHandleScreen> {
  late final SocialService _socialService;
  late final TextEditingController _controller;

  Timer? _debounce;
  List<String> _suggestions = const [];
  HandleCheckResult? _checkResult;
  bool _checking = false;
  bool _saving = false;
  String? _submitError;

  bool get _inCooldown {
    final existing = widget.user.handle?.trim() ?? '';
    final changedAt = widget.user.handleChangedAt;
    if (!widget.isEditing || existing.isEmpty || changedAt == null) {
      return false;
    }
    return DateTime.now().difference(changedAt).inDays < 14;
  }

  int get _cooldownDaysLeft {
    final changedAt = widget.user.handleChangedAt;
    if (changedAt == null) return 0;
    final nextAt = changedAt.add(const Duration(days: 14));
    final diff = nextAt.difference(DateTime.now()).inDays;
    return diff < 1 ? 1 : diff;
  }

  @override
  void initState() {
    super.initState();
    _socialService = widget.socialService ?? const SocialService();
    _controller = TextEditingController(text: widget.user.handle ?? '');
    _loadSuggestions();
    if (_controller.text.trim().isNotEmpty) {
      _runCheck(_controller.text);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadSuggestions() async {
    try {
      final list = await _socialService.suggestHandles(
        nameSeed: widget.user.name,
      );
      if (!mounted) return;
      setState(() => _suggestions = list);
    } catch (_) {
      // Suggestions are optional helpers.
    }
  }

  void _onHandleChanged(String value) {
    setState(() {
      _submitError = null;
      _checkResult = null;
    });
    _debounce?.cancel();
    final norm = SocialService.normalizeHandle(value);
    if (norm.isEmpty) {
      setState(() => _checking = false);
      return;
    }
    final localErr = SocialService.validateHandleFormat(norm);
    if (localErr != null) {
      setState(() {
        _checking = false;
        _checkResult = HandleCheckResult(
          available: false,
          normalized: norm,
          reason: localErr,
        );
      });
      return;
    }
    setState(() => _checking = true);
    _debounce = Timer(const Duration(milliseconds: 280), () => _runCheck(norm));
  }

  Future<void> _runCheck(String raw) async {
    final norm = SocialService.normalizeHandle(raw);
    try {
      final result = await _socialService.checkHandleAvailable(norm);
      if (!mounted) return;
      if (SocialService.normalizeHandle(_controller.text) != norm) return;
      setState(() {
        _checking = false;
        _checkResult = result;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _checking = false);
    }
  }

  Future<void> _submit() async {
    if (_saving || _inCooldown) return;
    final norm = SocialService.normalizeHandle(_controller.text);
    final localErr = SocialService.validateHandleFormat(norm);
    if (localErr != null) {
      setState(() => _submitError = AppStrings.handleInvalidError);
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _saving = true;
      _submitError = null;
    });
    try {
      final savedHandle = await _socialService.setHandle(norm);
      if (!mounted) return;
      final updated = widget.user.copyWith(
        handle: savedHandle,
        handleChangedAt: DateTime.now(),
      );
      showAppSnackBar(context, 'Your Bunkkerrs ID is @$savedHandle');
      if (widget.isEditing) {
        Navigator.of(context).pop(updated);
      } else {
        navigateAfterAuth(
          context,
          updated,
          afterEmailConfirmation: widget.afterEmailConfirmation,
          verificationService: widget.verificationService,
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _submitError = SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: AppStrings.handleInvalidError,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final norm = SocialService.normalizeHandle(_controller.text);
    final isSameExisting =
        widget.user.handle != null &&
        widget.user.handle!.toLowerCase() == norm &&
        norm.isNotEmpty;

    String? helperText;
    Color helperColor = context.secondaryText;
    if (_submitError != null) {
      helperText = _submitError;
      helperColor = AppColors.error;
    } else if (_checking) {
      helperText = 'Checking @$norm availability...';
    } else if (_checkResult != null && norm.isNotEmpty) {
      if (isSameExisting) {
        helperText = '@$norm is your current Bunkkerrs ID';
        helperColor = context.accentColor;
      } else if (_checkResult!.available) {
        helperText = '@${_checkResult!.normalized} is available';
        helperColor = AppColors.success;
      } else {
        helperText = _checkResult!.reason == 'handle_taken'
            ? AppStrings.handleTakenError
            : AppStrings.handleInvalidError;
        helperColor = AppColors.error;
      }
    }

    final canSave =
        !_saving &&
        !_inCooldown &&
        norm.length >= 3 &&
        SocialService.validateHandleFormat(norm) == null &&
        (_checkResult == null || _checkResult!.available || isSameExisting);

    return Scaffold(
      appBar: widget.isEditing
          ? AppBar(
              title: const Text('Change Bunkkerrs ID'),
              backgroundColor: context.bgColor,
              elevation: 0,
            )
          : null,
      body: AuroraBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
              child: ResponsiveCenter(
                maxWidth: 460,
                child: GlassCard(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 26),
                  borderRadius: BorderRadius.circular(AppTheme.radiusBento),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Blob3D(
                          emoji: '🪪',
                          tone: CandyTone.lavender,
                          size: 54,
                          borderRadius: 18,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        widget.isEditing
                            ? 'Update your Bunkkerrs ID'
                            : 'Claim your Bunkkerrs ID',
                        style: textTheme.headlineLarge,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pick a unique @username (3–20 chars: a–z, 0–9, . or _). You can change it once every 14 days.',
                        style: textTheme.bodyMedium,
                      ),
                      if (_inCooldown) ...[
                        const SizedBox(height: 14),
                        BentoTile(
                          tone: CandyTone.peach,
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.schedule_rounded,
                                color: AppColors.accentPeach,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'You changed your ID recently. Next change available in $_cooldownDaysLeft day(s).',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: context.primaryText,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      AppTextField(
                        controller: _controller,
                        labelText: 'Bunkkerrs ID',
                        hintText: 'riya.exe',
                        prefixIcon: Icons.alternate_email_rounded,
                        readOnly: _inCooldown,
                        textInputAction: TextInputAction.done,
                        onChanged: _onHandleChanged,
                        onFieldSubmitted: (_) => canSave ? _submit() : null,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[a-zA-Z0-9._@]'),
                          ),
                          LengthLimitingTextInputFormatter(21),
                        ],
                      ),
                      if (helperText != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          helperText,
                          style: textTheme.bodySmall?.copyWith(
                            color: helperColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      if (_suggestions.isNotEmpty && !_inCooldown) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Suggestions',
                          style: textTheme.labelMedium?.copyWith(
                            color: context.secondaryText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _suggestions
                              .map(
                                (s) => PillChip(
                                  label: '@$s',
                                  isSelected: norm == s,
                                  onTap: () {
                                    _controller.text = s;
                                    _onHandleChanged(s);
                                  },
                                ),
                              )
                              .toList(),
                        ),
                      ],
                      const SizedBox(height: 22),
                      GradientButton(
                        label: widget.isEditing
                            ? 'Save new ID'
                            : 'Save & continue',
                        trailingIcon: Icons.arrow_forward_rounded,
                        isLoading: _saving,
                        onPressed: canSave ? _submit : null,
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 240.ms),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
