import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/quest_repository.dart';
import '../data/seed_pandoer_data.dart';
import '../models/profile_journey.dart';
import '../models/profile_post.dart';
import '../models/profile_tab.dart';
import '../models/user_profile.dart';
import '../screens/activity_page.dart';
import '../screens/profile_quest_detail_page.dart';
import '../services/auth_service.dart';
import '../services/post_interaction_service.dart';
import '../services/post_service.dart';
import '../services/quest_history_service.dart';
import '../services/quest_randomizer.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../widgets/achievement_section.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/edit_profile_dialog.dart';
import '../widgets/journey_list.dart';
import '../widgets/post_list.dart';
import '../widgets/post_skeleton.dart';
import '../widgets/profile_description.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_tab_bar.dart';
import '../widgets/quest_list.dart';
import '../widgets/quest_statistics_card.dart';
import 'create_post_dialog.dart';
import 'login_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    this.repository,
    this.randomizer,
    this.authService,
    this.loadTrigger = 0,
    this.onExploreQuests,
  });

  final QuestRepository? repository;
  final QuestRandomizer? randomizer;
  final AuthService? authService;
  final int loadTrigger;
  final VoidCallback? onExploreQuests;

  static const Duration skeletonDuration = Duration(milliseconds: 400);

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  ProfileContentTab _activeTab = ProfileContentTab.posts;
  final List<ProfileJourney> _journeys = [];
  late final PostService _postService;
  Timer? _postsLoadingTimer;
  bool _isPostsLoading = true;
  String? _selectedMonthKey;
  RecapSortMode _recapSortMode = RecapSortMode.top;

  @override
  void initState() {
    super.initState();
    _postService = PostService();
    _startPostsSkeletonTimer();
  }

  @override
  void didUpdateWidget(covariant ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loadTrigger != widget.loadTrigger) {
      _startPostsSkeletonTimer();
    }
  }

  void _startPostsSkeletonTimer() {
    _postsLoadingTimer?.cancel();
    _isPostsLoading = true;
    _postsLoadingTimer = Timer(ProfilePage.skeletonDuration, () {
      if (!mounted) return;
      setState(() => _isPostsLoading = false);
    });
  }

  Future<void> _onRefresh() async {
    HapticFeedback.lightImpact();
    AuthService.refreshProfile();
    PostInteractionService.syncAllFromFirestore();
    _startPostsSkeletonTimer();
    await Future<void>.delayed(ProfilePage.skeletonDuration);
  }

  @override
  void dispose() {
    _postsLoadingTimer?.cancel();
    super.dispose();
  }

  Future<void> _logout() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Keluar dari akun?',
      message: 'Kamu bisa masuk kembali kapan saja dengan akun yang sama.',
      confirmLabel: 'Keluar',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    final authService = widget.authService ?? AuthService();
    await authService.logout();
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => LoginPage(
          repository: widget.repository ?? const QuestRepository(),
          randomizer: widget.randomizer ?? QuestRandomizer(),
          authService: authService,
        ),
      ),
      (_) => false,
    );
  }

  ProfilePost _withUpdatedAuthor(ProfilePost post, UserProfile profile) {
    return ProfilePost(
      id: post.id,
      userId: post.userId,
      displayName: AuthService.customDisplayName ?? profile.displayName,
      username: profile.username,
      photoUrl: profile.photoUrl ?? post.photoUrl,
      categoryLabel: post.categoryLabel,
      categoryColor: post.categoryColor,
      categoryIcon: post.categoryIcon,
      activityTitle: post.activityTitle,
      date: post.date,
      caption: post.caption,
      mediaUrls: post.mediaUrls,
      stats: post.stats,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<UserProfile>(
      valueListenable: AuthService.profileNotifier,
      builder: (context, profile, _) {
        return ValueListenableBuilder<int>(
          valueListenable: QuestHistoryService.revisionNotifier,
          builder: (context, _, _) {
            final questsTakenCount =
                QuestHistoryService.countForUser(profile.id);
            final availableMonths =
                QuestHistoryService.availableMonthsForUser(profile.id);
            final activeMonthKey =
                availableMonths.any((m) => m.key == _selectedMonthKey)
                    ? _selectedMonthKey
                    : (availableMonths.isNotEmpty
                        ? availableMonths.first.key
                        : null);
            final achievementGroups = QuestHistoryService.monthlyRecapForUser(
              profile.id,
              monthKey: activeMonthKey,
              sortMode: _recapSortMode,
            );

            return RefreshIndicator(
              onRefresh: _onRefresh,
              color: AppColors.randomizeGlow,
              backgroundColor: AppColors.section,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SafeArea(
                  bottom: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Padding(
                        padding: const EdgeInsets.only(
                          bottom:
                              AppDimens.navHeight + AppDimens.navBottomInset + 32,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppDimens.pagePadding,
                                16,
                                AppDimens.pagePadding,
                                0,
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      ValueListenableBuilder<int>(
                                        valueListenable: PostInteractionService
                                            .revisionNotifier,
                                        builder: (context, _, _) {
                                          final ownerPosts = [
                                            ...PostService.localPostsForUser(
                                              profile.id,
                                            ),
                                            ...SeedPandoerData.postsForUser(
                                              profile.id,
                                            ),
                                          ];
                                          int totalEngagement = 0;
                                          for (final p in ownerPosts) {
                                            totalEngagement +=
                                                PostInteractionService
                                                        .likeCount(p.id) +
                                                    PostInteractionService
                                                        .commentCount(p.id);
                                          }
                                          return Semantics(
                                            button: true,
                                            label: 'Aktivitas dan engagement',
                                            child: TextButton.icon(
                                              key: const Key(
                                                'profile_activity_button',
                                              ),
                                              onPressed: () {
                                                Navigator.of(context).push(
                                                  MaterialPageRoute<void>(
                                                    builder: (_) =>
                                                        ActivityPage(
                                                      ownerPosts: ownerPosts,
                                                    ),
                                                  ),
                                                );
                                              },
                                              icon: const Icon(
                                                Icons.notifications_none_rounded,
                                                size: 19,
                                                color: AppColors.textSecondary,
                                              ),
                                              label: Text(
                                                totalEngagement > 0
                                                    ? 'Aktivitas ($totalEngagement)'
                                                    : 'Aktivitas',
                                                style: const TextStyle(
                                                  color:
                                                      AppColors.textSecondary,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                      Semantics(
                                        button: true,
                                        label: 'Keluar dari akun',
                                        child: TextButton.icon(
                                          onPressed: _logout,
                                          icon: const Icon(
                                            Icons.logout_rounded,
                                            size: 18,
                                            color: AppColors.textSecondary,
                                          ),
                                          label: const Text(
                                            'Logout',
                                            style: TextStyle(
                                              color: AppColors.textSecondary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  ProfileHeader(
                                    profile: profile,
                                    onEditProfile: () => EditProfileDialog.show(
                                      context,
                                      authService: widget.authService,
                                    ),
                                  ),
                                  if (profile.bio.trim().isNotEmpty) ...[
                                    const SizedBox(height: 20),
                                    ProfileDescription(text: profile.bio),
                                  ],
                                  const SizedBox(height: 20),
                                  QuestStatisticsCard(
                                    questsTaken: questsTakenCount,
                                  ),
                                  const SizedBox(height: 24),
                                  AchievementSection(
                                    groups: achievementGroups,
                                    availableMonths: availableMonths,
                                    selectedMonthKey: activeMonthKey,
                                    onMonthChanged: (value) {
                                      setState(() => _selectedMonthKey = value);
                                    },
                                    sortMode: _recapSortMode,
                                    onSortChanged: (mode) {
                                      setState(() => _recapSortMode = mode);
                                    },
                                    emptyMessage:
                                        'Belum ada quest yang diambil. Ambil quest untuk melihat rekap badge bulananmu!',
                                    emptyActionLabel:
                                        widget.onExploreQuests != null
                                            ? 'Jelajahi Quest'
                                            : null,
                                    onEmptyAction: widget.onExploreQuests,
                                  ),
                                  const SizedBox(height: 20),
                                ],
                              ),
                            ),
                            ProfileTabBar(
                              activeTab: _activeTab,
                              onChanged: (tab) {
                                setState(() {
                                  _activeTab = tab;
                                  if (tab == ProfileContentTab.posts) {
                                    _startPostsSkeletonTimer();
                                  }
                                });
                              },
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppDimens.pagePadding,
                                16,
                                AppDimens.pagePadding,
                                0,
                              ),
                              child: _tabContent(profile),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _tabContent(UserProfile profile) {
    switch (_activeTab) {
      case ProfileContentTab.posts:
        if (_isPostsLoading) {
          return const PostSkeletonList();
        }
        return ValueListenableBuilder<int>(
          valueListenable: PostService.revisionNotifier,
          builder: (context, _, _) {
            return StreamBuilder<List<ProfilePost>>(
              stream: _postService.streamPosts(),
              builder: (context, snapshot) {
                final streamPosts = (snapshot.data ??
                        PostService.localPostsForUser(profile.id))
                    .where((post) => post.userId == profile.id)
                    .map((post) => _withUpdatedAuthor(post, profile))
                    .toList();
                final seededPosts = SeedPandoerData.postsForUser(profile.id)
                    .map((post) => _withUpdatedAuthor(post, profile))
                    .toList();
                final seenIds = <String>{for (final p in streamPosts) p.id};
                final combined = [
                  ...streamPosts,
                  for (final p in seededPosts)
                    if (!seenIds.contains(p.id)) p,
                ];
                return PostList(
                  posts: combined,
                  onCreatePost: () => CreatePostDialog.show(context),
                );
              },
            );
          },
        );
      case ProfileContentTab.quests:
        final userQuests =
            QuestHistoryService.profileQuestEntriesForUser(profile.id);
        return QuestList(
          quests: userQuests,
          onTap: (quest) {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProfileQuestDetailPage(
                  userId: profile.id,
                  questEntry: quest,
                ),
              ),
            );
          },
        );
      case ProfileContentTab.journeys:
        return JourneyList(
          journeys: _journeys,
          onRemove: (journey) {
            setState(
              () => _journeys.removeWhere((item) => item.id == journey.id),
            );
          },
        );
    }
  }
}
