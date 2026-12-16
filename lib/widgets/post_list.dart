import 'package:flutter/material.dart';

import '../models/profile_post.dart';
import 'empty_state_view.dart';
import 'post_card.dart';

class PostList extends StatelessWidget {
  const PostList({
    super.key,
    required this.posts,
    this.onProfileTap,
    this.onDeletePost,
    this.onCreatePost,
  });

  final List<ProfilePost> posts;
  final ValueChanged<ProfilePost>? onProfileTap;
  final ValueChanged<ProfilePost>? onDeletePost;
  final VoidCallback? onCreatePost;

  @override
  Widget build(BuildContext context) {
    if (posts.isEmpty) {
      return EmptyStateView(
        icon: Icons.photo_library_outlined,
        title: 'No posts yet.',
        subtitle: 'Bagikan momen quest pertamamu agar muncul di sini.',
        actionLabel: onCreatePost != null ? 'Buat Post Pertama' : null,
        onAction: onCreatePost,
      );
    }

    return Column(
      children: [
        for (var i = 0; i < posts.length; i++)
          PostCard(
            post: posts[i],
            showDivider: i != posts.length - 1,
            onProfileTap: onProfileTap == null
                ? null
                : () => onProfileTap!(posts[i]),
            onDelete: onDeletePost == null
                ? null
                : () => onDeletePost!(posts[i]),
          ),
      ],
    );
  }
}
