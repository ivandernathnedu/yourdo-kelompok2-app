import 'package:flutter/material.dart';

class Achievement {
  const Achievement({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    this.count = 1,
    this.latestTakenAt,
  });

  final String id;
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final int count;
  final DateTime? latestTakenAt;
}

class AchievementGroup {
  const AchievementGroup({
    required this.monthLabel,
    required this.achievements,
    this.monthKey = '',
  });

  final String monthLabel;
  final String monthKey;
  final List<Achievement> achievements;
}
