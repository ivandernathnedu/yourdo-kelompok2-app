import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/quest_repository.dart';
import '../models/quest.dart';
import '../models/quest_category.dart';
import '../services/app_preferences_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/glyph_icon.dart';
import '../widgets/quest_card.dart';
import 'category_quests_page.dart';
import 'quest_detail_page.dart';

class AllCategoriesPage extends StatefulWidget {
  const AllCategoriesPage({
    super.key,
    required this.repository,
    this.isPicker = false,
  });

  final QuestRepository repository;
  final bool isPicker;

  @override
  State<AllCategoriesPage> createState() => _AllCategoriesPageState();
}

class _AllCategoriesPageState extends State<AllCategoriesPage> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _searchQuery = '';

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
      setState(() => _searchQuery = value.trim());
    });
  }

  void _applySearchImmediately(String value) {
    _debounce?.cancel();
    _searchController.text = value;
    _searchController.selection = TextSelection.fromPosition(
      TextPosition(offset: value.length),
    );
    setState(() => _searchQuery = value.trim());
  }

  void _resetSearch() {
    HapticFeedback.lightImpact();
    _debounce?.cancel();
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  Future<void> _openCategory(
    BuildContext context,
    QuestCategory category,
  ) async {
    final navigator = Navigator.of(context);
    final result = await navigator.push(
      MaterialPageRoute(
        builder: (_) => CategoryQuestsPage(
          category: category,
          repository: widget.repository,
          isPicker: widget.isPicker,
        ),
      ),
    );

    if (!mounted) return;
    if (result != null) {
      navigator.pop(result);
    }
  }

  Future<void> _openQuest(BuildContext context, Quest quest) async {
    final category = widget.repository.categoryById(quest.categoryId);
    if (category == null) return;

    if (_searchQuery.isNotEmpty) {
      await AppPreferencesService.addRecentSearch(_searchQuery);
    }
    if (!context.mounted) return;

    if (widget.isPicker) {
      Navigator.of(context).pop({'quest': quest, 'category': category});
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => QuestDetailPage(quest: quest, category: category),
        ),
      );
    }
  }

  List<Quest> _searchQuests() {
    final q = _searchQuery.toLowerCase();
    return widget.repository.quests.where((quest) {
      final categoryName = widget.repository
              .categoryById(quest.categoryId)
              ?.name
              .replaceAll('\n', ' ')
              .toLowerCase() ??
          '';
      return quest.title.toLowerCase().contains(q) ||
          quest.achievementLabel.toLowerCase().contains(q) ||
          quest.subcategory.toLowerCase().contains(q) ||
          categoryName.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final allCategories = widget.repository.categories;
    final isSearching = _searchQuery.isNotEmpty;
    final matchedQuests = isSearching ? _searchQuests() : const <Quest>[];
    final recentSearches = AppPreferencesService.recentSearches;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.pagePadding,
                vertical: 12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    button: true,
                    label: 'Kembali',
                    child: Material(
                      color: AppColors.backButton,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).maybePop(),
                        child: const SizedBox(
                          width: AppDimens.backButtonSize,
                          height: AppDimens.backButtonSize,
                          child: Icon(
                            Icons.chevron_left_rounded,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.section,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: TextField(
                      key: const Key('quest_search_field'),
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      onSubmitted: (val) {
                        if (val.trim().isNotEmpty) {
                          AppPreferencesService.addRecentSearch(val.trim());
                        }
                        _applySearchImmediately(val);
                      },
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
                                onPressed: _resetSearch,
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: AppColors.textSecondary,
                                  size: 20,
                                ),
                              )
                            : null,
                        hintText: 'Cari quest, badge, atau kategori...',
                        hintStyle: TextStyle(
                          color:
                              AppColors.textSecondary.withValues(alpha: 0.6),
                          fontSize: 15,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),
                  if (!isSearching && recentSearches.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Text(
                          'Pencarian Terakhir',
                          style: AppTextStyles.groupDescription.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () async {
                            await AppPreferencesService.clearRecentSearches();
                            if (mounted) setState(() {});
                          },
                          child: const Text(
                            'Hapus',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final term in recentSearches)
                          ActionChip(
                            label: Text(term),
                            backgroundColor: AppColors.section,
                            labelStyle: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 12,
                            ),
                            side: const BorderSide(color: AppColors.divider),
                            onPressed: () => _applySearchImmediately(term),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  Expanded(
                    child: isSearching
                        ? matchedQuests.isEmpty
                            ? Center(
                                child: EmptyStateView(
                                  icon: Icons.search_off_rounded,
                                  title: 'Quest tidak ditemukan',
                                  subtitle:
                                      'Coba kata kunci lain seperti "movie", "runner", atau "designer".',
                                  actionLabel: 'Reset Pencarian',
                                  onAction: _resetSearch,
                                ),
                              )
                            : ListView.separated(
                                itemCount: matchedQuests.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: AppDimens.itemGap),
                                itemBuilder: (context, index) {
                                  final quest = matchedQuests[index];
                                  final category = widget.repository
                                      .categoryById(quest.categoryId)!;
                                  return QuestCard(
                                    quest: quest,
                                    category: category,
                                    onTap: () => _openQuest(context, quest),
                                  );
                                },
                              )
                        : ListView.separated(
                            itemCount: allCategories.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final category = allCategories[index];
                              return Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () => _openCategory(context, category),
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.section,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: AppColors.divider,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            color: category.color,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Center(
                                            child: GlyphIcon(
                                              glyph: category.glyph,
                                              color: Colors.white,
                                              size: 22,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Text(
                                            category.name.replaceAll('\n', ' '),
                                            style: AppTextStyles.sectionTitle
                                                .copyWith(
                                              fontSize: 15,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.more_horiz_rounded,
                                          color: AppColors.textSecondary,
                                          size: 22,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
