import 'package:flutter/material.dart';

import '../models/achievement.dart';
import '../services/quest_history_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import 'achievement_card.dart';
import 'empty_state_view.dart';

class AchievementSection extends StatelessWidget {
  const AchievementSection({
    super.key,
    required this.groups,
    this.availableMonths = const [],
    this.selectedMonthKey,
    this.onMonthChanged,
    this.sortMode = RecapSortMode.top,
    this.onSortChanged,
    this.emptyMessage,
    this.emptyActionLabel,
    this.onEmptyAction,
  });

  final List<AchievementGroup> groups;
  final List<MonthFilterOption> availableMonths;
  final String? selectedMonthKey;
  final ValueChanged<String?>? onMonthChanged;
  final RecapSortMode sortMode;
  final ValueChanged<RecapSortMode>? onSortChanged;
  final String? emptyMessage;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;

  @override
  Widget build(BuildContext context) {
    final canSelectMonth =
        availableMonths.isNotEmpty && onMonthChanged != null;

    if (groups.isEmpty && !canSelectMonth) {
      if (emptyMessage == null || emptyMessage!.isEmpty) {
        return const SizedBox.shrink();
      }
      return EmptyStateView(
        icon: Icons.emoji_events_outlined,
        title: 'Belum Ada Rekap Badge',
        subtitle: emptyMessage,
        actionLabel: emptyActionLabel,
        onAction: onEmptyAction,
      );
    }

    final currentMonthValue =
        availableMonths.any((m) => m.key == selectedMonthKey)
            ? selectedMonthKey
            : (availableMonths.isNotEmpty ? availableMonths.first.key : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (canSelectMonth) ...[
          DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              key: const Key('recap_month_dropdown'),
              value: currentMonthValue,
              isDense: true,
              dropdownColor: AppColors.section,
              borderRadius: BorderRadius.circular(12),
              icon: const Padding(
                padding: EdgeInsets.only(left: 4),
                child: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.textPrimary,
                  size: 22,
                ),
              ),
              style: AppTextStyles.monthHeading,
              items: [
                for (final option in availableMonths)
                  DropdownMenuItem<String?>(
                    value: option.key,
                    child: Text(option.label, style: AppTextStyles.monthHeading),
                  ),
              ],
              onChanged: onMonthChanged,
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (groups.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              emptyMessage ?? 'No badges in this month.',
              style: AppTextStyles.groupDescription,
            ),
          )
        else
          for (var i = 0; i < groups.length; i++) ...[
            if (i > 0) const SizedBox(height: AppDimens.sectionGap),
            if (!canSelectMonth) ...[
              Text(groups[i].monthLabel, style: AppTextStyles.monthHeading),
              const SizedBox(height: 12),
            ],
            _AchievementGrid(achievements: groups[i].achievements),
          ],
      ],
    );
  }
}

class _AchievementGrid extends StatelessWidget {
  const _AchievementGrid({required this.achievements});

  final List<Achievement> achievements;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 820
            ? 4
            : constraints.maxWidth >= 540
                ? 3
                : 2;

        final rows = <Widget>[];
        for (var i = 0; i < achievements.length; i += columns) {
          rows.add(
            Padding(
              padding: EdgeInsets.only(
                bottom: i + columns < achievements.length ? 10 : 0,
              ),
              child: Row(
                children: [
                  for (var col = 0; col < columns; col++) ...[
                    if (col > 0) const SizedBox(width: 10),
                    Expanded(
                      child: (i + col) < achievements.length
                          ? AchievementCard(achievement: achievements[i + col])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          );
        }
        return Column(children: rows);
      },
    );
  }
}
