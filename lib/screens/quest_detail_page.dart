import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/quest.dart';
import '../models/quest_category.dart';
import '../services/auth_service.dart';
import '../services/quest_history_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/glyph_icon.dart';
import 'create_post_dialog.dart';

class QuestDetailPage extends StatefulWidget {
  const QuestDetailPage({
    super.key,
    required this.quest,
    required this.category,
  });

  final Quest quest;
  final QuestCategory category;

  @override
  State<QuestDetailPage> createState() => _QuestDetailPageState();
}

class _QuestDetailPageState extends State<QuestDetailPage> {
  bool _isTaking = false;

  Future<void> _takeQuest() async {
    if (_isTaking) return;
    final currentUser = AuthService().currentUser;
    final currentProfile = AuthService.profileNotifier.value;
    final userId = (currentUser != null && currentUser.id.isNotEmpty)
        ? currentUser.id
        : currentProfile.id;

    if (userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login terlebih dahulu')),
      );
      return;
    }

    setState(() => _isTaking = true);
    HapticFeedback.mediumImpact();
    await QuestHistoryService.recordQuestTaken(
      userId: userId,
      quest: widget.quest,
    );
    AuthService.refreshProfile();
    if (!mounted) return;
    setState(() => _isTaking = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '+1 Quest Taken! Badge ${widget.quest.achievementLabel} ditambahkan ke profil.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quest = widget.quest;
    final category = widget.category;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          category.name.replaceAll('\n', ' '),
          style: AppTextStyles.seeMore,
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.randomizeGlow,
        foregroundColor: Colors.black,
        tooltip: 'Upload Progress Quest',
        onPressed: () {
          CreatePostDialog.show(
            context,
            initialQuest: quest,
            initialCategory: category,
          );
        },
        child: const Icon(Icons.add_rounded, size: 30),
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppDimens.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: category.color,
                borderRadius: BorderRadius.circular(AppDimens.categoryRadius),
              ),
              alignment: Alignment.center,
              child: GlyphIcon(
                glyph: quest.glyph,
                color: Colors.white,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            if (quest.subcategory.isNotEmpty) ...[
              Text(
                quest.subcategory,
                style: AppTextStyles.groupDescription.copyWith(
                  color: category.color,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
            ],
            Text(quest.title, style: AppTextStyles.pageInstruction),
            const SizedBox(height: 8),
            Text(quest.achievementLabel, style: AppTextStyles.questLabel),
            const SizedBox(height: 20),
            Text(quest.description, style: AppTextStyles.detailBody),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isTaking ? null : _takeQuest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: category.color,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _isTaking
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_circle_outline_rounded),
                label: Text(
                  _isTaking ? 'Menyimpan...' : 'Take Quest',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
