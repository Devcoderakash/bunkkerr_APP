import 'package:flutter/material.dart';

import '../../theme/app_strings.dart';
import '../../theme/app_theme.dart';
import '../design/design_system.dart';

/// Compact glass safety reassurance strip at the bottom of Home.
class SafetyStripCard extends StatelessWidget {
  const SafetyStripCard({super.key, required this.onSafetyTipsTap});

  final VoidCallback onSafetyTipsTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      borderRadius: BorderRadius.circular(AppTheme.radiusBento),
      borderColor: context.borderColor,
      child: Row(
        children: [
          const Blob3D(
            emoji: '🛡️',
            tone: CandyTone.mint,
            size: 38,
            borderRadius: 13,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppStrings.safetyStripText,
              style: textTheme.bodyMedium?.copyWith(
                color: context.primaryText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: TextButton(
              onPressed: onSafetyTipsTap,
              child: Text(
                AppStrings.safetyTipsLink,
                style: textTheme.bodySmall?.copyWith(
                  color: context.accentColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
