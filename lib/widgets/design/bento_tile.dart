import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';
import 'blob_3d.dart';

/// Candy Bento card surface with pastel light tint / deep obsidian dark glass + optional spring tap.
class BentoTile extends StatefulWidget {
  const BentoTile({
    super.key,
    this.tone = CandyTone.lavender,
    this.radius,
    this.padding = const EdgeInsets.all(18),
    this.title,
    this.subtitle,
    this.leadingEmoji,
    this.trailingChip,
    this.child,
    this.onTap,
    this.semanticLabel,
    this.backgroundColor,
    this.borderColor,
  });

  final CandyTone tone;
  final double? radius;
  final EdgeInsetsGeometry padding;
  final String? title;
  final String? subtitle;
  final String? leadingEmoji;
  final Widget? trailingChip;
  final Widget? child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  State<BentoTile> createState() => _BentoTileState();
}

class _BentoTileState extends State<BentoTile> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final dark = context.isDark;
    final fill = widget.backgroundColor ?? context.candyFill(widget.tone);
    final border = widget.borderColor ?? context.candyBorder(widget.tone);
    final glassTop = fill.withValues(alpha: dark ? 0.80 : 0.82);
    final highlightEnd = Color.lerp(
      fill,
      dark ? AppColors.darkSurfaceElevated : Colors.white,
      dark ? 0.28 : 0.64,
    )!.withValues(alpha: dark ? 0.66 : 0.68);
    final specularBorder = Color.lerp(
      border,
      Colors.white,
      dark ? 0.22 : 0.72,
    )!;
    final cornerRadius = widget.radius ?? AppTheme.radiusBento;
    final borderRadius = BorderRadius.circular(cornerRadius);

    final innerContent =
        widget.child ??
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.leadingEmoji != null || widget.trailingChip != null) ...[
              Row(
                children: [
                  if (widget.leadingEmoji != null)
                    Blob3D(
                      emoji: widget.leadingEmoji!,
                      tone: widget.tone,
                      size: 46,
                    ),
                  const Spacer(),
                  if (widget.trailingChip != null) widget.trailingChip!,
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (widget.title != null)
              Text(
                widget.title!,
                style: textTheme.titleMedium?.copyWith(
                  color: context.primaryText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            if (widget.subtitle != null) ...[
              const SizedBox(height: 3),
              Text(
                widget.subtitle!,
                style: textTheme.bodySmall?.copyWith(
                  color: context.secondaryText,
                ),
              ),
            ],
          ],
        );

    final decorated = AnimatedScale(
      scale: (_isPressed && widget.onTap != null && !disableAnimations)
          ? 0.97
          : 1.0,
      duration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 140),
      curve: Curves.easeOutBack,
      child: RepaintBoundary(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [glassTop, highlightEnd],
            ),
            borderRadius: borderRadius,
            border: Border.all(color: specularBorder, width: 1.35),
            boxShadow: context.softTintedShadow(
              context.candyAccent(widget.tone),
            ),
          ),
          child: ClipRRect(
            borderRadius: borderRadius,
            child: Stack(
              children: [
                Material(
                  color: Colors.transparent,
                  borderRadius: borderRadius,
                  child: InkWell(
                    borderRadius: borderRadius,
                    onTapDown: widget.onTap != null
                        ? (_) => setState(() => _isPressed = true)
                        : null,
                    onTapCancel: widget.onTap != null
                        ? () => setState(() => _isPressed = false)
                        : null,
                    onTap: widget.onTap == null
                        ? null
                        : () {
                            setState(() => _isPressed = false);
                            HapticFeedback.selectionClick();
                            widget.onTap!();
                          },
                    child: Padding(padding: widget.padding, child: innerContent),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 16,
                  right: 16,
                  child: IgnorePointer(
                    child: Container(
                      height: 1.5,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.0),
                            Colors.white.withValues(alpha: dark ? 0.28 : 0.90),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (widget.onTap != null || widget.semanticLabel != null) {
      return Semantics(
        button: widget.onTap != null,
        label: widget.semanticLabel ?? widget.title,
        child: decorated,
      );
    }
    return decorated;
  }
}
