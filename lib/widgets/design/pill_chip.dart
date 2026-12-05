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

    final bgColor = isSelected ? selectedBg : context.surfaceColor;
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
                color: bgColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                border: Border.all(
                  color: isSelected ? Colors.transparent : context.borderColor,
                ),
                boxShadow: isSelected
                    ? context.softTintedShadow(selectedBg)
                    : null,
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
