import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../services/supabase_config.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/app_text_field.dart';
import '../widgets/design/design_system.dart';
import '../widgets/gradient_button.dart';
import '../widgets/onboarding_router.dart';
import '../widgets/responsive_center.dart';
import 'signup_screen.dart';
import 'verify_email_screen.dart';

/// Light Gen Z Login screen using centralized English strings.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.authService});

  final AuthService? authService;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late final AuthService _authService =
      widget.authService ?? const AuthService();

  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static const int _maxFailedAttempts = 5;
  static const Duration _lockoutDuration = Duration(seconds: 60);

  bool _obscurePassword = true;
  bool _isLoading = false;
  int _failedAttempts = 0;
  DateTime? _lockoutUntil;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return AppStrings.emailRequiredError;
    if (!_emailPattern.hasMatch(email) || email.length > 254) {
      return AppStrings.emailInvalidError;
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return AppStrings.passwordRequiredError;
    if (password.length < 6) return AppStrings.passwordLengthError;
    return null;
  }

  Future<void> _handleLogin() async {
    if (_isLoading) return;
    final lockout = _lockoutUntil;
    if (lockout != null && DateTime.now().isBefore(lockout)) {
      final remaining = lockout.difference(DateTime.now()).inSeconds + 1;
      showAppSnackBar(
        context,
        'Too many attempts. Wait ${remaining}s and try again.',
        isError: true,
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    setState(() => _isLoading = true);
    try {
      final user = await _authService.login(
        _emailController.text.trim(),
        _passwordController.text,
      );
      _failedAttempts = 0;
      _lockoutUntil = null;
      if (!mounted) return;
      navigateAfterAuth(context, user);
    } on EmailConfirmationRequiredException catch (error) {
      if (!mounted) return;
      final confirmedEmail = await Navigator.of(context).push<String>(
        MaterialPageRoute<String>(
          builder: (_) => VerifyEmailScreen(
            email: error.email,
            fromLogin: true,
            authService: widget.authService,
          ),
        ),
      );
      if (!mounted) return;
      if (confirmedEmail != null && confirmedEmail.isNotEmpty) {
        _emailController.text = confirmedEmail;
      }
    } on AuthRateLimitException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    } on AuthException catch (error) {
      _failedAttempts += 1;
      if (_failedAttempts >= _maxFailedAttempts) {
        _lockoutUntil = DateTime.now().add(_lockoutDuration);
      }
      if (!mounted) return;
      final message = _failedAttempts >= _maxFailedAttempts
          ? 'Too many failed sign-in attempts. Please wait 60 seconds.'
          : (error.message.trim().isNotEmpty
                ? error.message.trim()
                : AppStrings.loginError);
      showAppSnackBar(context, message, isError: true);
    } catch (error) {
      if (!mounted) return;
      final message = SupabaseErrorMapper.friendlyMessage(
        error,
        fallback: AppStrings.loginError,
      );
      showAppSnackBar(context, message, isError: true, onRetry: _handleLogin);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleForgotPassword() async {
    if (!SupabaseConfig.isEnabled && widget.authService == null) {
      showAppSnackBar(context, AppStrings.forgotPasswordComingSoon);
      return;
    }
    final requestedEmail = await showDialog<String>(
      context: context,
      builder: (_) => _ForgotPasswordDialog(
        initialEmail: _emailController.text.trim(),
        validator: _validateEmail,
      ),
    );

    if (requestedEmail == null || requestedEmail.isEmpty || !mounted) return;

    try {
      await _authService.sendPasswordReset(requestedEmail);
      if (!mounted) return;
      showAppSnackBar(context, AppStrings.forgotPasswordSent);
    } on AuthRateLimitException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    } on AuthException catch (error) {
      if (!mounted) return;
      final message = error.message.trim().isNotEmpty
          ? error.message.trim()
          : AppStrings.loginError;
      showAppSnackBar(context, message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not send reset email right now.',
        isError: true,
      );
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
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: ResponsiveCenter(
                maxWidth: 440,
                child: GlassCard(
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                  borderRadius: BorderRadius.circular(AppTheme.radiusBento),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        AppStrings.welcomeBack,
                                        style: textTheme.headlineLarge,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        AppStrings.loginSubtitle,
                                        style: textTheme.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                BentoTile(
                                  tone: CandyTone.lavender,
                                  radius: 24,
                                  padding: const EdgeInsets.all(14),
                                  child: const Mascot(
                                    mood: MascotMood.cheer,
                                    size: 64,
                                  ),
                                ),
                              ],
                            )
                            .animate()
                            .fadeIn(duration: 400.ms)
                            .slideY(begin: -0.05, end: 0, duration: 400.ms),
                        const SizedBox(height: 24),

                        AppTextField(
                              controller: _emailController,
                              hintText: AppStrings.collegeEmailHint,
                              prefixIcon: Icons.mail_outline_rounded,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              validator: _validateEmail,
                            )
                            .animate()
                            .fadeIn(delay: 80.ms, duration: 360.ms)
                            .slideY(begin: 0.05, end: 0, duration: 360.ms),
                        const SizedBox(height: 14),

                        AppTextField(
                              controller: _passwordController,
                              hintText: AppStrings.passwordHint,
                              prefixIcon: Icons.lock_outline_rounded,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              validator: _validatePassword,
                              onFieldSubmitted: (_) => _handleLogin(),
                              suffixIcon: IconButton(
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                tooltip: _obscurePassword
                                    ? 'Show password'
                                    : 'Hide password',
                                onPressed: () {
                                  setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  );
                                },
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: context.secondaryText,
                                  size: 20,
                                ),
                              ),
                            )
                            .animate()
                            .fadeIn(delay: 140.ms, duration: 360.ms)
                            .slideY(begin: 0.05, end: 0, duration: 360.ms),

                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _isLoading
                                ? null
                                : _handleForgotPassword,
                            child: Text(
                              AppStrings.forgotPassword,
                              style: textTheme.bodySmall?.copyWith(
                                color: context.accentColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        GradientButton(
                              label: AppStrings.loginButton,
                              trailingIcon: Icons.arrow_forward_rounded,
                              isLoading: _isLoading,
                              onPressed: _handleLogin,
                            )
                            .animate()
                            .fadeIn(delay: 200.ms, duration: 360.ms)
                            .slideY(begin: 0.05, end: 0, duration: 360.ms),
                        const SizedBox(height: 16),

                        Center(
                          child: TextButton(
                            onPressed: _isLoading
                                ? null
                                : () async {
                                    final returnedEmail =
                                        await Navigator.of(
                                          context,
                                        ).push<String>(
                                          MaterialPageRoute<String>(
                                            builder: (_) => SignupScreen(
                                              authService: widget.authService,
                                            ),
                                          ),
                                        );
                                    if (!mounted) return;
                                    if (returnedEmail != null &&
                                        returnedEmail.isNotEmpty) {
                                      _emailController.text = returnedEmail;
                                    }
                                  },
                            child: Text.rich(
                              TextSpan(
                                style: textTheme.bodyMedium,
                                children: [
                                  const TextSpan(
                                    text: AppStrings.newHerePrompt,
                                  ),
                                  TextSpan(
                                    text: AppStrings.createAccountLink,
                                    style: TextStyle(
                                      color: context.accentColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ).animate().fadeIn(delay: 240.ms, duration: 360.ms),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({
    required this.initialEmail,
    required this.validator,
  });

  final String initialEmail;
  final String? Function(String?) validator;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialEmail,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusXLarge),
      ),
      title: const Text(AppStrings.forgotPasswordDialogTitle),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppStrings.forgotPasswordDialogBody,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _controller,
              hintText: AppStrings.collegeEmailHint,
              prefixIcon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              validator: widget.validator,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        TextButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop(_controller.text.trim());
          },
          child: const Text(AppStrings.sendResetLinkButton),
        ),
      ],
    );
  }
}
