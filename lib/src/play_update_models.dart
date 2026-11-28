import 'package:flutter/foundation.dart';

import 'play_update_stub.dart' if (dart.library.io) 'play_update_io.dart'
    as platform_play;

/// Normalized Google Play In-App Update availability.
@immutable
class PlayUpdateAvailability {
  const PlayUpdateAvailability({
    required this.updateAvailable,
    required this.flexibleAllowed,
    required this.availableVersionCode,
  });

  const PlayUpdateAvailability.none()
      : updateAvailable = false,
        flexibleAllowed = false,
        availableVersionCode = 0;

  final bool updateAvailable;
  final bool flexibleAllowed;
  final int availableVersionCode;
}

/// Pluggable adapter over Google Play In-App Updates (`in_app_update`).
abstract class PlayStoreUpdateAdapter {
  Future<PlayUpdateAvailability> checkAvailability();

  /// Starts the flexible background download. Returns `null` on success,
  /// `'user_denied'` when cancelled by the user, or an error string.
  Future<String?> startFlexibleDownload();

  /// Installs an already-downloaded flexible bundle (restarts the app).
  Future<String?> completeFlexibleInstall();
}

/// Production Play Store adapter (Android `in_app_update` + Web/Desktop no-op).
class NativePlayStoreUpdateAdapter implements PlayStoreUpdateAdapter {
  const NativePlayStoreUpdateAdapter();

  @override
  Future<PlayUpdateAvailability> checkAvailability() =>
      platform_play.platformCheckPlayUpdate();

  @override
  Future<String?> startFlexibleDownload() =>
      platform_play.platformStartFlexiblePlayUpdate();

  @override
  Future<String?> completeFlexibleInstall() =>
      platform_play.platformCompletePlayUpdate();
}

/// Deterministic in-memory Play Store adapter for widget tests.
class FakePlayStoreUpdateAdapter implements PlayStoreUpdateAdapter {
  FakePlayStoreUpdateAdapter({
    this.availability = const PlayUpdateAvailability.none(),
    this.downloadResult,
    this.completeResult,
  });

  PlayUpdateAvailability availability;
  String? downloadResult;
  String? completeResult;
  int checkCount = 0;
  int startDownloadCount = 0;
  int completeInstallCount = 0;

  @override
  Future<PlayUpdateAvailability> checkAvailability() async {
    checkCount++;
    return availability;
  }

  @override
  Future<String?> startFlexibleDownload() async {
    startDownloadCount++;
    return downloadResult;
  }

  @override
  Future<String?> completeFlexibleInstall() async {
    completeInstallCount++;
    return completeResult;
  }
}
