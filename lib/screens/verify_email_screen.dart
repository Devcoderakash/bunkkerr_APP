import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../services/supabase_config.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/app_text_field.dart';
import '../widgets/design/design_system.dart';
import '../widgets/gradient_button.dart';
import '../widgets/onboarding_router.dart';
import '../widgets/responsive_center.dart';

/// Displays clear email-confirmation instructions, a cooldown-protected resend
/// action, and a clean return path to [LoginScreen].
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.email,
    this.fromLogin = false,
    this.authService,
  });

  final String email;
  final bool fromLogin;
  final AuthService? authService;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _otpController = TextEditingController();
  late final AuthService _authService;
  StreamSubscription<AuthState>? _authSubscription;
  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;
  bool _isResending = false;
  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? const AuthService();
    // Fresh signups just triggered an email send; guard immediate re-taps.
    if (!widget.fromLogin) {
      _startCooldown(45);
    }
    if (widget.authService == null && SupabaseConfig.isEnabled) {
      _authSubscription = SupabaseConfig.client.auth.onAuthStateChange.listen((
        state,
      ) async {
        if (state.event == AuthChangeEvent.signedIn &&
            state.session != null &&
            mounted) {
          final user = await AuthService.restoreCurrentUser();
          if (!mounted || user == null) return;
          showAppSnackBar(context, AppStrings.emailConfirmedWelcome);
          navigateAfterAuth(context, user, afterEmailConfirmation: true);
        }
      });
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _cooldownTimer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds -= 1);
      }
    });
  }

  Future<void> _handleVerifyOtp() async {
    if (_isVerifying) return;
    final code = _otpController.text.trim();
    if (code.length < 6) {
      showAppSnackBar(context, AppStrings.otpLengthError, isError: true);
      return;
    }

    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    setState(() => _isVerifying = true);
    try {
      final user = await _authService.verifyEmailOtp(
        email: widget.email,
        code: code,
      );
      if (!mounted) return;
      showAppSnackBar(context, AppStrings.emailConfirmedWelcome);
      navigateAfterAuth(context, user, afterEmailConfirmation: true);
    } on AuthRateLimitException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    } on AuthException catch (error) {
      if (!mounted) return;
      final message = error.message.trim().isNotEmpty
          ? error.message.trim()
          : AppStrings.otpInvalidError;
      showAppSnackBar(context, message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppStrings.otpInvalidError,
        isError: true,
        onRetry: _handleVerifyOtp,
      );
    } finally {
      if (mounted) {
        setState(() => _isVerifying = false);
      }
    }
  }

  Future<void> _handleResend() async {
    if (_isResending || _cooldownSeconds > 0) return;
    setState(() => _isResending = true);
    try {
      await _authService.resendConfirmationEmail(widget.email);
      if (!mounted) return;
      _startCooldown(60);
      showAppSnackBar(context, AppStrings.resendEmailSuccess);
    } on AuthRateLimitException catch (error) {
      if (!mounted) return;
      _startCooldown(60);
      showAppSnackBar(context, error.message, isError: true);
    } on AuthException catch (error) {
      if (!mounted) return;
      final message = error.message.trim().isNotEmpty
          ? error.message.trim()
          : AppStrings.emailRateLimitError;
      showAppSnackBar(context, message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not resend email right now. Please try again shortly.',
        isError: true,
        onRetry: _handleResend,
      );
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
    }
  }

  void _returnToSignIn() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(widget.email);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
              child: ResponsiveCenter(
                maxWidth: 440,
                child:
                    GlassCard(
                          padding: const EdgeInsets.fromLTRB(24, 24, 24, 26),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusBento,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Blob3D(
                                    emoji: '📬',
                                    tone: CandyTone.lavender,
                                    size: 54,
                                    borderRadius: 18,
                                  ),
                                  IconButton(
                                    constraints: const BoxConstraints(
                                      minWidth: 48,
                                      minHeight: 48,
                                    ),
                                    onPressed: _returnToSignIn,
                                    icon: Icon(
                                      Icons.close_rounded,
                                      color: context.secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Text(
                                AppStrings.verifyEmailTitle,
                                style: textTheme.headlineLarge,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                AppStrings.verifyEmailSubtitle,
                                style: textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: context.chipTintBg,
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusMedium,
                                  ),
                                  border: Border.all(
                                    color: context.accentColor.withValues(
                                      alpha: 0.28,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.alternate_email_rounded,
                                      size: 18,
                                      color: context.chipTintFg,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: SelectableText(
                                        widget.email,
                                        style: textTheme.titleSmall?.copyWith(
                                          color: context.chipTintFg,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              const _InstructionStep(
                                number: '1',
                                text: AppStrings.verifyEmailStep1,
                              ),
                              const SizedBox(height: 10),
                              const _InstructionStep(
                                number: '2',
                                text: AppStrings.verifyEmailStep2,
                              ),
                              const SizedBox(height: 10),
                              const _InstructionStep(
                                number: '3',
                                text: AppStrings.verifyEmailStep3,
                              ),
                              const SizedBox(height: 18),
                              AppTextField(
                                controller: _otpController,
                                hintText: AppStrings.otpCodeHint,
                                prefixIcon: Icons.pin_outlined,
                                keyboardType: TextInputType.number,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _handleVerifyOtp(),
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(6),
                                ],
                              ),
                              const SizedBox(height: 14),
                              GradientButton(
                                label: AppStrings.verifyCodeButton,
                                trailingIcon: Icons.verified_rounded,
                                isLoading: _isVerifying,
                                onPressed: _handleVerifyOtp,
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: (_isResending || _isVerifying)
                                    ? null
                                    : _returnToSignIn,
                                icon: const Icon(Icons.login_rounded, size: 18),
                                label: const Text(
                                  AppStrings.backToSignInButton,
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(48),
                                  foregroundColor: context.primaryText,
                                  side: BorderSide(
                                    color: context.borderColor.withValues(
                                      alpha: 0.9,
                                    ),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppTheme.radiusMedium,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Center(
                                child: TextButton.icon(
                                  onPressed:
                                      (_isResending ||
                                          _isVerifying ||
                                          _cooldownSeconds > 0)
                                      ? null
                                      : _handleResend,
                                  icon: _isResending
                                      ? SizedBox(
                                          width: 15,
                                          height: 15,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: context.accentColor,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.refresh_rounded,
                                          size: 17,
                                        ),
                                  label: Text(
                                    _cooldownSeconds > 0
                                        ? AppStrings.resendEmailCooldown(
                                            _cooldownSeconds,
                                          )
                                        : AppStrings.resendEmailButton,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                        .animate()
                        .fadeIn(duration: 320.ms)
                        .slideY(begin: 0.04, end: 0, duration: 320.ms),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InstructionStep extends StatelessWidget {
  const _InstructionStep({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.chipTintBg,
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: textTheme.bodySmall?.copyWith(
              color: context.chipTintFg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(text, style: textTheme.bodyMedium),
          ),
        ),
      ],
    );
  }
}
