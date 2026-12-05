import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'design/ink_button.dart';

/// Primary CTA pill button synced to Candy Bento + Glass (`InkButton`).
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.isCompleted = false,
    this.trailingIcon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isCompleted;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    return InkButton(
      label: label,
      isLoading: isLoading,
      isCompleted: isCompleted,
      trailingIcon: trailingIcon,
      onPressed: onPressed == null
          ? null
          : () {
              HapticFeedback.lightImpact();
              onPressed!();
            },
    );
  }
}
