import 'package:flutter/material.dart';

import '../models/post_interaction.dart';
import '../models/profile_post.dart';
import '../services/post_interaction_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/profile_avatar.dart';
import 'post_detail_page.dart';

enum _ActivityFilter { all, likes, comments }

class _ActivityItem {
  const _ActivityItem({
    required this.post,
    required this.timestamp,
    this.like,
    this.comment,
  });

  final ProfilePost post;
  final DateTime timestamp;
  final PostLike? like;
  final PostComment? comment;

  bool get isLike => like != null;
}

class ActivityPage extends StatefulWidget {
  const ActivityPage({
    super.key,
    required this.ownerPosts,
  });

  final List<ProfilePost> ownerPosts;

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage> {
  _ActivityFilter _filter = _ActivityFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final post in widget.ownerPosts) {
        PostInteractionService.syncPostFromFirestore(post.id);
      }
    });
  }

  String _formatDate(DateTime dt) {
    if (dt.millisecondsSinceEpoch == 0) return '';
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/${dt.year} $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Aktivitas & Engagement', style: AppTextStyles.sectionTitle),
      ),
      body: ValueListenableBuilder<int>(
        valueListenable: PostInteractionService.revisionNotifier,
        builder: (context, _, _) {
          final items = <_ActivityItem>[];
          int totalLikes = 0;
          int totalComments = 0;

          for (final post in widget.ownerPosts) {
            final likes = PostInteractionService.likesForPost(post.id);
            final comments = PostInteractionService.commentsForPost(post.id);
            totalLikes += likes.length;
            totalComments += comments.length;

            for (final l in likes) {
              items.add(
                _ActivityItem(post: post, timestamp: l.likedAt, like: l),
              );
            }
            for (final c in comments) {
              items.add(
                _ActivityItem(post: post, timestamp: c.createdAt, comment: c),
              );
            }
          }

          items.sort((a, b) => b.timestamp.compareTo(a.timestamp));

          final filtered = items.where((item) {
            switch (_filter) {
              case _ActivityFilter.all:
                return true;
              case _ActivityFilter.likes:
                return item.isLike;
              case _ActivityFilter.comments:
                return !item.isLike;
            }
          }).toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimens.pagePadding),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Ringkasan Engagement Pemilik Profil
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.section,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _MetricTile(
                              label: 'Post',
                              value: widget.ownerPosts.length,
                              icon: Icons.photo_library_outlined,
                              color: AppColors.mediaEntertainment,
                            ),
                          ),
                          Expanded(
                            child: _MetricTile(
                              label: 'Total Likes',
                              value: totalLikes,
                              icon: Icons.favorite_rounded,
                              color: const Color(0xFFFF5A7A),
                            ),
                          ),
                          Expanded(
                            child: _MetricTile(
                              label: 'Komentar',
                              value: totalComments,
                              icon: Icons.chat_bubble_rounded,
                              color: AppColors.learningDiscovery,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _FilterButton(
                            label: 'Semua (${items.length})',
                            selected: _filter == _ActivityFilter.all,
                            onTap: () =>
                                setState(() => _filter = _ActivityFilter.all),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _FilterButton(
                            label: 'Likes ($totalLikes)',
                            selected: _filter == _ActivityFilter.likes,
                            onTap: () =>
                                setState(() => _filter = _ActivityFilter.likes),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _FilterButton(
                            label: 'Komentar ($totalComments)',
                            selected: _filter == _ActivityFilter.comments,
                            onTap: () => setState(
                              () => _filter = _ActivityFilter.comments,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (filtered.isEmpty)
                      const EmptyStateView(
                        icon: Icons.notifications_none_rounded,
                        title: 'Belum ada interaksi',
                        subtitle:
                            'Likes dan komentar nyata pada postinganmu akan muncul di sini.',
                      )
                    else
                      for (final item in filtered)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Material(
                            color: AppColors.section,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(color: AppColors.divider),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => PostDetailPage(
                                      post: item.post,
                                      initialTabIndex: item.isLike ? 1 : 0,
                                    ),
                                  ),
                                );
                              },
                              leading: ProfileAvatar(
                                size: 40,
                                photoUrl: item.isLike
                                    ? item.like!.photoUrl
                                    : item.comment!.photoUrl,
                              ),
                              title: Text(
                                item.isLike
                                    ? '${item.like!.displayName} menyukai postinganmu'
                                    : '${item.comment!.displayName} berkomentar',
                                style: AppTextStyles.postName.copyWith(
                                  fontSize: 13.5,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (!item.isLike) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      '"${item.comment!.text}"',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.postCaption.copyWith(
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 3),
                                  Text(
                                    '${item.post.activityTitle} • ${_formatDate(item.timestamp)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.profileListSubtitle
                                        .copyWith(fontSize: 11.5),
                                  ),
                                ],
                              ),
                              trailing: Icon(
                                item.isLike
                                    ? Icons.favorite_rounded
                                    : Icons.chat_bubble_rounded,
                                size: 18,
                                color: item.isLike
                                    ? const Color(0xFFFF5A7A)
                                    : AppColors.learningDiscovery,
                              ),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(height: 6),
        Text(
          '$value',
          style: AppTextStyles.sectionTitle.copyWith(fontSize: 18),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTextStyles.profileListSubtitle.copyWith(fontSize: 11.5),
        ),
      ],
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.mediaEntertainment : AppColors.section,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.mediaEntertainment : AppColors.divider,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
