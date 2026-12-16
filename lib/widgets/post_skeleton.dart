import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';

class PostSkeletonList extends StatefulWidget {
  const PostSkeletonList({
    super.key,
    this.itemCount = 2,
  });

  final int itemCount;

  @override
  State<PostSkeletonList> createState() => _PostSkeletonListState();
}

class _PostSkeletonListState extends State<PostSkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memuat daftar postingan',
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final slide = (_controller.value * 2) - 1;
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              return LinearGradient(
                begin: Alignment(slide - 0.8, -0.2),
                end: Alignment(slide + 0.8, 0.2),
                colors: const [
                  Color(0x00FFFFFF),
                  Color(0x22FFFFFF),
                  Color(0x00FFFFFF),
                ],
                stops: const [0.1, 0.5, 0.9],
              ).createShader(bounds);
            },
            child: child,
          );
        },
        child: Column(
          children: [
            for (var i = 0; i < widget.itemCount; i++) ...[
              const _PostSkeletonCard(),
              if (i != widget.itemCount - 1) ...[
                const SizedBox(height: 16),
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.divider,
                ),
                const SizedBox(height: 16),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _PostSkeletonCard extends StatelessWidget {
  const _PostSkeletonCard();

  Widget _bar({
    double? width,
    required double height,
    double radius = 6,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.section,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: AppDimens.postAvatarSize,
              height: AppDimens.postAvatarSize,
              decoration: const BoxDecoration(
                color: AppColors.section,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _bar(width: 110, height: 14),
                      const SizedBox(width: 8),
                      _bar(width: 72, height: 12),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _bar(width: 96, height: 20, radius: 6),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _bar(height: 12)),
                      const SizedBox(width: 16),
                      _bar(width: 60, height: 12),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _bar(width: double.infinity, height: 13),
        const SizedBox(height: 8),
        _bar(width: 220, height: 13),
        const SizedBox(height: 12),
        AspectRatio(
          aspectRatio: 16 / 9,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.section,
              borderRadius: BorderRadius.circular(AppDimens.questCardRadius),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _bar(width: 48, height: 14),
            const SizedBox(width: 18),
            _bar(width: 48, height: 14),
            const SizedBox(width: 18),
            _bar(width: 48, height: 14),
          ],
        ),
      ],
    );
  }
}
