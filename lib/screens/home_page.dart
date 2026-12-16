import 'dart:async';

import 'package:flutter/material.dart';

import '../data/mock_home_data.dart';
import '../data/seed_pandoer_data.dart';
import '../models/profile_post.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/post_interaction_service.dart';
import '../services/post_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/post_card.dart';
import '../widgets/post_skeleton.dart';
import 'search_users_page.dart';
import 'user_profile_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.loadTrigger = 0,
  });

  final int loadTrigger;

  static const Duration skeletonDuration = Duration(milliseconds: 400);
  static const Duration loadMoreDelay = Duration(milliseconds: 400);
  static const int initialBatchSize = 10;
  static const int loadMoreBatchSize = 5;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const List<UserProfile> _dummyAuthors = MockHomeData.users;

  static const List<({String label, Color color, IconData icon})>
      _dummyCategories = [
    (
      label: 'Body Builder',
      color: AppColors.healthFitness,
      icon: Icons.fitness_center_rounded,
    ),
    (
      label: 'Filmmaker',
      color: AppColors.artsCreativity,
      icon: Icons.videocam_rounded,
    ),
    (
      label: 'Indie Explorer',
      color: AppColors.mediaEntertainment,
      icon: Icons.sports_esports_rounded,
    ),
    (
      label: 'Hiker',
      color: AppColors.outdoorsAdventure,
      icon: Icons.terrain_rounded,
    ),
    (
      label: 'Runner',
      color: AppColors.healthFitness,
      icon: Icons.directions_run_rounded,
    ),
  ];

  static const List<String> _dummyTitles = [
    'Clocked in. Lifted heavy.',
    'We came to film one video. We left with 47 bloopers.',
    'Why did nobody tell me about this game?',
    'The 4AM start was a personal attack.',
    'Not breaking any records, but we walk breaks this time.',
  ];

  static const List<String> _dummyCaptions = [
    "Almost talked myself out of going today. Glad I didn't. Nothing crazy, just showing up and getting the work done. See you at the next session.",
    'Nobody can take anything seriously for more than 5 seconds. The actual video took 20 minutes, but the behind-the-scenes footage? Oscar-worthy.',
    "Wasn't expecting a rustic harvest. Four hours later, I'm emotionally attached to fictional plants. Indie games are dangerous.",
    'But then the sun came up over the last ridge, and suddenly the early start made sense. Already looking for the next hike.',
    "Six months ago I couldn't even finish 2K. Small wins count. Legs are officially filing a complaint.",
  ];

  final ScrollController _scrollController = ScrollController();
  final PostService _postService = PostService();
  final List<ProfilePost> _posts = [];

  Timer? _loadingTimer;
  Timer? _loadMoreTimer;
  bool _isLoading = true;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _posts.addAll(_generateDummyPosts(0, HomePage.initialBatchSize));
    _scrollController.addListener(_onScroll);
    _startSkeletonTimer();
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loadTrigger != widget.loadTrigger) {
      _startSkeletonTimer();
    }
  }

  void _startSkeletonTimer() {
    _loadingTimer?.cancel();
    _isLoading = true;
    _loadingTimer = Timer(HomePage.skeletonDuration, () {
      if (!mounted) return;
      setState(() => _isLoading = false);
    });
  }

  void _onScroll() {
    if (_isLoading || _isLoadingMore) return;
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      _loadMorePosts();
    }
  }

  void _loadMorePosts() {
    if (_isLoadingMore) return;

    setState(() => _isLoadingMore = true);
    _loadMoreTimer?.cancel();
    _loadMoreTimer = Timer(HomePage.loadMoreDelay, () {
      if (!mounted) return;
      final nextBatch = _generateDummyPosts(
        _posts.length,
        HomePage.loadMoreBatchSize,
      );
      setState(() {
        _posts.addAll(nextBatch);
        _isLoadingMore = false;
      });
    });
  }

  List<ProfilePost> _generateDummyPosts(int startIndex, int count) {
    return List<ProfilePost>.generate(count, (offset) {
      final index = startIndex + offset;
      final author = _dummyAuthors[index % _dummyAuthors.length];
      final category = _dummyCategories[index % _dummyCategories.length];
      final title = _dummyTitles[index % _dummyTitles.length];
      final baseCaption = _dummyCaptions[index % _dummyCaptions.length];
      final hoursAgo = (index % 23) + 1;

      return ProfilePost(
        id: 'dummy_post_$index',
        userId: author.id,
        displayName: author.displayName,
        username: author.username,
        photoUrl: author.photoUrl,
        categoryLabel: category.label,
        categoryColor: category.color,
        categoryIcon: category.icon,
        activityTitle: '$title (#${index + 1})',
        date: '$hoursAgo jam lalu',
        caption: baseCaption,
        mediaUrls: ['https://picsum.photos/seed/post$index/600/400'],
        stats: [
          PostStat(
            value: 15 + ((index * 7) % 90),
            icon: Icons.favorite_border_rounded,
          ),
          PostStat(
            value: 3 + ((index * 3) % 25),
            icon: Icons.chat_bubble_outline_rounded,
          ),
          PostStat(
            value: 1 + (index % 12),
            icon: Icons.share_outlined,
          ),
        ],
      );
    });
  }

  void _openProfile(
    BuildContext context,
    ProfilePost post,
    List<ProfilePost> allVisiblePosts,
  ) {
    final userPosts =
        allVisiblePosts.where((p) => p.userId == post.userId).toList();
    final isMockUser = MockHomeData.users.any((u) => u.id == post.userId);
    final isPandoer = post.userId == SeedPandoerData.userId;
    final initialProfile = isPandoer
        ? AuthService.userToProfile(SeedPandoerData.localUser)
        : isMockUser
            ? MockHomeData.userById(post.userId)
            : UserProfile(
                id: post.userId,
                displayName: post.displayName,
                username: post.username,
                bio: '',
                followers: 0,
                following: 0,
                questsTaken: 0,
                photoUrl: post.photoUrl,
              );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => UserProfilePage(
          profile: initialProfile,
          posts: isPandoer
              ? SeedPandoerData.posts
              : (userPosts.isNotEmpty
                  ? userPosts
                  : MockHomeData.postsForUser(post.userId)),
        ),
      ),
    );
  }

  void _openUserSearch(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const SearchUsersPage(),
      ),
    );
  }

  @override
  void dispose() {
    _loadingTimer?.cancel();
    _loadMoreTimer?.cancel();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    _startSkeletonTimer();
    PostInteractionService.syncAllFromFirestore();
    await Future<void>.delayed(HomePage.skeletonDuration);
    if (!mounted) return;
    setState(() {
      _posts
        ..clear()
        ..addAll(_generateDummyPosts(0, HomePage.initialBatchSize));
    });
  }

  @override
  Widget build(BuildContext context) {
    const contentPadding = EdgeInsets.fromLTRB(
      AppDimens.pagePadding,
      16,
      AppDimens.pagePadding,
      AppDimens.navHeight + AppDimens.navBottomInset + 32,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimens.pagePadding,
                    12,
                    AppDimens.pagePadding,
                    4,
                  ),
                  child: Row(
                    children: [
                      Text(
                        'YourDo',
                        style: AppTextStyles.sectionTitle.copyWith(
                          fontSize: 20,
                        ),
                      ),
                      const Spacer(),
                      Semantics(
                        button: true,
                        label: 'Cari pengguna',
                        child: IconButton(
                          key: const Key('home_search_users_button'),
                          tooltip: 'Cari pengguna',
                          onPressed: () => _openUserSearch(context),
                          icon: const Icon(
                            Icons.search_rounded,
                            color: AppColors.textPrimary,
                            size: 26,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _isLoading
                      ? const SingleChildScrollView(
                          padding: contentPadding,
                          child: PostSkeletonList(),
                        )
                      : StreamBuilder<List<ProfilePost>>(
                          stream: _postService.streamAllPosts(),
                          builder: (context, snapshot) {
                            final livePosts = snapshot.data ?? const [];
                            final allPosts = [
                              ...livePosts,
                              ...SeedPandoerData.posts,
                              ..._posts,
                            ];

                            return RefreshIndicator(
                              onRefresh: _onRefresh,
                              color: AppColors.randomizeGlow,
                              backgroundColor: AppColors.section,
                              child: ListView.builder(
                                controller: _scrollController,
                                padding: contentPadding,
                                itemCount:
                                    allPosts.length + (_isLoadingMore ? 1 : 0),
                                itemBuilder: (context, index) {
                                  if (index >= allPosts.length) {
                                    return const Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 20),
                                      child: Center(
                                        child: SizedBox(
                                          width: 26,
                                          height: 26,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: AppColors.questButton,
                                          ),
                                        ),
                                      ),
                                    );
                                  }

                                  final post = allPosts[index];
                                  final isLastItem =
                                      index == allPosts.length - 1 &&
                                          !_isLoadingMore;

                                  return PostCard(
                                    post: post,
                                    showDivider: !isLastItem,
                                    onProfileTap: () =>
                                        _openProfile(context, post, allPosts),
                                  );
                                },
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
    );
  }
}
