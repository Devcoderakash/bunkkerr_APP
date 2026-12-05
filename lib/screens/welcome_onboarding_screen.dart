import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';
import 'login_screen.dart';

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.stepLabel,
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.topGradient,
    required this.accentColor,
    required this.badgeTint,
    required this.fallbackEmoji,
    required this.isFinal,
  });

  final String stepLabel;
  final String title;
  final String subtitle;
  final String assetPath;
  final List<Color> topGradient;
  final Color accentColor;
  final Color badgeTint;
  final String fallbackEmoji;
  final bool isFinal;
}

const List<_OnboardingSlideData> _slides = [
  _OnboardingSlideData(
    stepLabel: 'Step 01',
    title: 'Meet Your Real\nCampus Crew',
    subtitle: 'Verified college profiles, real vibes & instant buddy matches.',
    assetPath: 'assets/images/splash_slide_1.png',
    topGradient: [
      Color(0xFF5A3DF8),
      Color(0xFF5238FA),
      Color(0xFF4528A8),
    ],
    accentColor: AppColors.accentPurple,
    badgeTint: AppColors.candyLavender,
    fallbackEmoji: '🪩',
    isFinal: false,
  ),
  _OnboardingSlideData(
    stepLabel: 'Step 02',
    title: 'Open Jams, Events\n& Ask a Senior',
    subtitle: 'Jump into spontaneous hangouts, college fests & senior Q&A.',
    assetPath: 'assets/images/splash_slide_2.png',
    topGradient: [
      Color(0xFF0AA1A7),
      Color(0xFF059AA2),
      Color(0xFF0284C7),
    ],
    accentColor: Color(0xFF0EA5A4),
    badgeTint: AppColors.candyMint,
    fallbackEmoji: '⚡',
    isFinal: false,
  ),
  _OnboardingSlideData(
    stepLabel: 'Step 03',
    title: 'Your Social Adventure\nBegins Here',
    subtitle: 'Skip class, not the people. Your campus universe awaits.',
    assetPath: 'assets/images/splash_slide_3.png',
    topGradient: [
      Color(0xFFF5429D),
      Color(0xFFF23794),
      Color(0xFFC026D3),
    ],
    accentColor: Color(0xFFEC4899),
    badgeTint: AppColors.candyPink,
    fallbackEmoji: '✨',
    isFinal: true,
  ),
];

/// Interactive 3-step 3D-layered Bunkkerrs visual splash / onboarding experience
/// featuring saturated Candy Bento headers, sweeping curved white arch, and
/// floating 3D brand badge.
class WelcomeOnboardingScreen extends StatefulWidget {
  const WelcomeOnboardingScreen({super.key, this.onFinished});

  final VoidCallback? onFinished;

  @override
  State<WelcomeOnboardingScreen> createState() =>
      _WelcomeOnboardingScreenState();
}

