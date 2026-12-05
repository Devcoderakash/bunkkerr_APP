import 'package:flutter/material.dart';

import '../theme/app_strings.dart';
import '../theme/app_theme.dart';

/// Available daily campus plans a student can choose from.
enum PlanType { bunk, study, canteen, chill, library }

/// English display copy, Material icon, emoji, and gradient pair for [PlanType].
extension PlanTypeDetails on PlanType {
  String get label => switch (this) {
    PlanType.bunk => AppStrings.planBunkSubtitle,
    PlanType.study => AppStrings.planStudySubtitle,
    PlanType.canteen => AppStrings.planCanteenSubtitle,
    PlanType.chill => AppStrings.planChillSubtitle,
    PlanType.library => AppStrings.planLibrarySubtitle,
  };

  String get pulsePhrase => switch (this) {
    PlanType.bunk => AppStrings.planBunkPulse,
    PlanType.study => AppStrings.planStudyPulse,
    PlanType.canteen => AppStrings.planCanteenPulse,
    PlanType.chill => AppStrings.planChillPulse,
    PlanType.library => AppStrings.planLibraryPulse,
  };

  IconData get icon => switch (this) {
    PlanType.bunk => Icons.directions_run_rounded,
    PlanType.study => Icons.menu_book_rounded,
    PlanType.canteen => Icons.local_cafe_rounded,
    PlanType.chill => Icons.weekend_rounded,
    PlanType.library => Icons.headphones_rounded,
  };

  String get emoji => switch (this) {
    PlanType.bunk => '🛹',
    PlanType.study => '🎧',
    PlanType.canteen => '🧋',
    PlanType.chill => '🪩',
    PlanType.library => '🕯️',
  };

  String get description => switch (this) {
    PlanType.bunk => 'Out of class for a bit',
    PlanType.study => 'Deep focus mode',
    PlanType.canteen => 'Coffee, snacks & catchups',
    PlanType.chill => 'Hanging out on campus',
    PlanType.library => 'Quiet study session',
  };

  List<Color> get gradientColors => switch (this) {
    PlanType.bunk => AppColors.planBunkGradient,
    PlanType.study => AppColors.planStudyGradient,
    PlanType.canteen =>
      AppStrings.planCanteenLabel.isNotEmpty
          ? AppColors.planCanteenGradient
          : AppColors.planCanteenGradient,
    PlanType.chill => AppColors.planChillGradient,
    PlanType.library => AppColors.planLibraryGradient,
  };
}
