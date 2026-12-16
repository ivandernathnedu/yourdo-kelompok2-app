import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/profile_post.dart';
import '../screens/post_detail_page.dart';
import '../services/auth_service.dart';
import '../services/post_interaction_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class PostStatistics extends StatelessWidget {
  const PostStatistics({
    super.key,
    required this.stats,
    this.post,
  });

  final List<PostStat> stats;
  final ProfilePost? post;

  @override
  Widget build(BuildContext context) {
    final targetPost = post;
    if (targetPost == null) {
      if (stats.isEmpty) return const SizedBox.shrink();
      return Row(
        children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0) const SizedBox(width: 18),
            _StatPill(
              icon: stats[i].icon,
              value: stats[i].value,
            ),
          ],
        ],
      );
    }

    return ValueListenableBuilder<int>(
      valueListenable: PostInteractionService.revisionNotifier,
      builder: (context, _, _) {
        final currentUser = AuthService.profileNotifier.value;
        final isLiked =
            PostInteractionService.isLikedBy(targetPost.id, currentUser.id);
        final likesCount = PostInteractionService.likeCount(targetPost.id);
        final commentsCount =
            PostInteractionService.commentCount(targetPost.id);

        return Row(
          children: [
            _StatPill(
              icon: isLiked
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              value: likesCount,
              isHighlighted: isLiked,
              semanticsLabel:
                  isLiked ? 'Batal sukai postingan' : 'Sukai postingan',
              onIconTap: () async {
                if (currentUser.id.isEmpty) return;
                HapticFeedback.lightImpact();
                await PostInteractionService.toggleLike(
                  postId: targetPost.id,
                  user: currentUser,
                );
              },
              onCountTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PostDetailPage(
                      post: targetPost,
                      initialTabIndex: 1,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(width: 18),
            _StatPill(
              icon: Icons.chat_bubble_outline_rounded,
              value: commentsCount,
              semanticsLabel: 'Lihat dan tulis komentar',
              onIconTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PostDetailPage(
                      post: targetPost,
                      initialTabIndex: 0,
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.value,
    this.isHighlighted = false,
    this.semanticsLabel,
    this.onIconTap,
    this.onCountTap,
  });

  final IconData? icon;
  final int value;
  final bool isHighlighted;
  final String? semanticsLabel;
  final VoidCallback? onIconTap;
  final VoidCallback? onCountTap;

  @override
  Widget build(BuildContext context) {
    final activeColor = const Color(0xFFFF5A7A);
    final iconColor = isHighlighted ? activeColor : AppColors.textSecondary;

    final iconWidget = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isHighlighted ? const Color(0x33FF5A7A) : AppColors.questButton,
      ),
      alignment: Alignment.center,
      child: icon == null ? null : Icon(icon, size: 14, color: iconColor),
    );

    final countWidget = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Text(
        '$value',
        style: AppTextStyles.postStat.copyWith(
          color: isHighlighted ? activeColor : null,
        ),
      ),
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: onIconTap != null,
          label: semanticsLabel,
          child: InkWell(
            onTap: onIconTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: iconWidget,
            ),
          ),
        ),
        const SizedBox(width: 4),
        InkWell(
          onTap: onCountTap ?? onIconTap,
          borderRadius: BorderRadius.circular(10),
          child: countWidget,
        ),
      ],
    );
  }
}
