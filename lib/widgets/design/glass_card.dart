import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Translucent Liquid Glass surface with multi-stop specular highlight rim, top catchlight sheen,
/// and opt-in [BackdropFilter] blur ([enableBlur] defaults false for smooth scrolling lists).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.enableBlur = false,
    this.blurSigma = 22.0,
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
    final opacity = tintOpacity ?? (dark ? 0.68 : 0.76);

    final resolvedGradient =
        gradient ??
        LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            baseTint.withValues(alpha: (opacity + 0.08).clamp(0.42, 0.94)),
            baseTint.withValues(alpha: (opacity - 0.14).clamp(0.36, 0.88)),
          ],
        );

    final resolvedBorder =
        borderColor ??
        (dark
            ? Colors.white.withValues(alpha: 0.20)
            : Colors.white.withValues(alpha: 0.92));

    final specularHeader = Container(
      height: 1.5,
      margin: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: dark ? 0.34 : 0.95),
            Colors.white.withValues(alpha: 0.0),
          ],
        ),
      ),
    );

    final content = Stack(
      children: [
        Padding(
          padding: padding ?? EdgeInsets.zero,
          child: child,
        ),
        Positioned(top: 0, left: 0, right: 0, child: IgnorePointer(child: specularHeader)),
      ],
    );

    final decoratedContent = DecoratedBox(
      decoration: BoxDecoration(
        gradient: resolvedGradient,
        borderRadius: radius,
        border: Border.all(
          color: resolvedBorder,
          width: borderWidth == 1.0 ? 1.3 : borderWidth,
        ),
      ),
      child: content,
    );

    final interactiveContent = onTap == null
        ? decoratedContent
        : Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: radius as BorderRadius?,
              onTap: onTap,
              child: decoratedContent,
            ),
          );

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: boxShadow ??
              [
                ...context.adaptiveShadow,
                BoxShadow(
                  color: (dark ? AppColors.accentPurple : Colors.white)
                      .withValues(alpha: dark ? 0.12 : 0.55),
                  blurRadius: 1,
                  spreadRadius: 0.5,
                  offset: const Offset(0, -0.5),
                ),
              ],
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
