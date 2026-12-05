import 'package:flutter/material.dart';

/// Topics campus seniors can mentor juniors on or answer in Q&A.
enum SeniorTopic {
  placements,
  coding,
  dsa,
  hackathons,
  exams,
  internships,
  collegeLife,
  higherStudies;

  static SeniorTopic fromName(String? raw) {
    final normalized = raw?.trim();
    for (final topic in SeniorTopic.values) {
      if (topic.name == normalized) return topic;
    }
    return SeniorTopic.placements;
  }
}

/// Display label, emoji, and gradient palette for each [SeniorTopic].
extension SeniorTopicDetails on SeniorTopic {
  String get label => switch (this) {
    SeniorTopic.placements => 'Placements',
    SeniorTopic.coding => 'Coding',
    SeniorTopic.dsa => 'DSA',
    SeniorTopic.hackathons => 'Hackathons',
    SeniorTopic.exams => 'Exams',
    SeniorTopic.internships => 'Internships',
    SeniorTopic.collegeLife => 'College Life',
    SeniorTopic.higherStudies => 'Higher Studies',
  };

  String get emoji => switch (this) {
    SeniorTopic.placements => '💎',
    SeniorTopic.coding => '👾',
    SeniorTopic.dsa => '⚡',
    SeniorTopic.hackathons => '🪩',
    SeniorTopic.exams => '🕯️',
    SeniorTopic.internships => '🚀',
    SeniorTopic.collegeLife => '🦋',
    SeniorTopic.higherStudies => '🪐',
  };

  List<Color> get gradientColors => switch (this) {
    SeniorTopic.placements => const [Color(0xFF5B3CE8), Color(0xFF7C5CFF)],
    SeniorTopic.coding => const [Color(0xFF4F46E5), Color(0xFF0EA5A4)],
    SeniorTopic.dsa => const [Color(0xFF6842F5), Color(0xFF9333EA)],
    SeniorTopic.hackathons => const [Color(0xFFF59E0B), Color(0xFF7C3AED)],
    SeniorTopic.exams => const [Color(0xFF0EA5A4), Color(0xFF4F46E5)],
    SeniorTopic.internships => const [Color(0xFF10B981), Color(0xFF0EA5A4)],
    SeniorTopic.collegeLife => const [Color(0xFF7E22CE), Color(0xFFA855F7)],
    SeniorTopic.higherStudies => const [Color(0xFF4338CA), Color(0xFF6842F5)],
  };
}
