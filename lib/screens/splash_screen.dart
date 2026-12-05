import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../services/auth_service.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/onboarding_router.dart';
import 'welcome_onboarding_screen.dart';

/// Flagship Gen-Z Liquid Glass launch splash built around the Bunkkerrs prism logo.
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
        backgroundColor: const Color(0xFF070412),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final totalH = constraints.maxHeight;
            final totalW = constraints.maxWidth;
            final isCompact = totalH < 700 || totalW < 365;
            final logoSize = isCompact ? 114.0 : 138.0;

            final brandBadgePill = _FrostPill(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.accentLime,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accentLime.withValues(alpha: 0.72),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'CAMPUS SOCIAL OS',
                    style: textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            );

            final logoHero = _GenZLogoStage(
              logoSize: logoSize,
              isCompact: isCompact,
              disableAnimations: disableAnimations,
            );

            final wordmarkBlock = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [
                      Colors.white,
                      Color(0xFFF3EEFF),
                      Color(0xFFCBB6FF),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ).createShader(bounds),
                  child: Text(
                    AppStrings.brandHandle,
                    style: textTheme.displayLarge?.copyWith(
                      color: Colors.white,
                      fontSize: isCompact ? 34 : 42,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.4,
                      height: 1.0,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.tagline,
                  style: textTheme.bodyLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: isCompact ? 14 : 15.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (!isCompact) ...[
                  const SizedBox(height: 18),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: const [
                      _MicroGlassTag(label: 'Daily Drops'),
                      _MicroGlassTag(label: 'ID Verified'),
                      _MicroGlassTag(label: 'Safe Walk'),
                    ],
                  ),
                ],
              ],
            );

            return Stack(
              fit: StackFit.expand,
              children: [
                // Deep obsidian-violet backdrop canvas
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF070412),
                        Color(0xFF130B2C),
                        Color(0xFF0A0619),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),

                // Ambient chromatic aura washes
                Positioned(
                  top: -90,
                  left: -70,
                  child: _AuraWash(
                    size: isCompact ? 260 : 340,
                    color: AppColors.accentPurple.withValues(alpha: 0.42),
                  ),
                ),
                Positioned(
                  top: totalH * 0.22,
                  right: -95,
                  child: _AuraWash(
                    size: isCompact ? 240 : 320,
                    color: AppColors.accentPink.withValues(alpha: 0.28),
                  ),
                ),
                Positioned(
                  bottom: -100,
                  left: totalW * 0.14,
                  child: _AuraWash(
                    size: isCompact ? 250 : 330,
                    color: AppColors.accentSky.withValues(alpha: 0.22),
                  ),
                ),

                // Geometric orbital wireframes framing the brand mark
                IgnorePointer(
                  child: CustomPaint(
                    painter: _OrbitRingsPainter(
                      centerYFraction: isCompact ? 0.41 : 0.43,
                    ),
                  ),
                ),

                // Foreground layout
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: isCompact ? 14 : 22,
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 6),
                        disableAnimations
                            ? brandBadgePill
                            : brandBadgePill
                                  .animate()
                                  .fadeIn(duration: 420.ms)
                                  .slideY(begin: -0.14, end: 0),
                        const Spacer(flex: 2),
                        disableAnimations
                            ? logoHero
                            : logoHero
                                  .animate()
                                  .fadeIn(duration: 540.ms)
                                  .scale(
                                    begin: const Offset(0.86, 0.86),
                                    end: const Offset(1.0, 1.0),
                                    duration: 620.ms,
                                    curve: Curves.easeOutBack,
                                  ),
                        SizedBox(height: isCompact ? 20 : 28),
                        disableAnimations
                            ? wordmarkBlock
                            : wordmarkBlock
                                  .animate()
                                  .fadeIn(delay: 140.ms, duration: 500.ms)
                                  .slideY(
                                    begin: 0.12,
                                    end: 0,
                                    duration: 500.ms,
                                    curve: Curves.easeOutCubic,
                                  ),
                        const Spacer(flex: 3),
                        _SplashProgressFooter(
                          disableAnimations: disableAnimations,
                          textTheme: textTheme,
                        ),
                      ],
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

class _GenZLogoStage extends StatelessWidget {
  const _GenZLogoStage({
    required this.logoSize,
    required this.isCompact,
    required this.disableAnimations,
  });

  final double logoSize;
  final bool isCompact;
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    final stageW = isCompact ? 250.0 : 284.0;
    final stageH = logoSize + (isCompact ? 48.0 : 62.0);
    final frameSize = logoSize + 24;
    final outerRadius = BorderRadius.circular(frameSize * 0.28);
    final logoRadius = BorderRadius.circular(logoSize * 0.25);

