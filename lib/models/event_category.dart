import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Categories for campus events shown on Bunkkerrs.
enum EventCategory { hackathon, fest, workshop, club, sports, other }

/// Display label, Material icon, emoji, and gradient color pair for [EventCategory].
extension EventCategoryDetails on EventCategory {
  String get label => switch (this) {
    EventCategory.hackathon => 'Hackathon',
    EventCategory.fest => 'Fest',
    EventCategory.workshop => 'Workshop',
    EventCategory.club => 'Club',
    EventCategory.sports => 'Sports',
    EventCategory.other => 'Other',
  };

  IconData get icon => switch (this) {
    EventCategory.hackathon => Icons.code_rounded,
    EventCategory.fest => Icons.celebration_rounded,
    EventCategory.workshop => Icons.handyman_rounded,
    EventCategory.club => Icons.theater_comedy_rounded,
    EventCategory.sports => Icons.sports_cricket_rounded,
    EventCategory.other => Icons.auto_awesome_rounded,
  };

  String get emoji => switch (this) {
    EventCategory.hackathon => '👾',
    EventCategory.fest => '🪩',
    EventCategory.workshop => '⚡',
    EventCategory.club => '🦋',
    EventCategory.sports => '🔥',
    EventCategory.other => '✨',
  };

  List<Color> get gradientColors => switch (this) {
    EventCategory.hackathon => AppColors.eventHackathonGradient,
    EventCategory.fest => AppColors.eventFestGradient,
    EventCategory.workshop => AppColors.eventWorkshopGradient,
    EventCategory.club => AppColors.eventClubGradient,
    EventCategory.sports => AppColors.eventSportsGradient,
    EventCategory.other => AppColors.eventOtherGradient,
  };
}
