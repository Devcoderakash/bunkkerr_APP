import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../services/auth_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/onboarding_router.dart';
import 'welcome_onboarding_screen.dart';

/// 3D Candy-Violet layered launch splash screen matching Bunkkerrs' visual identity.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _navigationTimer = Timer(const Duration(milliseconds: 2100), () async {
      final restoredUser = await AuthService.restoreCurrentUser();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 420),
          pageBuilder: (_, _, _) => restoredUser != null
              ? resolvePostAuthScreen(restoredUser)
              : const WelcomeOnboardingScreen(),
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final totalH = constraints.maxHeight;
            final isCompact = totalH < 700;
            final archTop = isCompact
                ? (totalH * 0.48).clamp(245.0, 320.0)
                : (totalH * 0.54).clamp(320.0, 500.0);
            const badgeSize = 70.0;

            final heroArt = ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => const RadialGradient(
                center: Alignment.center,
                radius: 0.72,
                colors: [Colors.white, Colors.white, Colors.transparent],
                stops: [0.0, 0.76, 1.0],
              ).createShader(bounds),
              child: Image.asset(
                'assets/images/splash_slide_1.png',
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            );

            final lowerCopy = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.candyLavender,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: AppColors.accentPurple.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Text(
                    'CAMPUS LIVE',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.accentPurple,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  AppStrings.appName,
                  style: textTheme.displayLarge?.copyWith(
                    color: AppColors.ink,
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.9,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  AppStrings.tagline,
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            );

            return Stack(
              fit: StackFit.expand,
              children: [
                // Saturated Electric-Violet + Candy Pink 3D Header
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: archTop + 76,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFF4528A8),
                          Color(0xFF5A3DF8),
                          Color(0xFF7C3AED),
                          Color(0xFFEC4899),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Positioned(
                          top: -40,
                          right: -30,
                          child: Container(
                            width: 220,
                            height: 220,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  AppColors.accentPink.withValues(alpha: 0.38),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 30,
                          left: -50,
                          child: Container(
                            width: 220,
                            height: 220,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  AppColors.accentSky.withValues(alpha: 0.28),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                        SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(28, 28, 28, 58),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 320),
                                child: disableAnimations
                                    ? heroArt
                                    : heroArt
                                          .animate()
                                          .fadeIn(
                                            duration: 650.ms,
                                            curve: Curves.easeOut,
                                          )
                                          .scale(
                                            begin: const Offset(0.92, 0.92),
                                            end: const Offset(1.0, 1.0),
                                            duration: 700.ms,
                                            curve: Curves.easeOutBack,
                                          ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Sweeping convex 3D white horizon arch
                Positioned(
                  top: archTop,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: CustomPaint(
                    painter: const ConvexArchShadowPainter(),
                    child: ClipPath(
                      clipper: const ConvexArchClipper(),
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFFFFFFFF), Color(0xFFF5F1FF)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                        child: SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              24,
                              badgeSize * 0.68 + 26,
                              24,
                              20,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                disableAnimations
                                    ? lowerCopy
                                    : lowerCopy
                                          .animate()
                                          .fadeIn(
                                            delay: 140.ms,
                                            duration: 550.ms,
                                          )
                                          .slideY(
                                            begin: 0.12,
                                            end: 0,
                                            duration: 550.ms,
                                            curve: Curves.easeOutCubic,
                                          ),
                                Text(
                                  AppStrings.madeForCampus,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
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

                // Centered 3D floating Bunkkerrs badge sitting on the arch seam
                Positioned(
                  top: archTop - (badgeSize * 0.44),
                  left: 0,
                  right: 0,
                  child: Center(
                    child: disableAnimations
                        ? const Splash3DBrandBadge(size: badgeSize)
                        : const Splash3DBrandBadge(size: badgeSize)
                              .animate()
                              .scale(
                                begin: const Offset(0.82, 0.82),
                                end: const Offset(1.0, 1.0),
                                duration: 600.ms,
                                curve: Curves.easeOutBack,
                              ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
