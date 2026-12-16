import 'package:flutter/material.dart';

import '../data/seed_pandoer_data.dart';
import '../models/profile_quest_entry.dart';
import '../models/taken_quest_record.dart';
import '../services/post_service.dart';
import '../services/quest_history_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/post_list.dart';

class ProfileQuestDetailPage extends StatelessWidget {
  const ProfileQuestDetailPage({
    super.key,
    required this.userId,
    required this.questEntry,
  });

  final String userId;
  final ProfileQuestEntry questEntry;

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final records = QuestHistoryService.recordsForUser(userId)
        .where((r) => r.questTitle == questEntry.title)
        .toList();
    final badgeNames =
        records.map((r) => r.badgeName.toUpperCase()).toSet();

    final seededPosts = SeedPandoerData.postsForUser(userId);
    final localPosts = PostService.localPostsForUser(userId);
    final allUserPosts = [...localPosts, ...seededPosts];
    final matchingPosts = allUserPosts.where((post) {
      final matchesBadge =
          badgeNames.contains(post.categoryLabel.toUpperCase());
      final matchesDate = records.any((r) => _formatDate(r.takenAt) == post.date);
      return matchesBadge && (records.isEmpty || matchesDate);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(questEntry.title, style: AppTextStyles.sectionTitle),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimens.pagePadding),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.section,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: questEntry.iconBackgroundColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          questEntry.icon,
                          size: 26,
                          color: AppColors.background,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              questEntry.title,
                              style: AppTextStyles.sectionTitle.copyWith(
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${records.length} kali diambil${badgeNames.isNotEmpty ? ' • ${badgeNames.first}' : ''}',
                              style: AppTextStyles.profileListSubtitle,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Riwayat Pengambilan',
                  style: AppTextStyles.monthHeading.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 10),
                for (final TakenQuestRecord rec in records)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.section,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 18,
                          color: questEntry.iconBackgroundColor,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                rec.badgeName,
                                style: AppTextStyles.postName.copyWith(
                                  fontSize: 13.5,
                                ),
                              ),
                              if (rec.subcategory.isNotEmpty)
                                Text(
                                  rec.subcategory,
                                  style: AppTextStyles.profileListSubtitle,
                                ),
                            ],
                          ),
                        ),
                        Text(
                          _formatDate(rec.takenAt),
                          style: AppTextStyles.profileListSubtitle,
                        ),
                      ],
                    ),
                  ),
                if (matchingPosts.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Postingan Terkait',
                    style: AppTextStyles.monthHeading.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  PostList(posts: matchingPosts),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
