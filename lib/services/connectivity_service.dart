import 'dart:io';

import 'package:flutter/foundation.dart';

class ConnectivityService {
  ConnectivityService._();

  static final ValueNotifier<bool> isOfflineNotifier =
      ValueNotifier<bool>(false);

  static Future<bool> checkNow() async {
    try {
      final result = await InternetAddress.lookup('example.com')
          .timeout(const Duration(seconds: 3));
      final online = result.isNotEmpty && result.first.rawAddress.isNotEmpty;
      isOfflineNotifier.value = !online;
      return online;
    } catch (_) {
      isOfflineNotifier.value = true;
      return false;
    }
  }

  @visibleForTesting
  static void setOfflineForTest(bool offline) {
    isOfflineNotifier.value = offline;
  }
}
