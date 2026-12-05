import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Shared Liquid Glass screen wrapper placing a translucent [Scaffold] over [AuroraBackground].
class LiquidScaffold extends StatelessWidget {
  const LiquidScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.resizeToAvoidBottomInset,
    this.extendBodyBehindAppBar = false,
  });

  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final bool? resizeToAvoidBottomInset;
  final bool extendBodyBehindAppBar;

  @override
  Widget build(BuildContext context) {
    return AuroraBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: extendBodyBehindAppBar,
        appBar: appBar,
        body: body,
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: bottomNavigationBar,
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      ),
    );
  }
}

/// Builds a frosted Liquid Glass [AppBar] with subtle blur and hairline rim suited for [LiquidScaffold].
PreferredSizeWidget liquidAppBar(
  BuildContext context, {
  required Widget title,
  List<Widget>? actions,
  Widget? leading,
  PreferredSizeWidget? bottom,
  double? titleSpacing,
}) {
  final dark = context.isDark;
  final tint = dark ? AppColors.darkSurface : AppColors.surface;

  return AppBar(
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    foregroundColor: context.primaryText,
    titleSpacing: titleSpacing,
    leading: leading,
    title: title,
    actions: actions,
    bottom: bottom,
    flexibleSpace: ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                tint.withValues(alpha: dark ? 0.68 : 0.78),
                tint.withValues(alpha: dark ? 0.44 : 0.56),
              ],
            ),
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withValues(alpha: dark ? 0.10 : 0.58),
                width: 0.9,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Cheap static ambient aurora gradient canvas (Light: pastel peach/lavender/sky; Dark: obsidian violet/lime glow).
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;

    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(color: context.bgColor),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: -110,
                    left: -80,
                    child: _AuroraBlob(
                      size: 320,
                      color: dark
                          ? AppColors.accentPurple.withValues(alpha: 0.36)
                          : AppColors.auroraLavender.withValues(alpha: 0.78),
                    ),
                  ),
                  Positioned(
                    top: 60,
                    right: -95,
                    child: _AuroraBlob(
                      size: 310,
                      color: dark
                          ? AppColors.accentLime.withValues(alpha: 0.13)
                          : AppColors.auroraPeach.withValues(alpha: 0.70),
                    ),
                  ),
                  Positioned(
                    bottom: -100,
                    left: -55,
                    child: _AuroraBlob(
                      size: 320,
                      color: dark
                          ? AppColors.accentIndigo.withValues(alpha: 0.28)
                          : AppColors.auroraSky.withValues(alpha: 0.68),
                    ),
                  ),
                  Positioned(
                    bottom: -90,
                    right: -65,
                    child: _AuroraBlob(
                      size: 280,
                      color: dark
                          ? AppColors.accentPink.withValues(alpha: 0.18)
                          : AppColors.auroraLavender.withValues(alpha: 0.56),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _AuroraBlob extends StatelessWidget {
  const _AuroraBlob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color,
              color.withValues(alpha: color.a * 0.45),
              color.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.52, 1.0],
          ),
        ),
      ),
    );
  }
}
