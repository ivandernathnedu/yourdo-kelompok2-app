import 'package:flutter/material.dart';

import '../models/profile_post.dart';
import '../models/profile_quest_entry.dart';
import '../models/profile_tab.dart';
import '../models/taken_quest_record.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/post_service.dart';
import '../services/quest_history_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/achievement_section.dart';
import '../widgets/journey_list.dart';
import '../widgets/post_list.dart';
import '../widgets/profile_description.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_tab_bar.dart';
import '../widgets/quest_list.dart';
import '../widgets/quest_statistics_card.dart';
import 'profile_quest_detail_page.dart';

class UserProfilePage extends StatefulWidget {
  const UserProfilePage({
    super.key,
    required this.profile,
    required this.posts,
  });

  final UserProfile profile;
  final List<ProfilePost> posts;

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  late UserProfile _profile;
  late final PostService _postService;
  ProfileContentTab _activeTab = ProfileContentTab.posts;
  List<TakenQuestRecord> _records = const [];
  String? _selectedMonthKey;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
    _postService = PostService();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadLiveUserData();
    });
  }

  Future<void> _loadLiveUserData() async {
    final userId = widget.profile.id;
    if (userId.isEmpty) return;

    final fetchedProfile = await AuthService.fetchUserProfileById(userId);
    final fetchedRecords = await QuestHistoryService.fetchRecordsForUser(userId);
    if (!mounted) return;

    setState(() {
      if (fetchedProfile != null) {
        _profile = fetchedProfile;
      }
      _records = fetchedRecords;
    });
  }

  List<ProfileQuestEntry> _questEntriesFromRecords() {
    if (_records.isEmpty) return const [];
    final byTitle = <String, List<TakenQuestRecord>>{};
    for (final r in _records) {
      byTitle.putIfAbsent(r.questTitle, () => []).add(r);
    }
    return byTitle.entries.map((entry) {
      final list = entry.value;
      final latest = list.first;
      final count = list.length;
      return ProfileQuestEntry(
        id: latest.id,
        title: entry.key,
        description: count == 1 ? '1 quest' : '$count quests',
        icon: QuestHistoryService.iconForBadge(
          latest.badgeName,
          latest.categoryId,
        ),
        iconBackgroundColor:
            QuestHistoryService.colorForCategory(latest.categoryId),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final questsTaken = _records.isNotEmpty
        ? _records.length
        : _profile.questsTaken;
    final availableMonths =
        QuestHistoryService.availableMonthsFromRecords(_records);
    final activeMonthKey =
        availableMonths.any((m) => m.key == _selectedMonthKey)
            ? _selectedMonthKey
            : (availableMonths.isNotEmpty ? availableMonths.first.key : null);
    final achievementGroups = QuestHistoryService.monthlyRecapFromRecords(
      _records,
      monthKey: activeMonthKey,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(_profile.displayName, style: AppTextStyles.sectionTitle),
      ),
      body: RefreshIndicator(
        onRefresh: _loadLiveUserData,
        color: AppColors.randomizeGlow,
        backgroundColor: AppColors.section,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppDimens.pagePadding,
                          8,
                          AppDimens.pagePadding,
                          0,
                        ),
                        child: Column(
                          children: [
                            ProfileHeader(profile: _profile),
                            if (_profile.bio.trim().isNotEmpty) ...[
                              const SizedBox(height: 20),
                              ProfileDescription(text: _profile.bio),
                            ],
                            const SizedBox(height: 20),
                            QuestStatisticsCard(questsTaken: questsTaken),
                            if (achievementGroups.isNotEmpty) ...[
                              const SizedBox(height: 24),
                              AchievementSection(
                                groups: achievementGroups,
                                availableMonths: availableMonths,
                                selectedMonthKey: activeMonthKey,
                                onMonthChanged: (value) {
                                  setState(() => _selectedMonthKey = value);
                                },
                              ),
                            ],
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                      ProfileTabBar(
                        activeTab: _activeTab,
                        onChanged: (tab) => setState(() => _activeTab = tab),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppDimens.pagePadding,
                          16,
                          AppDimens.pagePadding,
                          0,
                        ),
                        child: _tabContent(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabContent() {
    switch (_activeTab) {
      case ProfileContentTab.posts:
        return StreamBuilder<List<ProfilePost>>(
          stream: _postService.streamPostsByUser(_profile.id),
          builder: (context, snapshot) {
            final livePosts = snapshot.data ?? const [];
            final seenIds = <String>{for (final p in livePosts) p.id};
            final combined = [
              ...livePosts,
              for (final p in widget.posts)
                if (!seenIds.contains(p.id)) p,
            ];
            return PostList(posts: combined);
          },
        );
      case ProfileContentTab.quests:
        final quests = _questEntriesFromRecords();
        return QuestList(
          quests: quests,
          onTap: (quest) {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProfileQuestDetailPage(
                  userId: _profile.id,
                  questEntry: quest,
                ),
              ),
            );
          },
        );
      case ProfileContentTab.journeys:
        return JourneyList(
          journeys: const [],
          onRemove: (_) {},
        );
    }
  }
}
