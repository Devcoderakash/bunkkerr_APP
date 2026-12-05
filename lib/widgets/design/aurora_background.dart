import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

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
                          ? AppColors.accentPurple.withValues(alpha: 0.30)
                          : AppColors.auroraLavender.withValues(alpha: 0.65),
                    ),
                  ),
                  Positioned(
                    top: 60,
                    right: -95,
                    child: _AuroraBlob(
                      size: 290,
                      color: dark
                          ? AppColors.accentLime.withValues(alpha: 0.11)
                          : AppColors.auroraPeach.withValues(alpha: 0.58),
                    ),
                  ),
                  Positioned(
                    bottom: -100,
                    left: -55,
                    child: _AuroraBlob(
                      size: 300,
                      color: dark
                          ? AppColors.accentIndigo.withValues(alpha: 0.22)
                          : AppColors.auroraSky.withValues(alpha: 0.56),
                    ),
                  ),
                  Positioned(
                    bottom: -90,
                    right: -65,
                    child: _AuroraBlob(
                      size: 260,
                      color: dark
                          ? AppColors.accentPink.withValues(alpha: 0.14)
                          : AppColors.auroraLavender.withValues(alpha: 0.45),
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
