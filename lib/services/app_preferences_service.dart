import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

class AppPreferencesService {
  AppPreferencesService._();

  static bool _initialized = false;
  static bool _hasSeenOnboarding = false;
  static final List<String> _recentSearches = [];

  static bool get hasSeenOnboarding {
    _ensureInitialized();
    return _hasSeenOnboarding;
  }

  static List<String> get recentSearches {
    _ensureInitialized();
    return List.unmodifiable(_recentSearches);
  }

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

      _hasSeenOnboarding = decoded['hasSeenOnboarding'] as bool? ?? false;
      final searches = decoded['recentSearches'];
      if (searches is List) {
        _recentSearches
          ..clear()
          ..addAll(searches.whereType<String>());
      }
    } catch (_) {
      // Abaikan jika penyimpanan lokal belum tersedia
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
      return File('${appDir.path}${sep}yourdo_prefs.json');
    } catch (_) {
      return null;
    }
  }

  static Future<void> _save() async {
    try {
      final file = _resolveFile();
      if (file == null) return;
      file.writeAsStringSync(
        jsonEncode({
          'hasSeenOnboarding': _hasSeenOnboarding,
          'recentSearches': _recentSearches,
        }),
      );
    } catch (_) {
      // Abaikan jika gagal menulis ke disk
    }
  }

  static Future<void> markOnboardingSeen() async {
    _ensureInitialized();
    _hasSeenOnboarding = true;
    await _save();
  }

  static Future<void> addRecentSearch(String query) async {
    _ensureInitialized();
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    _recentSearches.removeWhere(
      (item) => item.toLowerCase() == trimmed.toLowerCase(),
    );
    _recentSearches.insert(0, trimmed);
    if (_recentSearches.length > 6) {
      _recentSearches.removeRange(6, _recentSearches.length);
    }
    await _save();
  }

  static Future<void> clearRecentSearches() async {
    _ensureInitialized();
    _recentSearches.clear();
    await _save();
  }

  @visibleForTesting
  static void resetForTest({bool hasSeenOnboarding = false}) {
    _initialized = true;
    _hasSeenOnboarding = hasSeenOnboarding;
    _recentSearches.clear();
  }
}
