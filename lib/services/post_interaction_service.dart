import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/post_interaction.dart';
import '../models/user_profile.dart';

class PostInteractionService {
  PostInteractionService._();

  static final Random _random = Random.secure();
  static final ValueNotifier<int> revisionNotifier = ValueNotifier<int>(0);
  static final List<PostLike> _likes = [];
  static final List<PostComment> _comments = [];
  static bool _initialized = false;

  static Future<void> init() async {
    _ensureInitialized();
  }

  static void _ensureInitialized() {
    if (_initialized) return;
    _initialized = true;

    try {
      final file = _resolveFile();
      if (file == null || !file.existsSync()) return;
      final raw = file.readAsStringSync();
      if (raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;

      final likesList = decoded['likes'];
      if (likesList is List) {
        _likes
          ..clear()
          ..addAll(
            likesList
                .whereType<Map>()
                .map((m) => PostLike.fromMap(Map<String, dynamic>.from(m))),
          );
      }

      final commentsList = decoded['comments'];
      if (commentsList is List) {
        _comments
          ..clear()
          ..addAll(
            commentsList
                .whereType<Map>()
                .map((m) => PostComment.fromMap(Map<String, dynamic>.from(m))),
          );
      }
    } catch (_) {
      // Abaikan jika file lokal belum tersedia
    }
  }

  static File? _resolveFile() {
    try {
      final sep = Platform.pathSeparator;
      String? basePath;
      if (Platform.isWindows) {
        basePath = Platform.environment['LOCALAPPDATA'] ??
            Platform.environment['APPDATA'] ??
            Platform.environment['USERPROFILE'];
      } else if (Platform.isIOS || Platform.isMacOS) {
        final home = Platform.environment['HOME'];
        if (home != null && home.isNotEmpty) {
          basePath = '$home${sep}Documents';
        }
      } else if (Platform.isLinux) {
        basePath = Platform.environment['XDG_DATA_HOME'];
        if (basePath == null || basePath.isEmpty) {
          final home = Platform.environment['HOME'];
          if (home != null && home.isNotEmpty) {
            basePath = '$home$sep.local${sep}share';
          }
        }
      } else {
        basePath = Platform.environment['HOME'];
      }
      final root = (basePath != null && basePath.isNotEmpty)
          ? basePath
          : Directory.current.path;
      final appDir = Directory('$root${sep}yourdo_data');
      if (!appDir.existsSync()) {
        appDir.createSync(recursive: true);
      }
      return File('${appDir.path}${sep}yourdo_interactions.json');
    } catch (_) {
      return null;
    }
  }

  static Future<void> _saveToDisk() async {
    try {
      final file = _resolveFile();
      if (file == null) return;
      file.writeAsStringSync(
        jsonEncode({
          'likes': _likes.map((l) => l.toMap()).toList(),
          'comments': _comments.map((c) => c.toMap()).toList(),
        }),
      );
    } catch (_) {
      // Abaikan jika environment tidak mengizinkan tulis file
    }
  }

  static List<PostLike> likesForPost(String postId) {
    _ensureInitialized();
    final list = _likes.where((l) => l.postId == postId).toList();
    list.sort((a, b) => b.likedAt.compareTo(a.likedAt));
    return list;
  }

  static bool isLikedBy(String postId, String userId) {
    _ensureInitialized();
    if (userId.isEmpty) return false;
    return _likes.any((l) => l.postId == postId && l.userId == userId);
  }

  static int likeCount(String postId) {
    _ensureInitialized();
    return _likes.where((l) => l.postId == postId).length;
  }

  static List<PostComment> commentsForPost(String postId) {
    _ensureInitialized();
    final list = _comments.where((c) => c.postId == postId).toList();
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  static int commentCount(String postId) {
    _ensureInitialized();
    return _comments.where((c) => c.postId == postId).length;
  }

  static Future<bool> toggleLike({
    required String postId,
    required UserProfile user,
  }) async {
    _ensureInitialized();
    if (user.id.isEmpty) return false;

    final existingIdx = _likes.indexWhere(
      (l) => l.postId == postId && l.userId == user.id,
    );
    final docId = '${postId}_${user.id}';

    if (existingIdx != -1) {
      _likes.removeAt(existingIdx);
      await _saveToDisk();
      try {
        await FirebaseFirestore.instance
            .collection('post_likes')
            .doc(docId)
            .delete();
      } catch (_) {}
      revisionNotifier.value++;
      return false;
    } else {
      final like = PostLike(
        postId: postId,
        userId: user.id,
        displayName: user.displayName,
        username: user.username,
        photoUrl: user.photoUrl,
        likedAtIso: DateTime.now().toIso8601String(),
      );
      _likes.add(like);
      await _saveToDisk();
      try {
        await FirebaseFirestore.instance
            .collection('post_likes')
            .doc(docId)
            .set(like.toMap());
      } catch (_) {}
      revisionNotifier.value++;
      return true;
    }
  }

  static Future<PostComment?> addComment({
    required String postId,
    required UserProfile user,
    required String text,
  }) async {
    _ensureInitialized();
    final trimmed = text.trim();
    if (user.id.isEmpty || trimmed.isEmpty) return null;

    final ts = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final rand = List.generate(
      6,
      (_) => _random.nextInt(16).toRadixString(16),
    ).join();
    final comment = PostComment(
      id: 'cmt_${ts}_$rand',
      postId: postId,
      userId: user.id,
      displayName: user.displayName,
      username: user.username,
      photoUrl: user.photoUrl,
      text: trimmed,
      createdAtIso: DateTime.now().toIso8601String(),
    );

    _comments.add(comment);
    await _saveToDisk();
    try {
      await FirebaseFirestore.instance
          .collection('post_comments')
          .doc(comment.id)
          .set(comment.toMap());
    } catch (_) {}
    revisionNotifier.value++;
    return comment;
  }

  /// Sinkronkan seluruh likes & comments dari Firestore (saat app start / refresh)
  static Future<void> syncAllFromFirestore() async {
    _ensureInitialized();
    try {
      final firestore = FirebaseFirestore.instance;
      final likesSnap = await firestore.collection('post_likes').get();
      final commentsSnap = await firestore.collection('post_comments').get();

      bool changed = false;
      for (final doc in likesSnap.docs) {
        final like = PostLike.fromMap(doc.data());
        final exists = _likes.any(
          (l) => l.postId == like.postId && l.userId == like.userId,
        );
        if (!exists && like.userId.isNotEmpty && like.postId.isNotEmpty) {
          _likes.add(like);
          changed = true;
        }
      }

      for (final doc in commentsSnap.docs) {
        final cmt = PostComment.fromMap(doc.data());
        if (!_comments.any((c) => c.id == cmt.id) &&
            cmt.id.isNotEmpty &&
            cmt.postId.isNotEmpty) {
          _comments.add(cmt);
          changed = true;
        }
      }

      if (changed) {
        await _saveToDisk();
        revisionNotifier.value++;
      }
    } catch (_) {
      // Tetap aman saat offline / di lingkungan test
    }
  }

  /// Sinkronkan likes & comments dari Firestore untuk post tertentu (jika online)
  static Future<void> syncPostFromFirestore(String postId) async {
    _ensureInitialized();
    try {
      final firestore = FirebaseFirestore.instance;
      final likesSnap = await firestore
          .collection('post_likes')
          .where('postId', isEqualTo: postId)
          .get();
      bool changed = false;
      for (final doc in likesSnap.docs) {
        final like = PostLike.fromMap(doc.data());
        final exists = _likes.any(
          (l) => l.postId == like.postId && l.userId == like.userId,
        );
        if (!exists && like.userId.isNotEmpty) {
          _likes.add(like);
          changed = true;
        }
      }

      final commentsSnap = await firestore
          .collection('post_comments')
          .where('postId', isEqualTo: postId)
          .get();
      for (final doc in commentsSnap.docs) {
        final cmt = PostComment.fromMap(doc.data());
        if (!_comments.any((c) => c.id == cmt.id) && cmt.id.isNotEmpty) {
          _comments.add(cmt);
          changed = true;
        }
      }

      if (changed) {
        await _saveToDisk();
        revisionNotifier.value++;
      }
    } catch (_) {
      // Tetap gunakan data lokal saat offline / permission denied
    }
  }

  @visibleForTesting
  static void clearForTest() {
    _initialized = true;
    _likes.clear();
    _comments.clear();
    revisionNotifier.value++;
  }
}
