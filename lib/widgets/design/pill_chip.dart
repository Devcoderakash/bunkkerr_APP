import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';

/// Fully rounded interactive pill filter/choice chip with 48px minimum tap target.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.emoji,
    this.icon,
    this.tone,
    this.semanticLabel,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final String? emoji;
  final IconData? icon;
  final CandyTone? tone;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final selectedBg = tone != null
        ? context.candyAccent(tone!)
        : context.inkBg;
    final selectedFg = tone != null
        ? (context.isDark ? AppColors.ink : AppColors.onInk)
        : context.onInkFg;

    final bgColor = isSelected
        ? selectedBg
        : context.surfaceColor.withValues(alpha: context.isDark ? 0.62 : 0.72);
    final fgColor = isSelected ? selectedFg : context.primaryText;

    return Semantics(
      button: true,
      selected: isSelected,
      label: semanticLabel ?? label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: AnimatedContainer(
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color.lerp(selectedBg, Colors.white, 0.14) ??
                              selectedBg,
                          selectedBg,
                        ],
                      )
                    : null,
                color: isSelected ? null : bgColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                border: Border.all(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.34)
                      : Colors.white.withValues(alpha: context.isDark ? 0.16 : 0.85),
                  width: 1.2,
                ),
                boxShadow: isSelected
                    ? context.softTintedShadow(selectedBg)
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: context.isDark ? 0.20 : 0.04,
                          ),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (emoji != null) ...[
                    Text(emoji!, style: const TextStyle(fontSize: 15)),
                    const SizedBox(width: 6),
                  ] else if (icon != null) ...[
                    Icon(icon, size: 16, color: fgColor),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: textTheme.labelLarge?.copyWith(
                      color: fgColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
