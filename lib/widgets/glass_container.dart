import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'design/aurora_background.dart';
import 'design/blob_3d.dart';
import 'design/glass_card.dart';

/// Backward-compatible wrapper over [GlassCard] (blur is opt-in via [enableBlur] for smooth scrolling).
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.enableBlur = false,
    this.blurSigma = 18,
    this.tintColor,
    this.tintOpacity = 0.84,
    this.gradient,
    this.borderColor,
    this.borderWidth = 1.0,
    this.boxShadow,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadiusGeometry? borderRadius;
  final bool enableBlur;
  final double blurSigma;
  final Color? tintColor;
  final double tintOpacity;
  final Gradient? gradient;
  final Color? borderColor;
  final double borderWidth;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: padding,
      borderRadius: borderRadius ?? BorderRadius.circular(AppTheme.radiusBento),
      enableBlur: enableBlur,
      blurSigma: blurSigma,
      tintColor: tintColor,
      tintOpacity: tintOpacity,
      gradient: gradient,
      borderColor: borderColor,
      borderWidth: borderWidth,
      boxShadow: boxShadow,
      child: child,
    );
  }
}

/// 3D glossy squircle pedestal delegating to Candy Bento's [Blob3D].
class ThreeDEmojiBadge extends StatelessWidget {
  const ThreeDEmojiBadge({
    super.key,
    required this.emoji,
    this.size = 44,
    this.emojiSize,
    this.colors = const [Color(0xFF6842F5), Color(0xFF8463FF)],
    this.borderRadius = 15,
  });

  final String emoji;
  final double size;
  final double? emojiSize;
  final List<Color> colors;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Blob3D(
      emoji: emoji,
      size: size,
      emojiSize: emojiSize,
      colors: colors,
      borderRadius: borderRadius,
    );
  }
}

/// Ambient Candy Bento / Obsidian Aurora gradient backdrop.
class ThreeDAmbientBackdrop extends StatelessWidget {
  const ThreeDAmbientBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AuroraBackground(child: child);
  }
}

/// Branded rounded square icon badge displaying the upgraded glassmorphic Bunkkerrs logo.
class BrandLogoBadge extends StatelessWidget {
  const BrandLogoBadge({
    super.key,
    this.size = 52,
    this.borderRadius,
    this.glowOpacity = 0.28,
  });

  final double size;
  final double? borderRadius;
  final double glowOpacity;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius ?? size * 0.28);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppColors.accentPurple.withValues(alpha: glowOpacity),
            blurRadius: size * 0.42,
            offset: Offset(0, size * 0.14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          'assets/images/app_logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            decoration: BoxDecoration(
              gradient: AppColors.accentGradient,
              borderRadius: radius,
            ),
            alignment: Alignment.center,
            child: Text(
              'B',
              style: TextStyle(
                color: AppColors.onAccent,
                fontSize: size * 0.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
