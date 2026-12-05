import 'package:flutter/material.dart';

/// Shared helper to skip entrance animations when OS reduced-motion is enabled.
extension MotionRespectExtension on Widget {
  Widget animateIfEnabled(
    BuildContext context,
    Widget Function(Widget child) buildAnimation,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return this;
    return buildAnimation(this);
  }
}
