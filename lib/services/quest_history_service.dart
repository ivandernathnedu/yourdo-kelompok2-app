import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/mock_quest_data.dart';
import '../data/seed_pandoer_data.dart';
import '../models/achievement.dart';
import '../models/profile_quest_entry.dart';
import '../models/quest.dart';
import '../models/taken_quest_record.dart';
import '../theme/app_colors.dart';

enum RecapSortMode {
  top,
  newest,
  alphabetical,
}

class MonthFilterOption {
  const MonthFilterOption({
    required this.key,
    required this.label,
  });

  final String key;
  final String label;
}

class QuestHistoryService {
  QuestHistoryService._();

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static final Random _random = Random.secure();
  static final ValueNotifier<int> revisionNotifier = ValueNotifier<int>(0);
  static final List<TakenQuestRecord> _records = [];
  static bool _initialized = false;

  static Future<void> init() async {
    _ensureInitialized();
  }

  static void _ensureInitialized() {
    if (_initialized) return;
    _initialized = true;

    try {
      final file = _resolveStorageFile();
      if (file != null && file.existsSync()) {
        final raw = file.readAsStringSync();
        if (raw.trim().isNotEmpty) {
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic>) {
            final list = decoded['records'];
            if (list is List) {
              _records.clear();
              for (final item in list) {
                if (item is Map<String, dynamic>) {
                  _records.add(TakenQuestRecord.fromMap(item));
                } else if (item is Map) {
                  _records.add(
                    TakenQuestRecord.fromMap(Map<String, dynamic>.from(item)),
                  );
                }
              }
            }
          }
        }
      }
    } catch (_) {
      // Abaikan jika penyimpanan lokal belum tersedia atau rusak
    }

