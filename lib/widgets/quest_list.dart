import 'package:flutter/material.dart';

import '../models/profile_quest_entry.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';

class QuestList extends StatelessWidget {
  const QuestList({
    super.key,
    required this.quests,
    this.onTap,
    this.onRemove,
  });

  final List<ProfileQuestEntry> quests;
  final ValueChanged<ProfileQuestEntry>? onTap;
  final ValueChanged<ProfileQuestEntry>? onRemove;

  @override
  Widget build(BuildContext context) {
    if (quests.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Text('No quests taken yet.', style: AppTextStyles.emptyTab),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < quests.length; i++) ...[
          if (i > 0) const SizedBox(height: AppDimens.profileListGap),
          QuestListItem(
            quest: quests[i],
            onTap: onTap == null ? null : () => onTap!(quests[i]),
          ),
        ],
      ],
    );
  }
}

class QuestListItem extends StatelessWidget {
  const QuestListItem({
    super.key,
    required this.quest,
    this.onTap,
  });

  final ProfileQuestEntry quest;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: AppDimens.profileListIconSize,
                height: AppDimens.profileListIconSize,
                decoration: BoxDecoration(
                  color: quest.iconBackgroundColor,
                  borderRadius:
                      BorderRadius.circular(AppDimens.questIconRadius),
                ),
                alignment: Alignment.center,
                child: Icon(
                  quest.icon,
                  size: 22,
                  color: AppColors.background,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quest.title,
                      style: AppTextStyles.profileListTitle,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      quest.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.profileListSubtitle,
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 8, right: 4),
                child: Icon(
                  Icons.more_horiz_rounded,
                  color: AppColors.textSecondary,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
