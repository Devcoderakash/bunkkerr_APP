import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Translucent glass surface with opt-in [BackdropFilter] blur ([enableBlur] defaults false for list smoothness).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.enableBlur = false,
    this.blurSigma = 18.0,
    this.tintColor,
    this.tintOpacity,
    this.gradient,
    this.borderColor,
    this.borderWidth = 1.0,
    this.boxShadow,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadiusGeometry? borderRadius;
  final bool enableBlur;
  final double blurSigma;
  final Color? tintColor;
  final double? tintOpacity;
  final Gradient? gradient;
  final Color? borderColor;
  final double borderWidth;
  final List<BoxShadow>? boxShadow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final radius = borderRadius ?? BorderRadius.circular(AppTheme.radiusBento);
    final baseTint =
        tintColor ?? (dark ? AppColors.darkSurface : AppColors.surface);
    final opacity = tintOpacity ?? (dark ? 0.78 : 0.86);

    final resolvedGradient =
        gradient ??
        LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            baseTint.withValues(alpha: opacity),
            baseTint.withValues(alpha: (opacity - 0.16).clamp(0.46, 0.94)),
          ],
        );

    final resolvedBorder =
        borderColor ??
        (dark
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.82));
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: resolvedGradient,
        borderRadius: radius,
        border: Border.all(
          color: resolvedBorder,
          width: borderWidth == 1.0 ? 1.25 : borderWidth,
        ),
      ),
      child: child,
    );

    final interactiveContent = onTap == null
        ? content
        : Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: radius as BorderRadius?,
              onTap: onTap,
              child: content,
            ),
          );

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: boxShadow ?? context.adaptiveShadow,
        ),
        child: enableBlur
            ? ClipRRect(
                borderRadius: radius,
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: blurSigma,
                    sigmaY: blurSigma,
                  ),
                  child: interactiveContent,
                ),
              )
            : ClipRRect(borderRadius: radius, child: interactiveContent),
      ),
    );
  }
}
