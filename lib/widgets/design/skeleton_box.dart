import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../theme/app_theme.dart';

/// Shimmering loading placeholder that respects reduced motion & settles cleanly in tests.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius,
  });

  final double? width;
  final double height;
  final BorderRadiusGeometry? borderRadius;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isTestBinding = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    final box = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.mutedSurface,
        borderRadius:
            borderRadius ?? BorderRadius.circular(AppTheme.radiusMedium),
      ),
    );

    if (disableAnimations || isTestBinding) {
      return box;
    }

    return box
        .animate(onPlay: (controller) => controller.repeat(reverse: true))
        .fade(begin: 0.55, end: 1.0, duration: 750.ms);
  }
}
