class PostLike {
  const PostLike({
    required this.postId,
    required this.userId,
    required this.displayName,
    required this.username,
    required this.likedAtIso,
    this.photoUrl,
  });

  final String postId;
  final String userId;
  final String displayName;
  final String username;
  final String likedAtIso;
  final String? photoUrl;

  DateTime get likedAt =>
      DateTime.tryParse(likedAtIso) ?? DateTime.fromMillisecondsSinceEpoch(0);

  Map<String, dynamic> toMap() => {
        'postId': postId,
        'userId': userId,
        'displayName': displayName,
        'username': username,
        'likedAtIso': likedAtIso,
        if (photoUrl != null) 'photoUrl': photoUrl,
      };

  factory PostLike.fromMap(Map<String, dynamic> map) => PostLike(
        postId: map['postId'] as String? ?? '',
        userId: map['userId'] as String? ?? '',
        displayName: map['displayName'] as String? ?? 'User',
        username: map['username'] as String? ?? '@user',
        likedAtIso: map['likedAtIso'] as String? ?? '',
        photoUrl: map['photoUrl'] as String?,
      );
}

class PostComment {
  const PostComment({
    required this.id,
    required this.postId,
    required this.userId,
    required this.displayName,
    required this.username,
    required this.text,
    required this.createdAtIso,
    this.photoUrl,
  });

  final String id;
  final String postId;
  final String userId;
  final String displayName;
  final String username;
  final String text;
  final String createdAtIso;
  final String? photoUrl;

  DateTime get createdAt =>
      DateTime.tryParse(createdAtIso) ?? DateTime.fromMillisecondsSinceEpoch(0);

  Map<String, dynamic> toMap() => {
        'id': id,
        'postId': postId,
        'userId': userId,
        'displayName': displayName,
        'username': username,
        'text': text,
        'createdAtIso': createdAtIso,
        if (photoUrl != null) 'photoUrl': photoUrl,
      };

  factory PostComment.fromMap(Map<String, dynamic> map) => PostComment(
        id: map['id'] as String? ?? '',
        postId: map['postId'] as String? ?? '',
        userId: map['userId'] as String? ?? '',
        displayName: map['displayName'] as String? ?? 'User',
        username: map['username'] as String? ?? '@user',
        text: map['text'] as String? ?? '',
        createdAtIso: map['createdAtIso'] as String? ?? '',
        photoUrl: map['photoUrl'] as String?,
      );
}
