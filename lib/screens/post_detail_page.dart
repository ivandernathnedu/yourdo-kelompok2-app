import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/seed_pandoer_data.dart';
import '../models/post_interaction.dart';
import '../models/profile_post.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/post_interaction_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/post_header.dart';
import '../widgets/post_media_grid.dart';
import '../widgets/profile_avatar.dart';
import 'user_profile_page.dart';

class PostDetailPage extends StatefulWidget {
  const PostDetailPage({
    super.key,
    required this.post,
    this.initialTabIndex = 0,
  });

  final ProfilePost post;
  final int initialTabIndex;

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  final TextEditingController _commentController = TextEditingController();
  late int _activeTab;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTabIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        PostInteractionService.syncPostFromFirestore(widget.post.id);
      }
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final user = AuthService.profileNotifier.value;
    if (user.id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login untuk berkomentar')),
      );
      return;
    }

    HapticFeedback.lightImpact();
    await PostInteractionService.addComment(
      postId: widget.post.id,
      user: user,
      text: text,
    );
    _commentController.clear();
  }

  void _openUserProfile(String userId, String displayName, String username, String? photoUrl) {
    final profile = UserProfile(
      id: userId,
      displayName: displayName,
      username: username,
      bio: '',
      followers: 0,
      following: 0,
      questsTaken: 0,
      photoUrl: photoUrl,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => UserProfilePage(
          profile: profile,
          posts: SeedPandoerData.postsForUser(userId),
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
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
        title: const Text('Detail Post', style: AppTextStyles.sectionTitle),
      ),
      body: ValueListenableBuilder<int>(
        valueListenable: PostInteractionService.revisionNotifier,
        builder: (context, _, _) {
          final currentUser = AuthService.profileNotifier.value;
          final likes = PostInteractionService.likesForPost(widget.post.id);
          final comments =
              PostInteractionService.commentsForPost(widget.post.id);
          final isLiked =
              PostInteractionService.isLikedBy(widget.post.id, currentUser.id);

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppDimens.pagePadding),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PostHeader(post: widget.post),
                          const SizedBox(height: 10),
                          Text(
                            widget.post.caption,
                            style: AppTextStyles.postCaption,
                          ),
                          if (widget.post.mediaUrls.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            PostMediaGrid(mediaUrls: widget.post.mediaUrls),
                          ],
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              InkWell(
                                onTap: () async {
                                  if (currentUser.id.isEmpty) return;
                                  HapticFeedback.lightImpact();
                                  await PostInteractionService.toggleLike(
                                    postId: widget.post.id,
                                    user: currentUser,
                                  );
                                },
                                borderRadius: BorderRadius.circular(20),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 6,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        isLiked
                                            ? Icons.favorite_rounded
                                            : Icons.favorite_border_rounded,
                                        size: 20,
                                        color: isLiked
                                            ? const Color(0xFFFF5A7A)
                                            : AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${likes.length} Likes',
                                        style: AppTextStyles.postStat,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    size: 18,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${comments.length} Komentar',
                                    style: AppTextStyles.postStat,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.divider,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _TabChip(
                                  label: 'Komentar (${comments.length})',
                                  selected: _activeTab == 0,
                                  onTap: () => setState(() => _activeTab = 0),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _TabChip(
                                  label: 'Likes (${likes.length})',
                                  selected: _activeTab == 1,
                                  onTap: () => setState(() => _activeTab = 1),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (_activeTab == 0)
                            _buildCommentsList(comments)
                          else
                            _buildLikesList(likes),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_activeTab == 0)
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                    decoration: const BoxDecoration(
                      color: AppColors.section,
                      border: Border(
                        top: BorderSide(color: AppColors.divider),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const Key('comment_input_field'),
                            controller: _commentController,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _submitComment(),
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 14,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Tulis komentar...',
                              hintStyle: TextStyle(
                                color: AppColors.textSecondary
                                    .withValues(alpha: 0.65),
                              ),
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                        IconButton(
                          key: const Key('send_comment_button'),
                          tooltip: 'Kirim komentar',
                          onPressed: _submitComment,
                          icon: const Icon(
                            Icons.send_rounded,
                            color: AppColors.randomizeGlow,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCommentsList(List<PostComment> comments) {
    if (comments.isEmpty) {
      return const EmptyStateView(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'Belum ada komentar',
        subtitle: 'Jadilah yang pertama berkomentar di postingan ini.',
      );
    }

    return Column(
      children: [
        for (final c in comments)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.section,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => _openUserProfile(
                    c.userId,
                    c.displayName,
                    c.username,
                    c.photoUrl,
                  ),
                  child: ProfileAvatar(size: 36, photoUrl: c.photoUrl),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              c.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.postName.copyWith(
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            c.username,
                            style: AppTextStyles.profileUsername.copyWith(
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(c.text, style: AppTextStyles.postCaption),
                      const SizedBox(height: 4),
                      Text(
                        _formatTimestamp(c.createdAt),
                        style: AppTextStyles.profileListSubtitle.copyWith(
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildLikesList(List<PostLike> likes) {
    if (likes.isEmpty) {
      return const EmptyStateView(
        icon: Icons.favorite_border_rounded,
        title: 'Belum ada likes',
        subtitle: 'Belum ada pengguna yang menyukai postingan ini.',
      );
    }

    return Column(
      children: [
        for (final like in likes)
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
                onTap: () => _openUserProfile(
                  like.userId,
                  like.displayName,
                  like.username,
                  like.photoUrl,
                ),
                leading: ProfileAvatar(size: 40, photoUrl: like.photoUrl),
                title: Text(
                  like.displayName,
                  style: AppTextStyles.postName.copyWith(fontSize: 14),
                ),
                subtitle: Text(
                  like.username,
                  style: AppTextStyles.profileUsername,
                ),
                trailing: const Icon(
                  Icons.favorite_rounded,
                  color: Color(0xFFFF5A7A),
                  size: 18,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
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
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.mediaEntertainment : AppColors.divider,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
