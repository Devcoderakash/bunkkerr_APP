import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';

import '../models/app_user.dart';
import '../services/verification_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/app_text_field.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';
import 'main_shell.dart';
import 'verification_status_screen.dart';

typedef IdPhotoPicker = Future<Uint8List?> Function(ImageSource source);

/// Collects enrollment number and EXIF-stripped ID card photo for student verification.
class CollegeDetailsScreen extends StatefulWidget {
  const CollegeDetailsScreen({
    super.key,
    required this.user,
    this.verificationService,
    this.photoPicker,
  });

  final AppUser user;
  final VerificationService? verificationService;
  final IdPhotoPicker? photoPicker;

  @override
  State<CollegeDetailsScreen> createState() => _CollegeDetailsScreenState();
}

class _CollegeDetailsScreenState extends State<CollegeDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _enrollmentController = TextEditingController();
  late final VerificationService _verificationService =
      widget.verificationService ?? const VerificationService();
  final ImagePicker _imagePicker = ImagePicker();

  Uint8List? _preparedBytes;
  bool _isPreparingPhoto = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _enrollmentController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _enrollmentController.dispose();
    super.dispose();
  }

  String _formatSizeLabel(int bytes) {
    final kb = (bytes / 1024).round();
    if (kb >= 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '$kb KB';
  }

  String? _validateEnrollment(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return AppStrings.enrollmentInvalidError;
    if (!VerificationService.isValidEnrollment(text)) {
      return AppStrings.enrollmentInvalidError;
    }
    return null;
  }

  Future<void> _pickPhoto(ImageSource source) async {
    if (_isPreparingPhoto || _isSubmitting) return;
    HapticFeedback.selectionClick();
    setState(() => _isPreparingPhoto = true);

    try {
      Uint8List? rawBytes;
      if (widget.photoPicker != null) {
        rawBytes = await widget.photoPicker!(source);
      } else {
        final picked = await _imagePicker.pickImage(
          source: source,
          maxWidth: 2000,
          maxHeight: 2000,
          imageQuality: 92,
        );
        if (picked != null) {
          rawBytes = await picked.readAsBytes();
        }
      }

      if (!mounted || rawBytes == null) return;
      final prepared = await _verificationService.prepareIdCardImage(rawBytes);
      if (!mounted) return;
      setState(() => _preparedBytes = prepared);
    } on VerificationException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, AppStrings.genericRetryError, isError: true);
    } finally {
      if (mounted) {
        setState(() => _isPreparingPhoto = false);
      }
    }
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting || _isPreparingPhoto) return;
    if (!_formKey.currentState!.validate()) return;
    if (_preparedBytes == null || _preparedBytes!.isEmpty) {
      showAppSnackBar(context, AppStrings.pickIdPhotoError, isError: true);
      return;
    }

    HapticFeedback.lightImpact();
    setState(() => _isSubmitting = true);
    try {
      await _verificationService.submitVerification(
        enrollmentNumber: _enrollmentController.text.trim(),
        compressedImageBytes: _preparedBytes!,
      );
      if (!mounted) return;
      final pendingUser = widget.user.copyWith(
        verificationStatus: 'pending',
        isVerified: false,
        clearRejectionReason: true,
      );
      showAppSnackBar(context, AppStrings.verificationSubmittedToast);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => VerificationStatusScreen(
            user: pendingUser,
            verificationService: _verificationService,
          ),
        ),
      );
    } on VerificationException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppStrings.networkError,
        isError: true,
        onRetry: _handleSubmit,
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _browseReadOnly() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => MainShell(initialUser: widget.user),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final enrollmentText = _enrollmentController.text.trim();
    final enrollmentOk =
        enrollmentText.isNotEmpty &&
        VerificationService.isValidEnrollment(enrollmentText);

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Mascot(mood: MascotMood.happy, size: 46),
            const Spacer(),
            Semantics(
              button: true,
              label: AppStrings.browseForNowButton,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: TextButton(
                  onPressed: _isSubmitting ? null : _browseReadOnly,
                  child: Text(
                    AppStrings.browseForNowButton,
                    style: textTheme.bodySmall?.copyWith(
                      color: context.accentColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(AppStrings.collegeDetailsTitle, style: textTheme.headlineLarge),
        const SizedBox(height: 6),
        Text(AppStrings.collegeDetailsSubtitle, style: textTheme.bodyMedium),
      ],
    );

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: ResponsiveCenter(
              maxWidth: 480,
              child: GlassCard(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
                borderRadius: BorderRadius.circular(AppTheme.radiusBento),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      disableAnimations
                          ? header
                          : header.animate().fadeIn(duration: 280.ms),
                      const SizedBox(height: 20),

                      // Read-only College card
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: context.candyFill(CandyTone.lavender),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMedium,
                          ),
                          border: Border.all(color: context.borderColor),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.school_rounded,
                              color: context.accentColor,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppStrings.collegeLockedLabel,
                                    style: textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.user.college,
                                    style: textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    AppStrings.collegeLockedHelper,
                                    style: textTheme.bodySmall?.copyWith(
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 18,
                              color: context.secondaryText,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Enrollment Number input with live format feedback
                      Text(
                        AppStrings.enrollmentNumberLabel,
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      AppTextField(
                        controller: _enrollmentController,
                        hintText: AppStrings.enrollmentNumberHint,
                        prefixIcon: Icons.badge_outlined,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.done,
                        maxLength: 20,
                        validator: _validateEnrollment,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            enrollmentOk
                                ? Icons.check_circle_rounded
                                : Icons.info_outline_rounded,
                            size: 15,
                            color: enrollmentOk
                                ? AppColors.success
                                : context.secondaryText,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              enrollmentText.isEmpty
                                  ? AppStrings.enrollmentHelper
                                  : (enrollmentOk
                                        ? 'Looks valid (${enrollmentText.length} chars)'
                                        : AppStrings.enrollmentInvalidError),
                              style: textTheme.bodySmall?.copyWith(
                                color: enrollmentOk
                                    ? AppColors.success
                                    : (enrollmentText.isNotEmpty
                                          ? AppColors.error
                                          : context.secondaryText),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Safety instruction BEFORE upload
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: context.candyFill(CandyTone.peach),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMedium,
                          ),
                          border: Border.all(
                            color: AppColors.accentPeach.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.privacy_tip_rounded,
                              color: AppColors.accentPeach,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                AppStrings.idCardSafetyNote,
                                style: textTheme.bodySmall?.copyWith(
                                  color: context.primaryText,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      Text(
                        AppStrings.idCardPhotoTitle,
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),

                      if (_isPreparingPhoto)
                        SkeletonBox(
                          height: 170,
                          borderRadius: BorderRadius.circular(20),
                        )
                      else if (_preparedBytes != null) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            constraints: const BoxConstraints(maxHeight: 210),
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: context.mutedSurface,
                              border: Border.all(color: context.borderColor),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Image.memory(
                              _preparedBytes!,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              Icons.verified_user_outlined,
                              size: 15,
                              color: AppColors.success,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${_formatSizeLabel(_preparedBytes!.lengthInBytes)} • ${AppStrings.exifStrippedNote}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.success,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),

                      Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              button: true,
                              label: AppStrings.takePhotoButton,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 48,
                                ),
                                child: OutlinedButton.icon(
                                  onPressed:
                                      (_isSubmitting || _isPreparingPhoto)
                                      ? null
                                      : () => _pickPhoto(ImageSource.camera),
                                  icon: const Icon(Icons.photo_camera_outlined),
                                  label: const Text(AppStrings.takePhotoButton),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Semantics(
                              button: true,
                              label: _preparedBytes == null
                                  ? AppStrings.chooseGalleryButton
                                  : AppStrings.changePhotoButton,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 48,
                                ),
                                child: OutlinedButton.icon(
                                  onPressed:
                                      (_isSubmitting || _isPreparingPhoto)
                                      ? null
                                      : () => _pickPhoto(ImageSource.gallery),
                                  icon: const Icon(
                                    Icons.photo_library_outlined,
                                  ),
                                  label: Text(
                                    _preparedBytes == null
                                        ? AppStrings.chooseGalleryButton
                                        : AppStrings.changePhotoButton,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),

                      InkButton(
                        label: AppStrings.submitVerificationButton,
                        trailingIcon: Icons.check_rounded,
                        isLoading: _isSubmitting,
                        onPressed: _handleSubmit,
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