    _ensureSeededPandoerHistory();
  }

  static void _ensureSeededPandoerHistory() {
    final existingIds = _records.map((r) => r.id).toSet();
    for (final rec in SeedPandoerData.questRecords) {
      if (!existingIds.contains(rec.id)) {
        _records.add(rec);
      }
    }
  }

  static File? _resolveStorageFile() {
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
      return File('${appDir.path}${sep}yourdo_quest_history.json');
    } catch (_) {
      return null;
    }
  }

  static Future<void> _saveToDisk() async {
    try {
      final file = _resolveStorageFile();
      if (file == null) return;
      final payload = {
        'records': _records.map((r) => r.toMap()).toList(),
      };
      file.writeAsStringSync(jsonEncode(payload));
    } catch (_) {
      // Abaikan jika environment tidak mengizinkan penulisan file lokal
    }
  }

  static String _generateRecordId() {
    final ts = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final rand = List.generate(
      6,
      (_) => _random.nextInt(16).toRadixString(16),
    ).join();
    return 'qr_${ts}_$rand';
  }

  static Future<TakenQuestRecord> recordQuestTaken({
    required String userId,
    required Quest quest,
    DateTime? takenAt,
  }) {
    return recordCustomQuestTaken(
      userId: userId,
      questId: quest.id,
      title: quest.title,
      categoryId: quest.categoryId,
      subcategory: quest.subcategory,
      badgeName: quest.achievementLabel,
      takenAt: takenAt,
    );
  }

  static Future<TakenQuestRecord> recordCustomQuestTaken({
    required String userId,
    required String title,
    required String categoryId,
    required String badgeName,
    String questId = '',
    String subcategory = '',
    DateTime? takenAt,
  }) async {
    _ensureInitialized();
    final record = TakenQuestRecord(
      id: _generateRecordId(),
      userId: userId,
      questId: questId.isNotEmpty ? questId : 'custom_${title.hashCode}',
      questTitle: title.trim(),
      categoryId: categoryId,
      subcategory: subcategory,
      badgeName: badgeName.trim().toUpperCase(),
      takenAtIso: (takenAt ?? DateTime.now()).toIso8601String(),
    );
    _records.add(record);
    await _saveToDisk();
    await _syncRecordToFirestore(record);
    revisionNotifier.value++;
    return record;
  }

  static CollectionReference<Map<String, dynamic>>? _historyColOrNull() {
    try {
      return FirebaseFirestore.instance.collection('quest_history');
    } catch (_) {
      return null;
    }
  }

  static Future<void> _syncRecordToFirestore(TakenQuestRecord record) async {
    final col = _historyColOrNull();
    if (col == null) return;
    try {
      await col.doc(record.id).set(record.toMap());
      await FirebaseFirestore.instance
          .collection('users')
          .doc(record.userId)
          .set(
        {'questsTaken': countForUser(record.userId)},
        SetOptions(merge: true),
      );
    } catch (_) {
      // Tetap aman saat offline
    }
  }

  static Future<List<TakenQuestRecord>> fetchRecordsForUser(
    String userId,
  ) async {
    _ensureInitialized();
    if (userId.isEmpty) return const [];

    final byId = <String, TakenQuestRecord>{};
    for (final r in _records.where((item) => item.userId == userId)) {
      byId[r.id] = r;
    }

    final col = _historyColOrNull();
    if (col != null) {
      try {
        final snap = await col.where('userId', isEqualTo: userId).get();
        for (final doc in snap.docs) {
          final rec = TakenQuestRecord.fromMap(doc.data());
          if (rec.id.isNotEmpty) {
            byId[rec.id] = rec;
          }
        }
      } catch (_) {
        // Fallback ke lokal
      }
    }

    final list = byId.values.toList()
      ..sort((a, b) => b.takenAt.compareTo(a.takenAt));
    return list;
  }

  static List<MonthFilterOption> availableMonthsFromRecords(
    List<TakenQuestRecord> records,
  ) {
    final keys = <String>{};
    for (final r in records) {
      keys.add(r.monthKey);
    }
    final sortedKeys = keys.toList()..sort((a, b) => b.compareTo(a));
    return sortedKeys
        .map((k) => MonthFilterOption(key: k, label: formatMonthLabel(k)))
        .toList();
  }

  static List<AchievementGroup> monthlyRecapFromRecords(
    List<TakenQuestRecord> records, {
    String? monthKey,
    RecapSortMode sortMode = RecapSortMode.top,
  }) {
    if (records.isEmpty) return const [];

    final filtered = (monthKey != null && monthKey.isNotEmpty)
        ? records.where((r) => r.monthKey == monthKey).toList()
        : records;

    final byMonth = <String, List<TakenQuestRecord>>{};
    for (final r in filtered) {
      byMonth.putIfAbsent(r.monthKey, () => []).add(r);
    }

    final sortedMonthKeys = byMonth.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return sortedMonthKeys.map((mKey) {
      final monthRecords = byMonth[mKey]!;
      final byBadge = <String, List<TakenQuestRecord>>{};
      for (final r in monthRecords) {
        final badgeKey = r.badgeName.trim().toUpperCase();
        byBadge.putIfAbsent(badgeKey, () => []).add(r);
      }

      final achievements = byBadge.entries.map((entry) {
        final badgeRecords = entry.value;
        badgeRecords.sort((a, b) => b.takenAt.compareTo(a.takenAt));
        final latest = badgeRecords.first;
        final count = badgeRecords.length;
        return Achievement(
          id: '${mKey}_${entry.key}',
          name: entry.key,
          description: _badgeProgressDescription(entry.key, count),
          icon: iconForBadge(entry.key, latest.categoryId),
          color: colorForCategory(latest.categoryId),
          count: count,
          latestTakenAt: latest.takenAt,
        );
      }).toList();

      switch (sortMode) {
        case RecapSortMode.top:
          achievements.sort((a, b) {
            final cmp = b.count.compareTo(a.count);
            if (cmp != 0) return cmp;
            return (b.latestTakenAt ?? DateTime(0))
                .compareTo(a.latestTakenAt ?? DateTime(0));
          });
        case RecapSortMode.newest:
          achievements.sort(
            (a, b) => (b.latestTakenAt ?? DateTime(0))
                .compareTo(a.latestTakenAt ?? DateTime(0)),
          );
        case RecapSortMode.alphabetical:
          achievements.sort((a, b) => a.name.compareTo(b.name));
      }

      return AchievementGroup(
        monthKey: mKey,
        monthLabel: formatMonthLabel(mKey),
        achievements: achievements,
      );
    }).toList();
  }

  static Future<List<TakenQuestRecord>> removeQuestEntriesByTitle({
    required String userId,
    required String questTitle,
  }) async {
    _ensureInitialized();
    final removed = _records
        .where((r) => r.userId == userId && r.questTitle == questTitle)
        .toList();
    _records.removeWhere(
      (r) => r.userId == userId && r.questTitle == questTitle,
    );
    await _saveToDisk();
    revisionNotifier.value++;
    return removed;
  }

  static Future<void> restoreRecords(List<TakenQuestRecord> records) async {
    if (records.isEmpty) return;
    _ensureInitialized();
    _records.addAll(records);
    await _saveToDisk();
    revisionNotifier.value++;
  }

  static List<TakenQuestRecord> recordsForUser(String userId) {
    _ensureInitialized();
    if (userId.isEmpty) return const [];
    final list = _records.where((r) => r.userId == userId).toList();
    list.sort((a, b) => b.takenAt.compareTo(a.takenAt));
    return list;
  }

  static int countForUser(String userId) {
    _ensureInitialized();
    if (userId.isEmpty) return 0;
    return _records.where((r) => r.userId == userId).length;
  }

  static String formatMonthLabel(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length != 2) return monthKey;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null || month < 1 || month > 12) {
      return monthKey;
    }
    return '${_monthNames[month - 1]} $year';
  }

  static List<MonthFilterOption> availableMonthsForUser(String userId) {
    final records = recordsForUser(userId);
    final keys = <String>{};
    for (final r in records) {
      keys.add(r.monthKey);
    }
    final sortedKeys = keys.toList()..sort((a, b) => b.compareTo(a));
    return sortedKeys
        .map((k) => MonthFilterOption(key: k, label: formatMonthLabel(k)))
        .toList();
  }

  static List<AchievementGroup> monthlyRecapForUser(
    String userId, {
    String? monthKey,
    RecapSortMode sortMode = RecapSortMode.top,
  }) {
    final records = recordsForUser(userId);
    if (records.isEmpty) return const [];

    final filtered = (monthKey != null && monthKey.isNotEmpty)
        ? records.where((r) => r.monthKey == monthKey).toList()
        : records;

    final byMonth = <String, List<TakenQuestRecord>>{};
    for (final r in filtered) {
      byMonth.putIfAbsent(r.monthKey, () => []).add(r);
    }

    final sortedMonthKeys = byMonth.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return sortedMonthKeys.map((mKey) {
      final monthRecords = byMonth[mKey]!;
      final byBadge = <String, List<TakenQuestRecord>>{};
      for (final r in monthRecords) {
        final badgeKey = r.badgeName.trim().toUpperCase();
        byBadge.putIfAbsent(badgeKey, () => []).add(r);
      }

      final achievements = byBadge.entries.map((entry) {
        final badgeRecords = entry.value;
        badgeRecords.sort((a, b) => b.takenAt.compareTo(a.takenAt));
        final latest = badgeRecords.first;
        final count = badgeRecords.length;
        return Achievement(
          id: '${mKey}_${entry.key}',
          name: entry.key,
          description: _badgeProgressDescription(entry.key, count),
          icon: iconForBadge(entry.key, latest.categoryId),
          color: colorForCategory(latest.categoryId),
          count: count,
          latestTakenAt: latest.takenAt,
        );
      }).toList();

      switch (sortMode) {
        case RecapSortMode.top:
          achievements.sort((a, b) {
            final cmp = b.count.compareTo(a.count);
            if (cmp != 0) return cmp;
            return (b.latestTakenAt ?? DateTime(0))
                .compareTo(a.latestTakenAt ?? DateTime(0));
          });
        case RecapSortMode.newest:
          achievements.sort(
            (a, b) => (b.latestTakenAt ?? DateTime(0))
                .compareTo(a.latestTakenAt ?? DateTime(0)),
          );
        case RecapSortMode.alphabetical:
          achievements.sort((a, b) => a.name.compareTo(b.name));
      }

      return AchievementGroup(
        monthKey: mKey,
        monthLabel: formatMonthLabel(mKey),
        achievements: achievements,
      );
    }).toList();
  }

  static List<ProfileQuestEntry> profileQuestEntriesForUser(String userId) {
    final records = recordsForUser(userId);
    if (records.isEmpty) return const [];

    final byTitle = <String, List<TakenQuestRecord>>{};
    for (final r in records) {
      byTitle.putIfAbsent(r.questTitle, () => []).add(r);
    }

    return byTitle.entries.map((entry) {
      final list = entry.value;
      final latest = list.first;
      final count = list.length;
      return ProfileQuestEntry(
        id: latest.id,
        title: entry.key,
        description: count == 1 ? '1 quest' : '$count quests',
        icon: iconForBadge(latest.badgeName, latest.categoryId),
        iconBackgroundColor: colorForCategory(latest.categoryId),
      );
    }).toList();
  }

  static String _badgeProgressDescription(String badgeName, int count) {
    final plural = count == 1 ? '' : 's';
    switch (badgeName) {
      case 'MOVIE WATCHER':
      case 'CINEMA EXPLORER':
      case 'DIRECTOR DISCOVERER':
        return 'Watched $count movie$plural';
      case 'SERIES STARTER':
      case 'SEASON FINISHER':
      case 'SERIES BINGER':
      case 'GENRE HOPPER':
        return 'Watched $count series quest$plural';
      case 'ALBUM LISTENER':
      case 'ARTIST DISCOVERER':
      case 'TIME TRAVELER':
      case 'MUSIC EXPLORER':
      case 'DISCOGRAPHY DIVER':
        return 'Completed $count music quest$plural';
      case 'PODCAST LISTENER':
        return 'Listened to $count podcast$plural';
      case 'GAME DISCOVERER':
      case 'GAME FINISHER':
      case 'INDIE EXPLORER':
      case 'RETRO EXPLORER':
        return 'Played $count game$plural';
      case 'DESIGNER':
        return 'Made $count design$plural';
      case 'BOOK READER':
        return 'Read $count book$plural';
      case 'WRITER':
        return 'Wrote $count piece$plural';
      case 'PHOTOGRAPHER':
        return 'Completed $count photo quest$plural';
      case 'FILMMAKER':
        return 'Filmed $count project$plural';
      case 'RUNNER':
        return 'Completed $count run$plural';
      case 'WALKER':
        return 'Completed $count walk$plural';
      case 'HIKER':
        return 'Completed $count hike$plural';
      case 'TRAVELER':
        return 'Explored $count place$plural';
      case 'HOST':
        return 'Hosted $count gathering$plural';
      case 'SOCIAL BUTTERFLY':
        return 'Hung out $count time$plural';
      default:
        return 'Completed $count quest$plural';
    }
  }

  static Color colorForCategory(String categoryId) {
    switch (categoryId) {
      case CategoryIds.mediaEntertainment:
        return AppColors.mediaEntertainment;
      case CategoryIds.healthFitness:
        return AppColors.healthFitness;
      case CategoryIds.outdoorsAdventure:
        return AppColors.outdoorsAdventure;
      case CategoryIds.socialExperiences:
        return AppColors.socialExperiences;
      case CategoryIds.artsCreativity:
        return AppColors.artsCreativity;
      case CategoryIds.learningDiscovery:
        return AppColors.learningDiscovery;
      default:
        return AppColors.mediaEntertainment;
    }
  }

  static IconData iconForBadge(String badgeName, String categoryId) {
    switch (badgeName.toUpperCase()) {
      case 'MOVIE WATCHER':
      case 'CINEMA EXPLORER':
      case 'DIRECTOR DISCOVERER':
      case 'SERIES STARTER':
      case 'SEASON FINISHER':
      case 'SERIES BINGER':
      case 'GENRE HOPPER':
        return Icons.movie_creation_rounded;
      case 'ALBUM LISTENER':
      case 'ARTIST DISCOVERER':
      case 'TIME TRAVELER':
      case 'MUSIC EXPLORER':
      case 'DISCOGRAPHY DIVER':
      case 'MUSIC DEVELOPER':
        return Icons.headphones_rounded;
      case 'PODCAST LISTENER':
        return Icons.podcasts_rounded;
      case 'GAME DISCOVERER':
      case 'GAME FINISHER':
      case 'INDIE EXPLORER':
      case 'RETRO EXPLORER':
        return Icons.sports_esports_rounded;
      case 'BODY BUILDER':
        return Icons.fitness_center_rounded;
      case 'WALKER':
        return Icons.directions_walk_rounded;
      case 'RUNNER':
        return Icons.directions_run_rounded;
      case 'SPORTS PLAYER':
        return Icons.sports_soccer_rounded;
      case 'STRETCHER':
        return Icons.self_improvement_rounded;
      case 'NATURE LOVER':
        return Icons.park_rounded;
      case 'HIKER':
        return Icons.terrain_rounded;
      case 'TRAVELER':
        return Icons.public_rounded;
      case 'ATTRACTION EXPLORER':
        return Icons.museum_rounded;
      case 'CONCERT GOER':
      case 'LIVE AUDIENCE':
        return Icons.confirmation_number_rounded;
      case 'PARTYGOER':
        return Icons.celebration_rounded;
      case 'HOST':
      case 'TEAM PLAYER':
      case 'SOCIAL BUTTERFLY':
        return Icons.people_alt_rounded;
      case 'ROMANTIC':
        return Icons.favorite_rounded;
      case 'CRAFTPERSON':
        return Icons.handyman_rounded;
      case 'ILLUSTRATOR':
        return Icons.brush_rounded;
      case 'PHOTOGRAPHER':
        return Icons.camera_alt_rounded;
      case 'CONTENT CREATOR':
      case 'FILMMAKER':
        return Icons.videocam_rounded;
      case 'WRITER':
        return Icons.edit_note_rounded;
      case 'DESIGNER':
        return Icons.desktop_windows_rounded;
      case 'KNOWLEDGE SEEKER':
        return Icons.lightbulb_rounded;
      case 'BOOK READER':
        return Icons.menu_book_rounded;
      case 'ACADEMIA':
        return Icons.school_rounded;
      case 'LANGUAGE LEARNER':
        return Icons.translate_rounded;
      case 'COURSE TAKER':
        return Icons.laptop_chromebook_rounded;
      case 'SKILL BUILDER':
        return Icons.construction_rounded;
    }

    switch (categoryId) {
      case CategoryIds.mediaEntertainment:
        return Icons.movie_creation_rounded;
      case CategoryIds.healthFitness:
        return Icons.fitness_center_rounded;
      case CategoryIds.outdoorsAdventure:
        return Icons.terrain_rounded;
      case CategoryIds.socialExperiences:
        return Icons.people_alt_rounded;
      case CategoryIds.artsCreativity:
        return Icons.palette_rounded;
      case CategoryIds.learningDiscovery:
        return Icons.lightbulb_rounded;
      default:
        return Icons.emoji_events_rounded;
    }
  }

  @visibleForTesting
  static void clearForTest() {
    _initialized = true;
    _records.clear();
    _ensureSeededPandoerHistory();
    revisionNotifier.value++;
  }
}
