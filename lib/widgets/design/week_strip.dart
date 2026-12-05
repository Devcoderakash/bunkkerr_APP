import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';

/// Data model representing a single day pill in [WeekStrip].
class WeekDayItem {
  const WeekDayItem({
    required this.date,
    required this.shortLabel,
    required this.dayNumber,
    this.hasActivity = false,
  });

  final DateTime date;
  final String shortLabel;
  final int dayNumber;
  final bool hasActivity;
}

/// 7-day horizontal Sun–Sat pill selector with activity dots and selected Ink/Lime states.
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.days,
    required this.selectedDate,
    required this.onSelectDate,
  });

  final List<WeekDayItem> days;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelectDate;

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final selectedBg = context.inkBg;
    final selectedFg = context.onInkFg;

    return Row(
      children: days.map((day) {
        final isSelected = _isSameDay(day.date, selectedDate);
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.5),
            child: Semantics(
              button: true,
              selected: isSelected,
              label: '${day.shortLabel} ${day.dayNumber}',
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onSelectDate(day.date);
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 58),
                    child: AnimatedContainer(
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? selectedBg : context.glassSurface,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusPill,
                        ),
                        border: Border.all(
                          color: isSelected
                              ? Colors.transparent
                              : context.glassBorder,
                        ),
                        boxShadow: isSelected
                            ? context.softTintedShadow(selectedBg)
                            : null,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              day.shortLabel,
                              style: textTheme.labelSmall?.copyWith(
                                color: isSelected
                                    ? selectedFg.withValues(alpha: 0.78)
                                    : context.secondaryText,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${day.dayNumber}',
                            style: textTheme.labelLarge?.copyWith(
                              color: isSelected
                                  ? selectedFg
                                  : context.primaryText,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                            maxLines: 1,
                          ),
                          const SizedBox(height: 3),
                          AnimatedContainer(
                            duration: disableAnimations
                                ? Duration.zero
                                : const Duration(milliseconds: 160),
                            width: day.hasActivity ? 5 : 0,
                            height: day.hasActivity ? 5 : 0,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? (context.isDark
                                        ? AppColors.ink
                                        : AppColors.accentLime)
                                  : context.accentColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
