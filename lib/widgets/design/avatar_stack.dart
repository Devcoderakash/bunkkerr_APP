import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Overlapping circular emoji avatar stack; renders nothing when empty.
class AvatarStack extends StatelessWidget {
  const AvatarStack({
    super.key,
    required this.emojis,
    this.maxVisible = 3,
    this.avatarSize = 32,
    this.overlapStep = 18,
    this.ringColor,
    this.semanticLabel,
  });

  final List<String> emojis;
  final int maxVisible;
  final double avatarSize;
  final double overlapStep;
  final Color? ringColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final visible = emojis.take(maxVisible).toList();
    if (visible.isEmpty) return const SizedBox.shrink();

    final extraCount = emojis.length - visible.length;
    final itemCount = visible.length + (extraCount > 0 ? 1 : 0);
    final totalWidth = avatarSize + (itemCount - 1) * overlapStep;
    final resolvedRing = ringColor ?? context.surfaceColor;

    final stack = SizedBox(
      width: totalWidth,
      height: avatarSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < visible.length; i++)
            Positioned(
              left: i * overlapStep,
              child: Container(
                width: avatarSize,
                height: avatarSize,
                decoration: BoxDecoration(
                  color: context.elevatedSurface,
                  shape: BoxShape.circle,
                  border: Border.all(color: resolvedRing, width: 2.0),
                  boxShadow: context.adaptiveShadow,
                ),
                alignment: Alignment.center,
                child: Text(
                  visible[i],
                  style: TextStyle(fontSize: avatarSize * 0.50),
                ),
              ),
            ),
          if (extraCount > 0)
            Positioned(
              left: visible.length * overlapStep,
              child: Container(
                width: avatarSize,
                height: avatarSize,
                decoration: BoxDecoration(
                  color: context.inkBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: resolvedRing, width: 2.0),
                ),
                alignment: Alignment.center,
                child: Text(
                  '+$extraCount',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.onInkFg,
                    fontWeight: FontWeight.w700,
                    fontSize: avatarSize * 0.34,
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (semanticLabel != null) {
      return Semantics(label: semanticLabel, child: stack);
    }
    return ExcludeSemantics(child: stack);
  }
}
