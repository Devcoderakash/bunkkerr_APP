import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/event.dart';
import '../models/event_category.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import 'design/design_system.dart';

/// Candy Bento Event card with category 3D badge, bookmark toggle, and crisp tags.
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    required this.onTap,
    required this.onBookmarkTap,
  });

  final Event event;
  final VoidCallback onTap;
  final VoidCallback onBookmarkTap;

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
    final tone = _toneFor(event.category);
    final accent = context.candyAccent(tone);

    return BentoTile(
      tone: tone,
      padding: const EdgeInsets.all(16),
      semanticLabel:
          '${event.title}, ${formatEventDateTime(event.dateTime)}, ${event.venue}',
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Blob3D(
                emoji: event.category.emoji,
                tone: tone,
                size: 46,
                borderRadius: 15,
                colors: event.category.gradientColors,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.category.label.toUpperCase(),
                      style: textTheme.labelMedium?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      event.organizer,
                      style: textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Semantics(
                button: true,
                label: event.isSaved
                    ? AppStrings.removeBookmarkTooltip
                    : AppStrings.saveEventTooltip,
                child: Tooltip(
                  message: event.isSaved
                      ? AppStrings.removeBookmarkTooltip
                      : AppStrings.saveEventTooltip,
                  child: IconButton(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      onBookmarkTap();
                    },
                    icon: Icon(
                      event.isSaved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      color: event.isSaved
                          ? context.accentColor
                          : context.secondaryText,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            event.title,
            style: textTheme.titleLarge,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                Icons.schedule_rounded,
                size: 15,
                color: context.secondaryText,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  formatEventDateTime(event.dateTime),
                  style: textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                event.isOnline
                    ? Icons.wifi_tethering_rounded
                    : Icons.location_on_outlined,
                size: 15,
                color: context.secondaryText,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  event.isOnline
                      ? AppStrings.onlineVenue(event.venue)
                      : event.venue,
                  style: textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _EventBadge(
                      label: event.isFree
                          ? AppStrings.freeBadge
                          : '₹${event.price}',
                      fg: event.isFree
                          ? AppColors.success
                          : AppColors.accentPink,
                      bg: event.isFree
                          ? context.successTintBg
                          : context.surfaceColor.withValues(alpha: 0.72),
                    ),
                    if (event.isGirlsOnly)
                      _EventBadge(
                        label: AppStrings.girlsOnlyTag,
                        fg: AppColors.accentPink,
                        bg: context.surfaceColor.withValues(alpha: 0.72),
                      ),
                    if (event.isRegistered)
                      _EventBadge(
                        label: AppStrings.registeredBadge,
                        fg: context.chipTintFg,
                        bg: context.chipTintBg,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                AppStrings.goingCount(event.registeredCount),
                style: textTheme.bodySmall?.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: context.inkBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: context.onInkFg,
                  size: 16,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EventBadge extends StatelessWidget {
  const _EventBadge({required this.label, required this.fg, required this.bg});

  final String label;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
