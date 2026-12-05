import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/app_text_field.dart';
import '../widgets/design/design_system.dart';
import '../widgets/glass_container.dart';
import '../widgets/gradient_button.dart';
import '../widgets/onboarding_router.dart';
import '../widgets/responsive_center.dart';
import 'login_screen.dart';
import 'verify_email_screen.dart';

/// Light Gen Z Signup screen using centralized English strings.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key, this.authService});

  final AuthService? authService;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _collegeController = TextEditingController();
  late final AuthService _authService =
      widget.authService ?? const AuthService();

  String? _selectedYear;
  String? _selectedGender;
  bool _showGenderError = false;
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _collegeController.dispose();
    super.dispose();
  }

  String? _validateRequired(String? value, String fieldLabel) {
    if ((value?.trim() ?? '').isEmpty) {
      return AppStrings.fieldRequiredError(fieldLabel);
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return AppStrings.emailRequiredError;
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(email) ||
        email.length > 254) {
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

  Future<void> _handleSignup() async {
    if (_isLoading) return;
    final formValid = _formKey.currentState!.validate();
    final genderMissing = _selectedGender == null;
    setState(() => _showGenderError = genderMissing);

    if (!formValid || genderMissing) return;

    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    setState(() => _isLoading = true);
    try {
      final user = await _authService.signup(
        _nameController.text.trim(),
        _emailController.text.trim(),
        _passwordController.text,
        _collegeController.text.trim(),
        _selectedYear!,
        _selectedGender!,
      );
      if (!mounted) return;
      navigateAfterAuth(context, user, afterEmailConfirmation: true);
    } on EmailConfirmationRequiredException catch (error) {
      if (!mounted) return;
      final navigator = Navigator.of(context);
      final verifyRoute = MaterialPageRoute<String>(
        builder: (_) => VerifyEmailScreen(
          email: error.email,
          fromLogin: error.fromLogin,
          authService: widget.authService,
        ),
      );
      if (navigator.canPop()) {
        navigator.pop<String>(error.email);
        navigator.push<String>(verifyRoute);
      } else {
        navigator.pushReplacement<String, void>(verifyRoute);
      }
    } on AuthRateLimitException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    } on AuthException catch (error) {
      if (!mounted) return;
      final message =
          error.message.toLowerCase().contains('college_not_supported')
          ? AppStrings.collegeNotSupportedError
          : (error.message.trim().isNotEmpty
                ? error.message.trim()
                : AppStrings.signupError);
      showAppSnackBar(context, message, isError: true);
    } catch (error) {
      if (!mounted) return;
      final message = SupabaseErrorMapper.friendlyMessage(
        error,
        fallback: AppStrings.signupError,
      );
      showAppSnackBar(context, message, isError: true, onRetry: _handleSignup);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _goToLogin() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: ResponsiveCenter(
              maxWidth: 460,
              child: GlassCard(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
                borderRadius: BorderRadius.circular(AppTheme.radiusBento),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const BrandLogoBadge(
                            size: 46,
                            borderRadius: 15,
                            glowOpacity: 0.30,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            AppStrings.brandHandle,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const Spacer(),
                          if (Navigator.of(context).canPop())
                            IconButton(
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              onPressed: _goToLogin,
                              icon: Icon(
                                Icons.close_rounded,
                                color: context.secondaryText,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(AppStrings.joinTitle, style: textTheme.headlineLarge)
                          .animate()
                          .fadeIn(duration: 380.ms)
                          .slideY(begin: -0.06, end: 0, duration: 380.ms),
                      const SizedBox(height: 4),
                      Text(
                        AppStrings.signupSubtitle,
                        style: textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 22),

                      AppTextField(
                        controller: _nameController,
                        hintText: AppStrings.fullNameHint,
                        prefixIcon: Icons.person_outline_rounded,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        validator: (value) => _validateRequired(value, 'name'),
                      ),
                      const SizedBox(height: 14),

                      AppTextField(
                        controller: _emailController,
                        hintText: AppStrings.collegeEmailHint,
                        prefixIcon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: _validateEmail,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        AppStrings.collegeEmailRequiredNote,
                        style: textTheme.bodySmall?.copyWith(fontSize: 12),
                      ),
                      const SizedBox(height: 14),

                      AppTextField(
                        controller: _passwordController,
                        hintText: AppStrings.passwordHint,
                        prefixIcon: Icons.lock_outline_rounded,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.next,
                        validator: _validatePassword,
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
                      ),
                      const SizedBox(height: 14),

                      AppTextField(
                        controller: _collegeController,
                        hintText: AppStrings.collegeNameHint,
                        prefixIcon: Icons.school_outlined,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        validator: (value) =>
                            _validateRequired(value, 'college name'),
                      ),
                      const SizedBox(height: 14),

                      DropdownButtonFormField<String>(
                        initialValue: _selectedYear,
                        dropdownColor: context.surfaceColor,
                        iconEnabledColor: context.secondaryText,
                        style: textTheme.bodyLarge,
                        decoration: InputDecoration(
                          hintText: AppStrings.yearHint,
                          prefixIcon: Icon(
                            Icons.calendar_today_outlined,
                            color: context.secondaryText,
                            size: 20,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 16,
                          ),
                        ),
                        items: _authService.availableYears
                            .map(
                              (year) => DropdownMenuItem<String>(
                                value: year,
                                child: Text(
                                  AppStrings.formatAcademicYear(year),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _selectedYear = value),
                        validator: (value) =>
                            value == null ? AppStrings.yearRequiredError : null,
                      ),
                      const SizedBox(height: 20),

                      Text(
                        AppStrings.genderLabel,
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),

                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: _authService.availableGenders.map((gender) {
                          final isSelected = _selectedGender == gender;
                          return PillChip(
                            label: gender,
                            isSelected: isSelected,
                            onTap: () {
                              setState(() {
                                _selectedGender = gender;
                                _showGenderError = false;
                              });
                            },
                          );
                        }).toList(),
                      ),

                      if (_showGenderError) ...[
                        const SizedBox(height: 8),
                        Text(
                          AppStrings.genderRequiredError,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),

                      Text(
                        AppStrings.genderSafetyNote,
                        style: textTheme.bodySmall,
                      ),
                      const SizedBox(height: 24),

                      GradientButton(
                        label: AppStrings.createAccountButton,
                        trailingIcon: Icons.arrow_forward_rounded,
                        isLoading: _isLoading,
                        onPressed: _handleSignup,
                      ),
                      const SizedBox(height: 14),

                      Center(
                        child: TextButton(
                          onPressed: _isLoading ? null : _goToLogin,
                          child: Text.rich(
                            TextSpan(
                              style: textTheme.bodyMedium,
                              children: [
                                const TextSpan(
                                  text: AppStrings.alreadyHaveAccountPrompt,
                                ),
                                TextSpan(
                                  text: AppStrings.loginButton,
                                  style: TextStyle(
                                    color: context.accentColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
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
