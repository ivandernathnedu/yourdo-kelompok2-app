import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../screens/media_viewer_page.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';

class PostMediaGrid extends StatelessWidget {
  const PostMediaGrid({super.key, required this.mediaUrls});

  final List<String> mediaUrls;

  void _openViewer(BuildContext context, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MediaViewerPage(
          mediaUrls: mediaUrls,
          initialIndex: index,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (mediaUrls.isEmpty) {
      return const SizedBox.shrink();
    }

    if (mediaUrls.length == 1) {
      return _MediaTile(
        source: mediaUrls.first,
        aspectRatio: 16 / 9,
        onTap: () => _openViewer(context, 0),
      );
    }

    final rows = <Widget>[];
    for (var i = 0; i < mediaUrls.length; i += 2) {
      final leftIndex = i;
      final rightIndex = i + 1 < mediaUrls.length ? i + 1 : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(
            bottom: i + 2 < mediaUrls.length ? AppDimens.mediaGap : 0,
          ),
          child: Row(
            children: [
              Expanded(
                child: _MediaTile(
                  source: mediaUrls[leftIndex],
                  onTap: () => _openViewer(context, leftIndex),
                ),
              ),
              const SizedBox(width: AppDimens.mediaGap),
              Expanded(
                child: rightIndex == null
                    ? const SizedBox.shrink()
                    : _MediaTile(
                        source: mediaUrls[rightIndex],
                        onTap: () => _openViewer(context, rightIndex),
                      ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(children: rows);
  }
}

class _MediaTile extends StatelessWidget {
  const _MediaTile({
    required this.source,
    required this.onTap,
    this.aspectRatio = 1,
  });

  final String source;
  final VoidCallback onTap;
  final double aspectRatio;

  Widget _errorPlaceholder() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.broken_image_outlined,
            color: AppColors.textSecondary,
            size: 28,
          ),
          SizedBox(height: 4),
          Text(
            'Gambar tidak tersedia',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isVideoMediaSource(source)
          ? 'Putar video layar penuh'
          : 'Lihat gambar layar penuh',
      child: GestureDetector(
        onTap: onTap,
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppDimens.questCardRadius),
            child: ColoredBox(
              color: AppColors.questButton,
              child: isVideoMediaSource(source)
                  ? _InlineVideoThumbnail(source: source)
                  : _buildImage(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImage() {
    if (source.startsWith('data:image')) {
      try {
        final bytes = base64Decode(source.split(',').last);
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          cacheWidth: 900,
          errorBuilder: (_, _, _) => _errorPlaceholder(),
        );
      } catch (_) {
        return _errorPlaceholder();
      }
    }

    if (source.startsWith('http://') || source.startsWith('https://')) {
      return Image.network(
        source,
        fit: BoxFit.cover,
        cacheWidth: 900,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.textSecondary,
              ),
            ),
          );
        },
        errorBuilder: (_, _, _) => _errorPlaceholder(),
      );
    }

    if (!source.startsWith('Assets/') && File(source).existsSync()) {
      return Image.file(
        File(source),
        fit: BoxFit.cover,
        cacheWidth: 900,
        errorBuilder: (_, _, _) => _errorPlaceholder(),
      );
    }

    return Image.asset(
      source,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _errorPlaceholder(),
    );
  }
}

class _InlineVideoThumbnail extends StatefulWidget {
  const _InlineVideoThumbnail({required this.source});

  final String source;

  @override
  State<_InlineVideoThumbnail> createState() => _InlineVideoThumbnailState();
}

class _InlineVideoThumbnailState extends State<_InlineVideoThumbnail> {
  VideoPlayerController? _controller;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _initThumbnail();
  }

  Future<void> _initThumbnail() async {
    try {
      final VideoPlayerController controller;
      if (widget.source.startsWith('http://') ||
          widget.source.startsWith('https://')) {
        controller = VideoPlayerController.networkUrl(Uri.parse(widget.source));
      } else if (!widget.source.startsWith('Assets/') &&
          File(widget.source).existsSync()) {
        controller = VideoPlayerController.file(File(widget.source));
      } else {
        controller = VideoPlayerController.asset(widget.source);
      }

      _controller = controller;
      await controller.initialize();
      await controller.setVolume(0);
      await controller.pause();
      if (mounted) {
        setState(() => _initialized = true);
      }
    } catch (_) {
      // Tetap tampilkan gradient fallback jika platform test tidak mendukung video
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (_initialized && c != null && c.value.size.width > 0)
          FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: c.value.size.width,
              height: c.value.size.height,
              child: VideoPlayer(c),
            ),
          )
        else
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1F2D3D), Color(0xFF0E1621)],
              ),
            ),
          ),
        Container(color: Colors.black26),
        const Center(
          child: CircleAvatar(
            radius: 26,
            backgroundColor: Colors.black54,
            child: Icon(
              Icons.play_arrow_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
        ),
        Positioned(
          top: 8,
          left: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.videocam_rounded, size: 13, color: Colors.white),
                SizedBox(width: 4),
                Text(
                  'VIDEO',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