class _WelcomeOnboardingScreenState extends State<WelcomeOnboardingScreen> {
  final PageController _pageController = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goNext() {
    HapticFeedback.lightImpact();
    if (_index < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    _finish();
  }

  void _finish() {
    if (widget.onFinished != null) {
      widget.onFinished!();
      return;
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, _, _) => const LoginScreen(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = _slides[_index];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: _slides.length,
              onPageChanged: (next) => setState(() => _index = next),
              itemBuilder: (context, i) {
                return _OnboardingSlideView(
                  slide: _slides[i],
                  currentIndex: _index,
                  totalSlides: _slides.length,
                  onNext: _goNext,
                );
              },
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.34),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const BrandLogoBadge(
                                size: 22,
                                borderRadius: 7,
                                glowOpacity: 0.18,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                'bunkkerrs',
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.3,
                                    ),
                              ),
                              if (active.isFinal) ...[
                                const SizedBox(width: 6),
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: AppColors.accentLime,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _finish,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.black.withValues(alpha: 0.20),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.26),
                          ),
                        ),
                      ),
                      child: const Text(
                        'Skip',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingSlideView extends StatelessWidget {
  const _OnboardingSlideView({
    required this.slide,
    required this.currentIndex,
    required this.totalSlides,
    required this.onNext,
  });

  final _OnboardingSlideData slide;
  final int currentIndex;
  final int totalSlides;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalH = constraints.maxHeight;
        final isCompact = totalH < 700;
        final archTop = isCompact
            ? (totalH * 0.43).clamp(235.0, 310.0)
            : (totalH * 0.50).clamp(320.0, 470.0);
        final badgeSize = isCompact ? 56.0 : 68.0;

        return Stack(
          fit: StackFit.expand,
          children: [
            // Saturated 3D top gradient canvas
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: archTop + 78,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: slide.topGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Ambient 3D highlight orbs
                    Positioned(
                      top: -50,
                      left: -35,
                      child: _GlowOrb(
                        size: 210,
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    Positioned(
                      bottom: 40,
                      right: -45,
                      child: _GlowOrb(
                        size: 190,
                        color: AppColors.accentVioletLight.withValues(
                          alpha: 0.28,
                        ),
                      ),
                    ),
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          20,
                          isCompact ? 42 : 48,
                          20,
                          isCompact ? 44 : 56,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: isCompact ? 260 : 340,
                            ),
                            child: ShaderMask(
                              blendMode: BlendMode.dstIn,
                              shaderCallback: (bounds) => const RadialGradient(
                                center: Alignment.center,
                                radius: 0.72,
                                colors: [
                                  Colors.white,
                                  Colors.white,
                                  Colors.transparent,
                                ],
                                stops: [0.0, 0.78, 1.0],
                              ).createShader(bounds),
                              child: Image.asset(
                                slide.assetPath,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => Container(
                                  width: isCompact ? 160 : 220,
                                  height: isCompact ? 160 : 220,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(32),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.35,
                                      ),
                                      width: 2,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    slide.fallbackEmoji,
                                    style: TextStyle(
                                      fontSize: isCompact ? 56 : 72,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Sweeping convex Liquid Glass arch rising from below
            Positioned(
              top: archTop,
              left: 0,
              right: 0,
              bottom: 0,
              child: CustomPaint(
                painter: const ConvexArchShadowPainter(),
                child: ClipPath(
                  clipper: const ConvexArchClipper(),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.90),
                            const Color(0xFFF6F2FF).withValues(alpha: 0.94),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          badgeSize * 0.62 + (isCompact ? 14 : 24),
                          24,
                          isCompact ? 12 : math.max(18, totalH * 0.03),
                        ),
                        child: LayoutBuilder(
                          builder: (context, archConstraints) =>
                              SingleChildScrollView(
                                physics: const ClampingScrollPhysics(),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: archConstraints.maxHeight,
                                  ),
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: slide.badgeTint,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: slide.accentColor
                                                    .withValues(alpha: 0.20),
                                              ),
                                            ),
                                            child: Text(
                                              slide.stepLabel,
                                              style: textTheme.labelMedium
                                                  ?.copyWith(
                                                    color: slide.accentColor,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: 0.4,
                                                  ),
                                            ),
                                          ),
                                          SizedBox(height: isCompact ? 10 : 14),
                                          Text(
                                            slide.title,
                                            textAlign: TextAlign.center,
                                            style: textTheme.headlineMedium
                                                ?.copyWith(
                                                  fontSize: isCompact ? 22 : 27,
                                                  height: 1.14,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: -0.6,
                                                  color: AppColors.ink,
                                                ),
                                          ),
                                          SizedBox(height: isCompact ? 8 : 10),
                                          ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              maxWidth: 300,
                                            ),
                                            child: Text(
                                              slide.subtitle,
                                              textAlign: TextAlign.center,
                                              style: textTheme.bodyMedium
                                                  ?.copyWith(
                                                    color:
                                                        AppColors.textSecondary,
                                                    height: 1.35,
                                                    fontSize: isCompact
                                                        ? 13
                                                        : 13.5,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SizedBox(height: isCompact ? 12 : 16),
                                          _Tactile3DNextButton(
                                            accentColor: slide.accentColor,
                                            isFinal: slide.isFinal,
                                            onTap: onNext,
                                          ),
                                          SizedBox(height: isCompact ? 12 : 18),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: List.generate(
                                              totalSlides,
                                              (idx) {
                                                final isActive =
                                                    idx == currentIndex;
                                                return AnimatedContainer(
                                                  duration: const Duration(
                                                    milliseconds: 260,
                                                  ),
                                                  curve: Curves.easeOutCubic,
                                                  margin:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 3.5,
                                                      ),
                                                  height: 6,
                                                  width: isActive ? 22 : 6,
                                                  decoration: BoxDecoration(
                                                    color: isActive
                                                        ? AppColors.ink
                                                        : AppColors.ink
                                                              .withValues(
                                                                alpha: 0.22,
                                                              ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          999,
                                                        ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
                ),
              ),
            ),

            // Floating 3D App Emblem sitting centered on the curved arch horizon
            Positioned(
              top: archTop - (badgeSize * 0.44),
              left: 0,
              right: 0,
              child: Center(
                child: Splash3DBrandBadge(
                  size: badgeSize,
                  glowColor: slide.accentColor,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Tactile Liquid Glass squircle badge showcasing the Bunkkerrs prism emblem.
class Splash3DBrandBadge extends StatelessWidget {
  const Splash3DBrandBadge({
    super.key,
    this.size = 66,
    this.glowColor = AppColors.accentPurple,
  });

  final double size;
  final Color glowColor;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.30);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          colors: [
            const Color(0xFF28204B).withValues(alpha: 0.90),
            const Color(0xFF14112B).withValues(alpha: 0.96),
            const Color(0xFF0A0817),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.65),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: glowColor.withValues(alpha: 0.44),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/app_logo.png',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(
                  child: CustomPaint(
                    size: Size.square(size * 0.48),
                    painter: const FourPointStarPainter(),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 6,
                right: 6,
                child: IgnorePointer(
                  child: Container(
                    height: size * 0.22,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(size * 0.2),
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.30),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tactile3DNextButton extends StatelessWidget {
  const _Tactile3DNextButton({
    required this.accentColor,
    required this.isFinal,
    required this.onTap,
  });

  final Color accentColor;
  final bool isFinal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(isFinal ? 18 : 16),
        child: Ink(
          height: 52,
          padding: EdgeInsets.symmetric(horizontal: isFinal ? 26 : 0),
          width: isFinal ? null : 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(isFinal ? 18 : 16),
            gradient: LinearGradient(
              colors: [
                Color.lerp(accentColor, Colors.white, 0.16) ?? accentColor,
                accentColor,
                Color.lerp(accentColor, Colors.black, 0.16) ?? accentColor,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.38),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.36),
                blurRadius: 18,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isFinal) ...[
                const Text(
                  'Get Started',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0.0)]),
      ),
    );
  }
}

/// Curved horizon arch clipper used by the 3D Bunkkerrs splash and welcome screens.
class ConvexArchClipper extends CustomClipper<Path> {
  const ConvexArchClipper();

  @override
  Path getClip(Size size) {
    const dip = 44.0;
    return Path()
      ..moveTo(0, dip)
      ..quadraticBezierTo(size.width / 2, -dip * 0.45, size.width, dip)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Soft elevation shadow matching [ConvexArchClipper] along the arch horizon.
class ConvexArchShadowPainter extends CustomPainter {
  const ConvexArchShadowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const dip = 44.0;
    final path = Path()
      ..moveTo(0, dip)
      ..quadraticBezierTo(size.width / 2, -dip * 0.45, size.width, dip)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawShadow(path, const Color(0xFF14112B), 20, false);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Luminous 4-point violet-white Liquid Glass spark emblem.
class FourPointStarPainter extends CustomPainter {
  const FourPointStarPainter({
    this.colors = const [Color(0xFFFFFFFF), Color(0xFFE9E2FF)],
  });

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final outer = size.width * 0.48;
    final inner = size.width * 0.14;

    final path = Path()
      ..moveTo(cx, cy - outer)
      ..quadraticBezierTo(cx + inner, cy - inner, cx + outer, cy)
      ..quadraticBezierTo(cx + inner, cy + inner, cx, cy + outer)
      ..quadraticBezierTo(cx - inner, cy + inner, cx - outer, cy)
      ..quadraticBezierTo(cx - inner, cy - inner, cx, cy - outer)
      ..close();

    final paint = Paint()
      ..shader = LinearGradient(
        colors: colors,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
