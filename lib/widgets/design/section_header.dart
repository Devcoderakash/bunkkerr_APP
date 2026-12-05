import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_strings.dart';
import '../../theme/app_theme.dart';

/// Section header with Space Grotesk heading and optional 48px-tall action link ("See all").
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel = AppStrings.seeAllButton,
    this.onActionTap,
    this.leadingEmoji,
    this.badge,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onActionTap;
  final String? leadingEmoji;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        if (leadingEmoji != null) ...[
          ExcludeSemantics(
            child: Text(leadingEmoji!, style: const TextStyle(fontSize: 18)),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  style: textTheme.titleLarge?.copyWith(
                    color: context.primaryText,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (badge != null) ...[const SizedBox(width: 8), badge!],
            ],
          ),
        ),
        if (onActionTap != null && actionLabel != null)
          Semantics(
            button: true,
            label: '$actionLabel $title',
            child: TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                foregroundColor: context.accentColor,
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                onActionTap!();
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    style: textTheme.labelLarge?.copyWith(
                      color: context.accentColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 12,
                    color: context.accentColor,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
