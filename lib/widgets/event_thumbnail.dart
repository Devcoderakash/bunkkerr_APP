import 'package:flutter/material.dart';

import '../models/event_category.dart';
import '../theme/app_theme.dart';

/// Atmospheric illustrated cover artwork tailored to each [EventCategory].
class EventThumbnail extends StatelessWidget {
  const EventThumbnail({
    super.key,
    required this.category,
    this.width,
    this.height,
    this.borderRadius = AppTheme.radiusLarge,
    this.iconSize = 28,
    this.showCategoryBadge = false,
  });

  final EventCategory category;
  final double? width;
  final double? height;
  final double borderRadius;
  final double iconSize;
  final bool showCategoryBadge;

  @override
  Widget build(BuildContext context) {
    final colors = category.gradientColors;

    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Subtle campus atmosphere photo blended underneath.
          Opacity(
            opacity: 0.20,
            child: Image.asset(
              'assets/images/splash_campus.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),

          // Vector bokeh circles and light beams.
          CustomPaint(
            painter: _ThumbnailBackdropPainter(accentColor: colors.last),
          ),

          // Center frosted icon emblem.
          Center(
            child: Container(
              width: iconSize * 1.75,
              height: iconSize * 1.75,
              decoration: BoxDecoration(
                color: AppColors.onAccent.withValues(alpha: 0.20),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.onAccent.withValues(alpha: 0.32),
                  width: 1,
                ),
              ),
              child: Icon(
                category.icon,
                color: AppColors.onAccent,
                size: iconSize,
              ),
            ),
          ),

          if (showCategoryBadge)
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.56),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  category.label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.onAccent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ThumbnailBackdropPainter extends CustomPainter {
  const _ThumbnailBackdropPainter({required this.accentColor});

  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final glowPaint = Paint()
      ..color = AppColors.onAccent.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.20),
      size.shortestSide * 0.38,
      glowPaint,
    );

    final ringPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawCircle(
      Offset(size.width * 0.15, size.height * 0.85),
      size.shortestSide * 0.44,
      ringPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ThumbnailBackdropPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}