    final topSticker = const _FloatingMoodSticker(
      emoji: '🪩',
      label: 'free hour',
      tilt: -0.09,
      accent: Color(0xFFA88BFF),
    );
    final bottomSticker = const _FloatingMoodSticker(
      emoji: '⚡',
      label: 'crews 3–6',
      tilt: 0.08,
      accent: AppColors.accentLime,
    );

    return SizedBox(
      width: stageW,
      height: stageH,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Soft ambient backlight behind logo frame
          Container(
            width: frameSize + 44,
            height: frameSize + 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.accentPurple.withValues(alpha: 0.52),
                  AppColors.accentPink.withValues(alpha: 0.22),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
          ),

          // Smoked Liquid Glass pedestal holding the frosted 'b✦' emblem
          Transform.rotate(
            angle: -0.025,
            child: ClipRRect(
              borderRadius: outerRadius,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: Container(
                  width: frameSize,
                  height: frameSize,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    borderRadius: outerRadius,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.20),
                        Colors.white.withValues(alpha: 0.05),
                        AppColors.accentPurple.withValues(alpha: 0.16),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.44),
                      width: 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accentPurple.withValues(alpha: 0.45),
                        blurRadius: 34,
                        offset: const Offset(0, 14),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.45),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: logoRadius,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/images/app_logo.png',
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            decoration: const BoxDecoration(
                              gradient: AppColors.accentGradient,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'b',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: logoSize * 0.54,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                        // Top specular glass catchlight sheen
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: logoSize * 0.36,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.white.withValues(alpha: 0.24),
                                    Colors.white.withValues(alpha: 0.0),
                                  ],
                                ),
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

          // Orbiting Liquid Glass vibe chips
          Positioned(
            top: isCompact ? 0 : 4,
            left: isCompact ? 4 : 0,
            child: disableAnimations
                ? topSticker
                : topSticker
                      .animate()
                      .fadeIn(delay: 240.ms, duration: 420.ms)
                      .slideX(begin: -0.18, end: 0),
          ),
          Positioned(
            bottom: isCompact ? 0 : 4,
            right: isCompact ? 4 : 0,
            child: disableAnimations
                ? bottomSticker
                : bottomSticker
                      .animate()
                      .fadeIn(delay: 320.ms, duration: 420.ms)
                      .slideX(begin: 0.18, end: 0),
          ),
        ],
      ),
    );
  }
}

class _FloatingMoodSticker extends StatelessWidget {
  const _FloatingMoodSticker({
    required this.emoji,
    required this.label,
    required this.tilt,
    required this.accent,
  });

  final String emoji;
  final String label;
  final double tilt;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: tilt,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: const Color(0xFF1A1335).withValues(alpha: 0.72),
              border: Border.all(
                color: accent.withValues(alpha: 0.55),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.28),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(emoji, style: const TextStyle(fontSize: 12)),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FrostPill extends StatelessWidget {
  const _FrostPill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0.16),
                Colors.white.withValues(alpha: 0.06),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.26),
              width: 1.0,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _MicroGlassTag extends StatelessWidget {
  const _MicroGlassTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Colors.white.withValues(alpha: 0.08),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.18),
        ),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: Colors.white.withValues(alpha: 0.86),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SplashProgressFooter extends StatelessWidget {
  const _SplashProgressFooter({
    required this.disableAnimations,
    required this.textTheme,
  });

  final bool disableAnimations;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 132,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(999),
          ),
          clipBehavior: Clip.antiAlias,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.18, end: 1.0),
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 1850),
            curve: Curves.easeOutCubic,
            builder: (context, progress, _) => FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      AppColors.accentPurple,
                      Color(0xFFA88BFF),
                      AppColors.accentLime,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          AppStrings.madeForCampus,
          style: textTheme.bodySmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.62),
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}

class _AuraWash extends StatelessWidget {
  const _AuraWash({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0.0)],
          ),
        ),
      ),
    );
  }
}

class _OrbitRingsPainter extends CustomPainter {
  const _OrbitRingsPainter({required this.centerYFraction});

  final double centerYFraction;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * centerYFraction);
    final baseR = math.min(size.width, size.height) * 0.34;

    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = Colors.white.withValues(alpha: 0.08);
    canvas.drawCircle(center, baseR, innerPaint);

    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..shader = LinearGradient(
        colors: [
          Colors.white.withValues(alpha: 0.16),
          AppColors.accentPink.withValues(alpha: 0.12),
          Colors.white.withValues(alpha: 0.03),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: center, radius: baseR * 1.48));
    canvas.drawCircle(center, baseR * 1.48, outerPaint);

    // Subtle 4-point star flecks in orbit
    final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.28);
    canvas.drawCircle(
      center + Offset(baseR * 1.18, -baseR * 0.88),
      2.0,
      starPaint,
    );
    canvas.drawCircle(
      center + Offset(-baseR * 1.24, baseR * 0.82),
      1.6,
      starPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitRingsPainter oldDelegate) =>
      oldDelegate.centerYFraction != centerYFraction;
}
