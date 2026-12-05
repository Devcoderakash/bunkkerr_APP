import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/app_user.dart';
import '../services/verification_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';
import 'college_details_screen.dart';
import 'main_shell.dart';

/// Displays live student verification status (pending, rejected, approved)
/// backed by Postgres Realtime profile updates.
class VerificationStatusScreen extends StatefulWidget {
  const VerificationStatusScreen({
    super.key,
    required this.user,
    this.verificationService,
  });

  final AppUser user;
  final VerificationService? verificationService;

  @override
  State<VerificationStatusScreen> createState() =>
      _VerificationStatusScreenState();
}

class _VerificationStatusScreenState extends State<VerificationStatusScreen> {
  late final VerificationService _verificationService =
      widget.verificationService ?? const VerificationService();

  StreamSubscription<AppUser>? _profileSub;
  late AppUser _user;
  String? _rejectionReason;
  bool _isLoading = true;
  bool _celebrated = false;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _rejectionReason = widget.user.rejectionReason;
    _loadAndSubscribe();
  }

  @override
  void dispose() {
    _profileSub?.cancel();
    super.dispose();
  }

  Future<void> _loadAndSubscribe() async {
    _profileSub = _verificationService.watchMyProfile(_user).listen((updated) {
      if (!mounted) return;
      final justApproved = !_user.isApproved && updated.isApproved;
      setState(() {
        _user = updated;
        _rejectionReason = updated.rejectionReason ?? _rejectionReason;
      });
      if (justApproved && !_celebrated) {
        _celebrated = true;
        HapticFeedback.lightImpact();
      }
    });

    try {
      final info = await _verificationService.getMyVerification();
      if (!mounted) return;
      setState(() {
        _user = _user.copyWith(
          verificationStatus: info.status,
          isVerified: info.isApproved,
          verifiedAt: info.verifiedAt,
          rejectionReason: info.rejectionReason,
        );
        _rejectionReason = info.rejectionReason ?? _rejectionReason;
        _isLoading = false;
      });
      if (info.isApproved && !_celebrated) {
        _celebrated = true;
        HapticFeedback.lightImpact();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _openHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => MainShell(initialUser: _user)),
      (route) => false,
    );
  }

  void _openResubmit() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => CollegeDetailsScreen(
          user: _user,
          verificationService: _verificationService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final status = _user.effectiveVerificationStatus;

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ResponsiveCenter(
                maxWidth: 460,
                child: GlassCard(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  borderRadius: BorderRadius.circular(AppTheme.radiusBento),
                  child: _isLoading
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SkeletonBox(
                              height: 76,
                              width: 76,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            const SizedBox(height: 18),
                            SkeletonBox(
                              height: 24,
                              width: 220,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            const SizedBox(height: 12),
                            SkeletonBox(
                              height: 16,
                              width: 260,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            const SizedBox(height: 24),
                            SkeletonBox(
                              height: 52,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ],
                        )
                      : _buildBody(
                          context,
                          textTheme,
                          status,
                          disableAnimations,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    TextTheme textTheme,
    String status,
    bool disableAnimations,
  ) {
    if (status == 'approved' && _user.isApproved) {
      final card = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Mascot(mood: MascotMood.cheer, size: 78),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: context.candyFill(CandyTone.mint),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.verified_rounded,
                  color: AppColors.success,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  'Verified student',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            AppStrings.statusApprovedTitle,
            style: textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.statusApprovedSubtitle,
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          InkButton(
            label: AppStrings.continueHomeButton,
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: _openHome,
          ),
        ],
      );
      return disableAnimations
          ? card
          : card
                .animate()
                .fadeIn(duration: 320.ms)
                .scale(
                  begin: const Offset(0.95, 0.95),
                  end: const Offset(1, 1),
                  duration: 320.ms,
                );
    }

    if (status == 'rejected') {
      final reason = (_rejectionReason?.trim().isNotEmpty == true)
          ? _rejectionReason!.trim()
          : AppStrings.statusRejectedDefaultReason;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Mascot(mood: MascotMood.sleepy, size: 74),
          const SizedBox(height: 16),
          Text(
            AppStrings.statusRejectedTitle,
            style: textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.errorTintBg,
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
              border: Border.all(
                color: AppColors.error.withValues(alpha: 0.35),
              ),
            ),
            child: Text(
              reason,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.error),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 22),
          InkButton(
            label: AppStrings.resubmitButton,
            trailingIcon: Icons.refresh_rounded,
            onPressed: _openResubmit,
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: TextButton(
              onPressed: _openHome,
              child: const Text(AppStrings.browseWhileWaitingButton),
            ),
          ),
        ],
      );
    }

    if (status == 'pending') {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Mascot(mood: MascotMood.happy, size: 74),
          const SizedBox(height: 16),
          Text(
            AppStrings.statusPendingTitle,
            style: textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.statusPendingSubtitle,
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 22),
          InkButton(
            label: AppStrings.browseWhileWaitingButton,
            trailingIcon: Icons.explore_outlined,
            onPressed: _openHome,
          ),
        ],
      );
    }

    // Unverified (not yet submitted)
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Mascot(mood: MascotMood.happy, size: 74),
        const SizedBox(height: 16),
        Text(
          AppStrings.statusNeedSubmitTitle,
          style: textTheme.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          AppStrings.statusNeedSubmitSubtitle,
          style: textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 22),
        InkButton(
          label: AppStrings.uploadIdButton,
          trailingIcon: Icons.badge_outlined,
          onPressed: _openResubmit,
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: TextButton(
            onPressed: _openHome,
            child: const Text(AppStrings.browseForNowButton),
          ),
        ),
      ],
    );
  }
}
