import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Mood states for the original Bunkkerrs sticker mascot.
enum MascotMood { happy, fire, sleepy, cheer }

/// Original vector sticker-style Bunkkerrs campus mascot built with CustomPaint.
class Mascot extends StatelessWidget {
  const Mascot({
    super.key,
    this.mood = MascotMood.happy,
    this.size = 64,
    this.semanticLabel,
  });

  final MascotMood mood;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final defaultLabel = switch (mood) {
      MascotMood.happy => 'Friendly Bunkkerrs mascot smiling',
      MascotMood.fire => 'Bunkkerrs streak flame mascot',
      MascotMood.sleepy => 'Sleepy Bunkkerrs mascot resting',
      MascotMood.cheer => 'Celebrating Bunkkerrs mascot cheering',
    };

    return Semantics(
      label: semanticLabel ?? defaultLabel,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _MascotPainter(mood: mood, isDark: dark),
        ),
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  const _MascotPainter({required this.mood, required this.isDark});

  final MascotMood mood;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Soft ambient halo beneath sticker
    final haloColor = switch (mood) {
      MascotMood.fire => const Color(0xFFFF8A3D),
      MascotMood.cheer =>
        isDark ? AppColors.accentLime : AppColors.accentPurple,
      MascotMood.sleepy => const Color(0xFF7DD3FC),
      MascotMood.happy => AppColors.accentVioletLight,
    };
    canvas.drawCircle(
      Offset(cx, cy + s * 0.04),
      s * 0.42,
      Paint()
        ..color = haloColor.withValues(alpha: isDark ? 0.24 : 0.16)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.08),
    );

    // Body squircle / rounded pebble
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy + s * 0.06),
        width: s * 0.70,
        height: s * 0.68,
      ),
      Radius.circular(s * 0.28),
    );

    final bodyGradient = switch (mood) {
      MascotMood.fire => const [Color(0xFFFFB347), Color(0xFFFF6B35)],
      MascotMood.sleepy => const [Color(0xFF818CF8), Color(0xFF5B3CE8)],
      MascotMood.cheer => const [Color(0xFF7C5CFF), Color(0xFFEC4899)],
      MascotMood.happy => const [Color(0xFF7C5CFF), Color(0xFF5B3CE8)],
    };

    // White sticker outline for pop contrast in both modes
    canvas.drawRRect(
      bodyRect.inflate(s * 0.035),
      Paint()
        ..color = isDark ? Colors.white.withValues(alpha: 0.90) : Colors.white,
    );

    canvas.drawRRect(
      bodyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: bodyGradient,
        ).createShader(bodyRect.outerRect),
    );

    // Subtle specular gloss highlight on forehead
    final glossRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx - s * 0.06, cy - s * 0.14),
        width: s * 0.34,
        height: s * 0.11,
      ),
      Radius.circular(s * 0.06),
    );
    canvas.drawRRect(
      glossRect,
      Paint()..color = Colors.white.withValues(alpha: 0.32),
    );

    // Cute ear sprouts / flame tuft
    if (mood == MascotMood.fire) {
      final flamePath = Path()
        ..moveTo(cx, cy - s * 0.42)
        ..quadraticBezierTo(
          cx + s * 0.16,
          cy - s * 0.28,
          cx + s * 0.07,
          cy - s * 0.22,
        )
        ..lineTo(cx - s * 0.08, cy - s * 0.22)
        ..quadraticBezierTo(cx - s * 0.14, cy - s * 0.30, cx, cy - s * 0.42);
      canvas.drawPath(flamePath, Paint()..color = AppColors.accentLime);
    } else {
      final earPaint = Paint()..color = bodyGradient.first;
      canvas.drawCircle(
        Offset(cx - s * 0.18, cy - s * 0.27),
        s * 0.08,
        earPaint,
      );
      canvas.drawCircle(
        Offset(cx + s * 0.18, cy - s * 0.27),
        s * 0.08,
        earPaint,
      );
    }

    // Rosy cheeks
    final cheekPaint = Paint()
      ..color = const Color(0xFFFF9EC4).withValues(alpha: 0.72);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - s * 0.19, cy + s * 0.10),
        width: s * 0.11,
        height: s * 0.065,
      ),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + s * 0.19, cy + s * 0.10),
        width: s * 0.11,
        height: s * 0.065,
      ),
      cheekPaint,
    );

    // Eyes & Mouth per mood
    final strokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = (s * 0.042).clamp(1.6, 4.0)
      ..strokeCap = StrokeCap.round;

    final eyeFill = Paint()..color = Colors.white;
    final pupilFill = Paint()..color = AppColors.ink;

    if (mood == MascotMood.sleepy) {
      // Closed gentle U-arcs
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(cx - s * 0.12, cy + s * 0.02),
          width: s * 0.11,
          height: s * 0.08,
        ),
        0.15,
        math.pi - 0.3,
        false,
        strokePaint,
      );
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(cx + s * 0.12, cy + s * 0.02),
          width: s * 0.11,
          height: s * 0.08,
        ),
        0.15,
        math.pi - 0.3,
        false,
        strokePaint,
      );
      canvas.drawCircle(Offset(cx, cy + s * 0.15), s * 0.032, eyeFill);
      // Floating sleepy Z spark
      final zPaint = Paint()
        ..color = isDark ? AppColors.accentLime : AppColors.accentPurple
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.035).clamp(1.4, 3.0)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final zPath = Path()
        ..moveTo(cx + s * 0.24, cy - s * 0.34)
        ..lineTo(cx + s * 0.35, cy - s * 0.34)
        ..lineTo(cx + s * 0.24, cy - s * 0.23)
        ..lineTo(cx + s * 0.35, cy - s * 0.23);
      canvas.drawPath(zPath, zPaint);
    } else {
      // Glossy bright eyes
      canvas.drawCircle(
        Offset(cx - s * 0.12, cy + s * 0.01),
        s * 0.062,
        eyeFill,
      );
      canvas.drawCircle(
        Offset(cx + s * 0.12, cy + s * 0.01),
        s * 0.062,
        eyeFill,
      );
      canvas.drawCircle(
        Offset(cx - s * 0.11, cy + s * 0.015),
        s * 0.032,
        pupilFill,
      );
      canvas.drawCircle(
        Offset(cx + s * 0.13, cy + s * 0.015),
        s * 0.032,
        pupilFill,
      );

      // Smile
      final smileRect = Rect.fromCenter(
        center: Offset(cx, cy + s * 0.11),
        width: mood == MascotMood.cheer ? s * 0.18 : s * 0.14,
        height: mood == MascotMood.cheer ? s * 0.14 : s * 0.10,
      );
      canvas.drawArc(smileRect, 0.2, math.pi - 0.4, false, strokePaint);
    }

    // Cheer sparkles
    if (mood == MascotMood.cheer) {
      final sparkPaint = Paint()..color = AppColors.accentLime;
      canvas.drawCircle(
        Offset(cx - s * 0.37, cy - s * 0.22),
        s * 0.045,
        sparkPaint,
      );
      canvas.drawCircle(
        Offset(cx + s * 0.38, cy - s * 0.18),
        s * 0.038,
        sparkPaint,
      );
      canvas.drawCircle(
        Offset(cx - s * 0.33, cy + s * 0.24),
        s * 0.032,
        Paint()..color = const Color(0xFFFFB347),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MascotPainter oldDelegate) =>
      oldDelegate.mood != mood || oldDelegate.isDark != isDark;
}
