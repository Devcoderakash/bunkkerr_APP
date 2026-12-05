import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_strings.dart';
import '../../theme/app_theme.dart';
import '../design/blob_3d.dart';

/// Rotating brand-gradient promo banner with protective text scrim and 48px circular CTA.
class PromoStripCard extends StatelessWidget {
  const PromoStripCard({
    super.key,
    required this.showSeniorPromo,
    required this.onTap,
  });

  final bool showSeniorPromo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final title = showSeniorPromo
        ? AppStrings.promoSeniorTitle
        : AppStrings.promoQuestTitle;
    final subtitle = showSeniorPromo
        ? AppStrings.promoSeniorSubtitle
        : AppStrings.promoQuestSubtitle;
    final emoji = showSeniorPromo ? '🎓' : '⚡';

    return Semantics(
      button: true,
      label: title,
      child: RepaintBoundary(
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF5B3CE8), Color(0xFF9333EA)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusBento),
            boxShadow: context.softTintedShadow(AppColors.accentPurple),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppTheme.radiusBento),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppTheme.radiusBento),
              onTap: () {
                HapticFeedback.selectionClick();
                onTap();
              },
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTheme.radiusBento),
                  color: context.subtleScrim,
                ),
                child: Row(
                  children: [
                    Blob3D(
                      emoji: emoji,
                      size: 50,
                      colors: [
                        Colors.white.withValues(alpha: 0.28),
                        Colors.white.withValues(alpha: 0.10),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: textTheme.titleMedium?.copyWith(
                              color: AppColors.onAccent,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.onAccent.withValues(alpha: 0.90),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: context.surfaceColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: context.primaryText,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
