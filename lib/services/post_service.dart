import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

import '../models/profile_post.dart';
import 'auth_service.dart';

class PostService {
  PostService({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _firestoreOverride = firestore,
        _storageOverride = storage;

  static final ValueNotifier<int> revisionNotifier = ValueNotifier<int>(0);
  static final List<ProfilePost> _localPosts = [];
  static bool _localInitialized = false;

  static void _ensureLocalInitialized() {
    if (_localInitialized) return;
    _localInitialized = true;
    try {
      final file = _resolveLocalPostsFile();
      if (file == null || !file.existsSync()) return;
      final raw = file.readAsStringSync();
      if (raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      _localPosts.clear();
      for (final item in decoded) {
        if (item is Map) {
          final m = Map<String, dynamic>.from(item);
          final label = m['categoryLabel'] as String? ?? 'Explorer';
          _localPosts.add(
            ProfilePost(
              id: m['id'] as String? ?? '',
              userId: m['userId'] as String? ?? '',
              displayName: m['displayName'] as String? ?? 'User',
              username: m['username'] as String? ?? '@user',
              photoUrl: m['photoUrl'] as String?,
              categoryLabel: label,
              categoryColor: Color(m['categoryColor'] as int? ?? 0xFF1F5EFF),
              categoryIcon: _getCategoryIcon(label),
              activityTitle: m['activityTitle'] as String? ?? '',
              date: m['date'] as String? ?? '',
              caption: m['caption'] as String? ?? '',
              mediaUrls: List<String>.from(m['mediaUrls'] ?? const []),
              stats: const [
                PostStat(value: 0, icon: Icons.favorite_border_rounded),
                PostStat(value: 0, icon: Icons.chat_bubble_outline_rounded),
                PostStat(value: 0, icon: Icons.share_outlined),
              ],
            ),
          );
        }
      }
    } catch (_) {
      // Abaikan jika penyimpanan lokal belum tersedia
    }
  }

  static File? _resolveLocalPostsFile() {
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
      return File('${appDir.path}${sep}yourdo_posts.json');
    } catch (_) {
      return null;
    }
  }

  static Future<void> _saveLocalPosts() async {
    try {
      final file = _resolveLocalPostsFile();
      if (file == null) return;
      final payload = _localPosts
          .map(
            (p) => {
              'id': p.id,
              'userId': p.userId,
              'displayName': p.displayName,
              'username': p.username,
              'photoUrl': p.photoUrl,
              'categoryLabel': p.categoryLabel,
              'categoryColor': p.categoryColor.toARGB32(),
              'activityTitle': p.activityTitle,
              'date': p.date,
              'caption': p.caption,
              'mediaUrls': p.mediaUrls,
            },
          )
          .toList();
      file.writeAsStringSync(jsonEncode(payload));
    } catch (_) {
      // Abaikan jika gagal menulis ke disk
    }
  }

  static List<ProfilePost> localPostsForUser(String userId) {
    _ensureLocalInitialized();
    if (userId.isEmpty) return const [];
    return _localPosts.where((p) => p.userId == userId).toList();
  }

  static List<ProfilePost> allLocalPosts() {
    _ensureLocalInitialized();
    return List.unmodifiable(_localPosts);
  }

  final FirebaseFirestore? _firestoreOverride;
  final FirebaseStorage? _storageOverride;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;
  FirebaseStorage get _storage =>
      _storageOverride ?? FirebaseStorage.instance;

  CollectionReference<Map<String, dynamic>> get _postsRef =>
      _firestore.collection('posts');

  static IconData _getCategoryIcon(String label) {
    final lower = label.toLowerCase();
    if (lower.contains('media') || lower.contains('entertainment') || lower.contains('movie')) {
      return Icons.movie_rounded;
    } else if (lower.contains('learn') || lower.contains('discovery') || lower.contains('book')) {
      return Icons.auto_stories_rounded;
    } else if (lower.contains('health') || lower.contains('fit') || lower.contains('body')) {
      return Icons.fitness_center_rounded;
    } else if (lower.contains('art') || lower.contains('creative') || lower.contains('design')) {
      return Icons.palette_rounded;
    } else if (lower.contains('outdoor') || lower.contains('adventure') || lower.contains('hike')) {
      return Icons.terrain_rounded;
    } else if (lower.contains('social') || lower.contains('people')) {
      return Icons.people_rounded;
    } else if (lower.contains('food') || lower.contains('dining') || lower.contains('lifestyle')) {
      return Icons.restaurant_rounded;
    }
    return Icons.explore_rounded;
  }

  // ==========================================
  // 1. CREATE: Upload gambar + Simpan post baru
  // ==========================================
  Future<String> createPost({
    required String title,
    required String description,
    required String categoryLabel,
    required Color categoryColor,
    required IconData categoryIcon,
    List<File> imageFiles = const [],
  }) async {
    // Upload gambar ke Firebase Storage dan kumpulkan URL-nya
    // Fallback ke Base64 Data URI jika bucket Storage belum aktif (mis. paket Spark)
    final List<String> imageUrls = [];
    int totalBase64Bytes = 0;
    const int maxBase64Bytes = 800000;

    for (int i = 0; i < imageFiles.length; i++) {
      final file = imageFiles[i];
      final lowerPath = file.path.toLowerCase();
      final isVideo = lowerPath.endsWith('.mp4') ||
          lowerPath.endsWith('.mov') ||
          lowerPath.endsWith('.webm') ||
          lowerPath.endsWith('.m4v');
      final ext = isVideo ? 'mp4' : 'jpg';
      final fileName =
          'posts/${DateTime.now().millisecondsSinceEpoch}_$i.$ext';
      final ref = _storage.ref().child(fileName);
      try {
        final snapshot = await ref.putFile(file);
        final url = await snapshot.ref.getDownloadURL();
        imageUrls.add(url);
      } catch (_) {
        if (isVideo) {
          imageUrls.add(file.path);
        } else {
          final bytes = await file.readAsBytes();
          final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
          if (totalBase64Bytes + dataUri.length <= maxBase64Bytes) {
            imageUrls.add(dataUri);
            totalBase64Bytes += dataUri.length;
          } else {
            imageUrls.add(file.path);
          }
        }
      }
    }

    // Simpan data post ke Cloud Firestore
    final currentUser = AuthService().currentUser;
    final currentProfile = AuthService.profileNotifier.value;
    final userId = (currentUser != null && currentUser.id.isNotEmpty)
        ? currentUser.id
        : currentProfile.id;
    if (userId.isEmpty) {
      throw StateError('User harus login sebelum membuat post.');
    }

    final now = DateTime.now();
    final formattedDate =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';

    String createdId = 'local_post_${now.microsecondsSinceEpoch}';
    try {
      final docRef = await _postsRef.add({
        'userId': userId,
        'displayName': currentProfile.displayName,
        'username': currentProfile.username,
        'photoUrl': currentProfile.photoUrl,
        'categoryLabel': categoryLabel,
        'categoryColor': categoryColor.toARGB32(),
        'categoryIconCodePoint': categoryIcon.codePoint,
        'activityTitle': title,
        'caption': description,
        'mediaUrls': imageUrls,
        'likes': 0,
        'comments': 0,
        'shares': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      createdId = docRef.id;
    } catch (_) {
      // Tetap simpan secara lokal jika Firestore offline / permission denied
    }

    _ensureLocalInitialized();
    _localPosts.insert(
      0,
      ProfilePost(
        id: createdId,
        userId: userId,
        displayName: currentProfile.displayName,
        username: currentProfile.username,
        photoUrl: currentProfile.photoUrl,
        categoryLabel: categoryLabel,
        categoryColor: categoryColor,
        categoryIcon: categoryIcon,
        activityTitle: title,
        date: formattedDate,
        caption: description,
        mediaUrls: imageUrls,
        stats: const [
          PostStat(value: 0, icon: Icons.favorite_border_rounded),
          PostStat(value: 0, icon: Icons.chat_bubble_outline_rounded),
          PostStat(value: 0, icon: Icons.share_outlined),
        ],
      ),
    );
    await _saveLocalPosts();
    revisionNotifier.value++;
    return createdId;
  }

  ProfilePost _postFromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final label = data['categoryLabel'] as String? ?? 'Explorer';
    final rawUserId = data['userId'] as String? ?? '';
    final rawDisplayName = (data['displayName'] as String? ?? '').trim();
    final rawUsername = (data['username'] as String? ?? '').trim();

    return ProfilePost(
      id: doc.id,
      userId: rawUserId,
      displayName: rawDisplayName.isNotEmpty ? rawDisplayName : 'User',
      username: rawUsername.isNotEmpty ? rawUsername : '@user',
      photoUrl: data['photoUrl'] as String?,
      categoryLabel: label,
      categoryColor: Color(data['categoryColor'] as int? ?? 0xFF1F5EFF),
      categoryIcon: _getCategoryIcon(label),
      activityTitle: data['activityTitle'] as String? ?? '',
      date: _formatDate(data['createdAt'] as Timestamp?),
      caption: data['caption'] as String? ?? '',
      mediaUrls: List<String>.from(data['mediaUrls'] ?? []),
      stats: [
        PostStat(
          value: data['likes'] as int? ?? 0,
          icon: Icons.favorite_border_rounded,
        ),
        PostStat(
          value: data['comments'] as int? ?? 0,
          icon: Icons.chat_bubble_outline_rounded,
        ),
        PostStat(
          value: data['shares'] as int? ?? 0,
          icon: Icons.share_outlined,
        ),
      ],
    );
  }

  /// Stream SEMUA postingan dari seluruh pengguna (untuk Home feed multi-user)
  Stream<List<ProfilePost>> streamAllPosts() {
    _ensureLocalInitialized();
    try {
      return _postsRef
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) => _mergeWithLocal(
                snapshot.docs.map(_postFromDoc).toList(),
                _localPosts,
              ))
          .transform(
            StreamTransformer<List<ProfilePost>, List<ProfilePost>>.fromHandlers(
              handleError: (_, _, sink) => sink.add(allLocalPosts()),
            ),
          );
    } catch (_) {
      return Stream.value(allLocalPosts());
    }
  }

  /// Stream postingan milik userId tertentu (untuk melihat profil pengguna lain)
  Stream<List<ProfilePost>> streamPostsByUser(String userId) {
    _ensureLocalInitialized();
    if (userId.isEmpty) return Stream.value(const []);
    try {
      return _postsRef
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
            final cloud = snapshot.docs
                .where(
                  (doc) => (doc.data()['userId'] as String? ?? '') == userId,
                )
                .map(_postFromDoc)
                .toList();
            return _mergeWithLocal(cloud, localPostsForUser(userId));
          })
          .transform(
            StreamTransformer<List<ProfilePost>, List<ProfilePost>>.fromHandlers(
              handleError: (_, _, sink) => sink.add(localPostsForUser(userId)),
            ),
          );
    } catch (_) {
      return Stream.value(localPostsForUser(userId));
    }
  }

  List<ProfilePost> _mergeWithLocal(
    List<ProfilePost> cloud,
    List<ProfilePost> local,
  ) {
    final seen = <String>{for (final p in cloud) p.id};
    return [
      ...cloud,
      for (final p in local)
        if (!seen.contains(p.id)) p,
    ];
  }

  // ==========================================
  // 2. READ: Stream daftar post realtime milik akun aktif
  // ==========================================
  Stream<List<ProfilePost>> streamPosts() {
    _ensureLocalInitialized();
    final currentUser = AuthService().currentUser;
    final currentProfile = AuthService.profileNotifier.value;
    final fallbackUserId = (currentUser != null && currentUser.id.isNotEmpty)
        ? currentUser.id
        : currentProfile.id;

    try {
      return _postsRef
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
            final user = AuthService().currentUser;
            final profile = AuthService.profileNotifier.value;
            final currentUserId =
                (user != null && user.id.isNotEmpty) ? user.id : profile.id;

            if (currentUserId.isEmpty) {
              return const <ProfilePost>[];
            }

            final cloud = snapshot.docs.where((doc) {
              final rawUserId = doc.data()['userId'] as String? ?? '';
              return rawUserId == currentUserId;
            }).map((doc) {
              final data = doc.data();
              final label = data['categoryLabel'] as String? ?? 'Explorer';
              final rawUserId = data['userId'] as String? ?? '';

              return ProfilePost(
                id: doc.id,
                userId: rawUserId,
                displayName: AuthService.customDisplayName != null
                    ? profile.displayName
                    : (data['displayName'] as String? ?? profile.displayName),
                username: profile.username,
                photoUrl: profile.photoUrl ?? data['photoUrl'] as String?,
                categoryLabel: label,
                categoryColor:
                    Color(data['categoryColor'] as int? ?? 0xFF1F5EFF),
                categoryIcon: _getCategoryIcon(label),
                activityTitle: data['activityTitle'] as String? ?? '',
                date: _formatDate(data['createdAt'] as Timestamp?),
                caption: data['caption'] as String? ?? '',
                mediaUrls: List<String>.from(data['mediaUrls'] ?? []),
                stats: [
                  PostStat(
                    value: data['likes'] as int? ?? 0,
                    icon: Icons.favorite_border_rounded,
                  ),
                  PostStat(
                    value: data['comments'] as int? ?? 0,
                    icon: Icons.chat_bubble_outline_rounded,
                  ),
                  PostStat(
                    value: data['shares'] as int? ?? 0,
                    icon: Icons.share_outlined,
                  ),
                ],
              );
            }).toList();
            return _mergeWithLocal(cloud, localPostsForUser(currentUserId));
          })
          .transform(
            StreamTransformer<List<ProfilePost>, List<ProfilePost>>.fromHandlers(
              handleError: (_, _, sink) =>
                  sink.add(localPostsForUser(fallbackUserId)),
            ),
          );
    } catch (_) {
      return Stream.value(localPostsForUser(fallbackUserId));
    }
  }

  // ==========================================
  // 3. UPDATE: Ubah caption atau title post
  // ==========================================
  Future<void> updatePost({
    required String id,
    String? title,
    String? caption,
  }) async {
    final Map<String, dynamic> data = {};
    if (title != null) data['activityTitle'] = title;
    if (caption != null) data['caption'] = caption;
    data['updatedAt'] = FieldValue.serverTimestamp();
    await _postsRef.doc(id).update(data);
  }

  Future<void> updateCurrentUserPostsProfile({
    required String displayName,
    String? photoUrl,
  }) async {
    try {
      final currentUser = AuthService().currentUser;
      final currentProfile = AuthService.profileNotifier.value;
      final userId = (currentUser != null && currentUser.id.isNotEmpty)
          ? currentUser.id
          : currentProfile.id;
      if (userId.isEmpty) return;

      final snapshot =
          await _postsRef.where('userId', isEqualTo: userId).get();
      for (final doc in snapshot.docs) {
        final Map<String, dynamic> updates = {
          'displayName': displayName,
          'username': currentProfile.username,
        };
        if (photoUrl != null) {
          updates['photoUrl'] = photoUrl;
        }
        await doc.reference.update(updates);
      }
    } catch (_) {
      // Abaikan jika Firebase belum terinisialisasi atau gagal memperbarui post
    }
  }

  // ==========================================
  // 4. DELETE: Hapus post beserta gambarnya
  // ==========================================
  Future<void> deletePost(String id) async {
    final doc = await _postsRef.doc(id).get();
    if (doc.exists) {
      final data = doc.data();
      final mediaUrls = List<String>.from(data?['mediaUrls'] ?? []);
      for (final url in mediaUrls) {
        if (url.startsWith('http://') ||
            url.startsWith('https://') ||
            url.startsWith('gs://')) {
          try {
            await _storage.refFromURL(url).delete();
          } catch (_) {
            // Abaikan jika file sudah tidak ada
          }
        }
      }
    }
    await _postsRef.doc(id).delete();
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return 'Baru saja';
    final date = timestamp.toDate();
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}
