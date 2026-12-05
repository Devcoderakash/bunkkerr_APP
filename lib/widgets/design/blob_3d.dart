import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Layered 3D-style squircle/orb hero badge rendered with gradients, specular inner highlight, and emoji.
class Blob3D extends StatelessWidget {
  const Blob3D({
    super.key,
    required this.emoji,
    this.tone = CandyTone.lavender,
    this.size = 56,
    this.emojiSize,
    this.borderRadius,
    this.colors,
    this.semanticLabel,
  });

  final String emoji;
  final CandyTone tone;
  final double size;
  final double? emojiSize;
  final double? borderRadius;
  final List<Color>? colors;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final accent = context.candyAccent(tone);
    final pair =
        colors ??
        [
          accent.withValues(alpha: dark ? 0.42 : 0.24),
          accent.withValues(alpha: dark ? 0.18 : 0.08),
        ];
    final radius = borderRadius ?? (size * 0.34);

    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: pair,
        ),
        border: Border.all(
          color: dark
              ? Colors.white.withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.90),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: dark ? 0.30 : 0.18),
            blurRadius: size * 0.30,
            offset: Offset(0, size * 0.10),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: size * 0.08,
            left: size * 0.12,
            right: size * 0.22,
            child: Container(
              height: size * 0.22,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: dark ? 0.30 : 0.65),
                    Colors.white.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Text(emoji, style: TextStyle(fontSize: emojiSize ?? size * 0.50)),
        ],
      ),
    );

    if (semanticLabel == null || semanticLabel!.isEmpty) {
      return ExcludeSemantics(child: badge);
    }
    return Semantics(label: semanticLabel, child: badge);
  }
}
