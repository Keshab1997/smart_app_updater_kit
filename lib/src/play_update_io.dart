import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';

import 'play_update_models.dart';

Future<PlayUpdateAvailability> platformCheckPlayUpdate() async {
  if (!Platform.isAndroid) return const PlayUpdateAvailability.none();
  try {
    final info = await InAppUpdate.checkForUpdate();
    return PlayUpdateAvailability(
      updateAvailable:
          info.updateAvailability == UpdateAvailability.updateAvailable,
      flexibleAllowed: info.flexibleUpdateAllowed,
      availableVersionCode: info.availableVersionCode ?? 0,
    );
  } catch (e) {
    debugPrint('smart_app_updater_kit: Play check skipped: $e');
    return const PlayUpdateAvailability.none();
  }
}

Future<String?> platformStartFlexiblePlayUpdate() async {
  if (!Platform.isAndroid) return 'unsupported_platform';
  try {
    final result = await InAppUpdate.startFlexibleUpdate();
    if (result == AppUpdateResult.success) return null;
    if (result == AppUpdateResult.userDeniedUpdate) return 'user_denied';
    return 'in_app_update_failed';
  } catch (e) {
    debugPrint('smart_app_updater_kit: flexible download failed: $e');
    return '$e';
  }
}

Future<String?> platformCompletePlayUpdate() async {
  if (!Platform.isAndroid) return 'unsupported_platform';
  try {
    await InAppUpdate.completeFlexibleUpdate();
    return null;
  } catch (e) {
    debugPrint('smart_app_updater_kit: completeFlexibleUpdate failed: $e');
    return '$e';
  }
}
