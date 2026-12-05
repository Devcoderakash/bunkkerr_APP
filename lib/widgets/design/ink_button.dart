import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';

/// Primary Candy Bento CTA pill button: near-black Ink in Light Mode, electric Lime in Dark Mode.
class InkButton extends StatefulWidget {
  const InkButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.isCompleted = false,
    this.trailingIcon,
    this.leadingIcon,
    this.height = 52,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isCompleted;
  final IconData? trailingIcon;
  final IconData? leadingIcon;
  final double height;
  final bool expand;

  @override
  State<InkButton> createState() => _InkButtonState();
}

class _InkButtonState extends State<InkButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isDisabled =
        widget.isLoading || widget.isCompleted || widget.onPressed == null;
    final bg = widget.isCompleted ? context.chipTintBg : context.inkBg;
    final fg = widget.isCompleted ? context.chipTintFg : context.onInkFg;

    return Semantics(
      button: true,
      enabled: !isDisabled,
      label: widget.label,
      child: AnimatedScale(
        scale: (_pressed && !isDisabled && !disableAnimations) ? 0.97 : 1.0,
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 120),
        curve: Curves.easeOutBack,
        child: AnimatedOpacity(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 180),
          opacity: isDisabled && !widget.isCompleted ? 0.55 : 1.0,
          child: Container(
            width: widget.expand ? double.infinity : null,
            height: widget.height < 48 ? 48 : widget.height,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(bg, Colors.white, context.isDark ? 0.12 : 0.10) ?? bg,
                  bg,
                ],
              ),
              borderRadius: BorderRadius.circular(AppTheme.radiusPill),
              border: Border.all(
                color: Colors.white.withValues(alpha: context.isDark ? 0.25 : 0.22),
                width: 1.1,
              ),
              boxShadow: isDisabled ? null : context.softTintedShadow(bg),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radiusPill),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                onTapDown: isDisabled
                    ? null
                    : (_) => setState(() => _pressed = true),
                onTapCancel: isDisabled
                    ? null
                    : () => setState(() => _pressed = false),
                onTap: isDisabled
                    ? null
                    : () {
                        setState(() => _pressed = false);
                        HapticFeedback.lightImpact();
                        widget.onPressed!();
                      },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Center(
                    widthFactor: widget.expand ? null : 1.0,
                    child: widget.isLoading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: fg,
                            ),
                          )
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.leadingIcon != null) ...[
                                  Icon(widget.leadingIcon, size: 18, color: fg),
                                  const SizedBox(width: 8),
                                ],
                                Text(
                                  widget.label,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color: fg,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                if (widget.trailingIcon != null) ...[
                                  const SizedBox(width: 8),
                                  Icon(
                                    widget.trailingIcon,
                                    size: 18,
                                    color: fg,
                                  ),
                                ],
                              ],
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
