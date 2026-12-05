import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Animated rounded-cap circular progress ring for quests, streaks, and daily progress.
class StatRing extends StatelessWidget {
  const StatRing({
    super.key,
    required this.progress,
    this.size = 56,
    this.strokeWidth = 6,
    this.activeColor,
    this.trackColor,
    this.center,
    this.semanticLabel,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final Color? activeColor;
  final Color? trackColor;
  final Widget? center;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final clamped = progress.clamp(0.0, 1.0);
    final resolvedActive = activeColor ?? context.accentColor;
    final resolvedTrack =
        trackColor ?? context.borderColor.withValues(alpha: 0.75);

    final widgetTree = TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: clamped, end: clamped),
      duration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, child) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _StatRingPainter(
              progress: animatedValue,
              strokeWidth: strokeWidth,
              activeColor: resolvedActive,
              trackColor: resolvedTrack,
            ),
            child: child != null ? Center(child: child) : null,
          ),
        );
      },
      child: center,
    );

    if (semanticLabel != null) {
      return Semantics(label: semanticLabel, child: widgetTree);
    }
    return widgetTree;
  }
}

class _StatRingPainter extends CustomPainter {
  const _StatRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.activeColor,
    required this.trackColor,
  });

  final double progress;
  final double strokeWidth;
  final Color activeColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    if (radius <= 0) return;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final activePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StatRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.trackColor != trackColor;
}
