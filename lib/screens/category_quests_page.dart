import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/quest_repository.dart';
import '../models/quest.dart';
import '../models/quest_category.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/quest_card.dart';
import 'quest_detail_page.dart';

class CategoryQuestsPage extends StatefulWidget {
  const CategoryQuestsPage({
    super.key,
    required this.category,
    required this.repository,
    this.isPicker = false,
  });

  final QuestCategory category;
  final QuestRepository repository;
  final bool isPicker;

  @override
  State<CategoryQuestsPage> createState() => _CategoryQuestsPageState();
}

class _CategoryQuestsPageState extends State<CategoryQuestsPage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() => _query = value.trim());
    });
  }

  void _clearSearch() {
    HapticFeedback.lightImpact();
    _debounce?.cancel();
    _searchController.clear();
    setState(() => _query = '');
  }

  void _onSelectQuest(BuildContext context, Quest quest) {
    if (widget.isPicker) {
      Navigator.of(context).pop({'quest': quest, 'category': widget.category});
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => QuestDetailPage(
            quest: quest,
            category: widget.category,
          ),
        ),
      );
    }
  }

  Map<String, List<Quest>> _filteredGroupedQuests() {
    final allInCategory = widget.repository.questsByCategory(widget.category.id);
    final q = _query.toLowerCase();

    final filtered = q.isEmpty
        ? allInCategory
        : allInCategory.where((quest) {
            return quest.title.toLowerCase().contains(q) ||
                quest.achievementLabel.toLowerCase().contains(q) ||
                quest.subcategory.toLowerCase().contains(q);
          }).toList();

    final grouped = <String, List<Quest>>{};
    for (final quest in filtered) {
      final key = quest.subcategory.isNotEmpty ? quest.subcategory : 'General';
      grouped.putIfAbsent(key, () => []).add(quest);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final categoryTitle = widget.category.name.replaceAll('\n', ' ');
    final entries = _filteredGroupedQuests().entries.toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          categoryTitle,
          style: AppTextStyles.sectionTitle,
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimens.pagePadding,
                  8,
                  AppDimens.pagePadding,
                  12,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.section,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: TextField(
                    key: const Key('category_quest_search_field'),
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.textSecondary,
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              tooltip: 'Hapus pencarian',
                              onPressed: _clearSearch,
                              icon: const Icon(
                                Icons.close_rounded,
                                color: AppColors.textSecondary,
                                size: 20,
                              ),
                            )
                          : null,
                      hintText: 'Cari quest di $categoryTitle...',
                      hintStyle: TextStyle(
                        color: AppColors.textSecondary.withValues(alpha: 0.6),
                        fontSize: 14.5,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: entries.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppDimens.pagePadding),
                          child: _query.isNotEmpty
                              ? EmptyStateView(
                                  icon: Icons.search_off_rounded,
                                  title: 'Quest tidak ditemukan',
                                  subtitle:
                                      'Tidak ada quest yang cocok di kategori $categoryTitle.',
                                  actionLabel: 'Reset Pencarian',
                                  onAction: _clearSearch,
                                )
                              : const Text(
                                  'No quests in this category yet',
                                  style: AppTextStyles.groupDescription,
                                ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(
                          AppDimens.pagePadding,
                          4,
                          AppDimens.pagePadding,
                          AppDimens.pagePadding,
                        ),
                        itemCount: entries.length,
                        itemBuilder: (context, groupIndex) {
                          final entry = entries[groupIndex];
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: groupIndex < entries.length - 1 ? 22 : 8,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Text(
                                    entry.key,
                                    style: AppTextStyles.monthHeading.copyWith(
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                for (var i = 0; i < entry.value.length; i++) ...[
                                  if (i > 0)
                                    const SizedBox(height: AppDimens.itemGap),
                                  QuestCard(
                                    quest: entry.value[i],
                                    category: widget.category,
                                    onTap: () =>
                                        _onSelectQuest(context, entry.value[i]),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
