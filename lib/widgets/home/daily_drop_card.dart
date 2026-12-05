import 'package:flutter/material.dart';

import '../../models/engagement_models.dart';
import '../../theme/app_theme.dart';
import '../design/design_system.dart';

/// Optional daily campus prompt widget on Home with real response count & privacy toggle.
class DailyDropCard extends StatelessWidget {
  const DailyDropCard({
    super.key,
    required this.dailyDrop,
    required this.onAnswer,
    required this.onOpenSafetyHub,
    required this.onOpenAuraHub,
  });

  final DailyDropState dailyDrop;
  final VoidCallback onAnswer;
  final VoidCallback onOpenSafetyHub;
  final VoidCallback onOpenAuraHub;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: context.chipTintBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '☀️ DAILY DROP • ${dailyDrop.responseCount} replies',
                      style: textTheme.labelSmall?.copyWith(
                        color: context.chipTintFg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (dailyDrop.hasResponded)
                    Text(
                      'Answered',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                dailyDrop.promptText,
                style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              if (dailyDrop.hasResponded)
                Text(
                  '"${dailyDrop.myResponse}" (${dailyDrop.myIsAnonymous ? 'Anonymous' : 'Public name'})',
                  style: textTheme.bodySmall,
                )
              else
                Text(
                  'Optional — answer once today anonymously or with your name.',
                  style: textTheme.bodySmall,
                ),
              const SizedBox(height: 12),
              InkButton(
                label: dailyDrop.hasResponded ? 'View replies' : 'Drop a reply',
                height: 48,
                onPressed: onAnswer,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: BentoTile(
                tone: CandyTone.lavender,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: onOpenAuraHub,
                child: Row(
                  children: [
                    const Text('✨', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Aura & Streaks',
                            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Titles & Recap',
                            style: textTheme.labelSmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: BentoTile(
                tone: CandyTone.peach,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: onOpenSafetyHub,
                child: Row(
                  children: [
                    const Text('🛡️', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Safe Walk & SOS',
                            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Trusted buddy watch',
                            style: textTheme.labelSmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
