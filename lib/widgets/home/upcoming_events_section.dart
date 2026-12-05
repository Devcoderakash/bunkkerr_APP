import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/event.dart';
import '../../models/event_category.dart';
import '../../theme/app_strings.dart';
import '../../theme/app_theme.dart';
import '../design/design_system.dart';

/// Horizontal "Happening soon" Candy Bento event cards on Home.
class UpcomingEventsSection extends StatelessWidget {
  const UpcomingEventsSection({
    super.key,
    required this.events,
    required this.onViewAllTap,
    required this.onEventTap,
  });

  final List<Event> events;
  final VoidCallback onViewAllTap;
  final ValueChanged<Event> onEventTap;

  static CandyTone _toneFor(EventCategory cat) => switch (cat) {
    EventCategory.hackathon => CandyTone.lavender,
    EventCategory.fest => CandyTone.pink,
    EventCategory.workshop => CandyTone.sky,
    EventCategory.club => CandyTone.peach,
    EventCategory.sports => CandyTone.mint,
    EventCategory.other => CandyTone.lime,
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final previewEvents = events.take(4).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: AppStrings.happeningSoonTitle,
          actionLabel: AppStrings.seeAllButton,
          onActionTap: onViewAllTap,
        ),
        const SizedBox(height: 12),
        if (previewEvents.isEmpty)
          GlassCard(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                const Mascot(mood: MascotMood.sleepy, size: 46),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    AppStrings.noUpcomingEvents,
                    style: textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          )
        else
          Builder(
            builder: (context) {
              final textScale = MediaQuery.textScalerOf(context).scale(1.0);
              final scaleExtra = (textScale - 1.0).clamp(0.0, 0.8);
              return SizedBox(
                height: 188 + scaleExtra * 64,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: previewEvents.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final event = previewEvents[index];
                    final tone = _toneFor(event.category);
                    final accent = context.candyAccent(tone);
                    return SizedBox(
                      width: 246 + scaleExtra * 52,
                      child: BentoTile(
                        tone: tone,
                        padding: const EdgeInsets.all(16),
                        semanticLabel:
                            '${event.title}, ${formatEventDateTime(event.dateTime)}',
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onEventTap(event);
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Blob3D(
                                  emoji: event.category.emoji,
                                  tone: tone,
                                  size: 38,
                                  borderRadius: 13,
                                  colors: event.category.gradientColors,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: context.surfaceColor.withValues(
                                          alpha: 0.72,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        event.category.label,
                                        style: textTheme.bodySmall?.copyWith(
                                          color: accent,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: event.isFree
                                        ? context.successTintBg
                                        : context.surfaceColor.withValues(
                                            alpha: 0.72,
                                          ),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    event.isFree
                                        ? AppStrings.freeBadge
                                        : '₹${event.price}',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: event.isFree
                                          ? AppColors.success
                                          : context.primaryText,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              event.title,
                              style: textTheme.titleMedium,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const Spacer(),
                            Row(
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 14,
                                  color: context.secondaryText,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    formatEventDateTime(event.dateTime),
                                    style: textTheme.bodySmall?.copyWith(
                                      fontSize: 11.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 14,
                                  color: context.secondaryText,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    event.venue,
                                    style: textTheme.bodySmall?.copyWith(
                                      fontSize: 11.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
      ],
    );
  }
}
