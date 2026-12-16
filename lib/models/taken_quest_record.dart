class TakenQuestRecord {
  const TakenQuestRecord({
    required this.id,
    required this.userId,
    required this.questId,
    required this.questTitle,
    required this.categoryId,
    required this.badgeName,
    required this.takenAtIso,
    this.subcategory = '',
  });

  final String id;
  final String userId;
  final String questId;
  final String questTitle;
  final String categoryId;
  final String badgeName;
  final String takenAtIso;
  final String subcategory;

  DateTime get takenAt =>
      DateTime.tryParse(takenAtIso) ?? DateTime.fromMillisecondsSinceEpoch(0);

  String get monthKey {
    final dt = takenAt;
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'questId': questId,
      'questTitle': questTitle,
      'categoryId': categoryId,
      'badgeName': badgeName,
      'takenAtIso': takenAtIso,
      if (subcategory.isNotEmpty) 'subcategory': subcategory,
    };
  }

  factory TakenQuestRecord.fromMap(Map<String, dynamic> map) {
    return TakenQuestRecord(
      id: map['id'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      questId: map['questId'] as String? ?? '',
      questTitle: map['questTitle'] as String? ?? '',
      categoryId: map['categoryId'] as String? ?? '',
      badgeName: map['badgeName'] as String? ?? 'QUESTER',
      takenAtIso: map['takenAtIso'] as String? ?? '',
      subcategory: map['subcategory'] as String? ?? '',
    );
  }
}
