import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'github_release_source.dart';
import 'play_update_models.dart';
import 'semver_tag_parser.dart';

/// Priority order when checking Play Store vs GitHub Releases/tags.
enum UpdateSourceMode {
  playThenGitHub,
  playOnly,
  gitHubOnly,
  gitHubThenPlay,
}

/// Active state of the non-intrusive dashboard [SmartUpdateBanner].
enum UpdateBannerMode {
  none,
  availableUpdate,
  whatsNew,
}

/// Origin of a discovered update.
enum DiscoveredUpdateChannel {
  none,
  playStore,
  gitHub,
}

/// Progress state of an in-app update flow.
enum UpdateInstallPhase {
  idle,
  checking,
  downloading,
  readyToRestart,
  failed,
}

/// Unified Play Store + GitHub Release/`v*` tag update controller inspired by
/// `quizbaaz`'s calm Update Center architecture.
class SmartAppUpdaterController extends ChangeNotifier {
  SmartAppUpdaterController({
    this.androidPackageId,
    this.githubRepo,
    this.mode = UpdateSourceMode.playThenGitHub,
    PlayStoreUpdateAdapter? playAdapter,
    GitHubReleaseUpdateSource? gitHubSource,
    this.installedVersionOverride,
    this.installedBuildOverride,
    this.bundledChangelog = const <String, List<String>>{},
    this.onLaunchExternalUrl,
  })  : _playAdapter = playAdapter ?? const NativePlayStoreUpdateAdapter(),
        _gitHubSource = gitHubSource ??
            (githubRepo != null && githubRepo.trim().isNotEmpty
                ? GitHubReleaseUpdateSource(githubRepo: githubRepo)
                : null);

  static const String _lastSeenVersionKey = 'smart_updater_last_seen_ver_v1';
  static const String _dismissedIdKey = 'smart_updater_dismissed_id_v1';

  final String? androidPackageId;
  final String? githubRepo;
  final UpdateSourceMode mode;
  final PlayStoreUpdateAdapter _playAdapter;
  final GitHubReleaseUpdateSource? _gitHubSource;
  final String? installedVersionOverride;
  final int? installedBuildOverride;
  final Map<String, List<String>> bundledChangelog;
  final Future<bool> Function(Uri uri)? onLaunchExternalUrl;

  SharedPreferences? _prefs;
  String _installedVersion = '1.0.0';
  int _installedBuildNumber = 1;
  String _effectivePackageId = '';

  PlayUpdateAvailability _playInfo = const PlayUpdateAvailability.none();
  GitHubReleaseCandidate? _gitHubCandidate;
  DiscoveredUpdateChannel _channel = DiscoveredUpdateChannel.none;
  UpdateBannerMode _bannerMode = UpdateBannerMode.none;
  UpdateInstallPhase _phase = UpdateInstallPhase.idle;

  String get installedVersion => _installedVersion;
  int get installedBuildNumber => _installedBuildNumber;
  PlayUpdateAvailability get playInfo => _playInfo;
  GitHubReleaseCandidate? get gitHubCandidate => _gitHubCandidate;
  DiscoveredUpdateChannel get activeChannel => _channel;
  UpdateBannerMode get bannerMode => _bannerMode;
  UpdateInstallPhase get phase => _phase;

  bool get hasAvailableUpdate => _channel != DiscoveredUpdateChannel.none;

  bool get canStartFlexibleInAppDownload =>
      _channel == DiscoveredUpdateChannel.playStore &&
      _playInfo.flexibleAllowed;

  /// Display label for the incoming version (e.g. `v1.0.31` or `Build #32`).
  String get availableVersionLabel {
    if (_channel == DiscoveredUpdateChannel.gitHub &&
        _gitHubCandidate != null) {
      return _gitHubCandidate!.tagName;
    }
    if (_channel == DiscoveredUpdateChannel.playStore) {
      if (_gitHubCandidate != null) {
        return _gitHubCandidate!.tagName;
      }
      if (_playInfo.availableVersionCode > 0) {
        return '#${_playInfo.availableVersionCode}';
      }
    }
    return '';
  }

  /// Unique token for the pending release so dismissing nags at most once.
  String get _availableUpdateId {
    if (_channel == DiscoveredUpdateChannel.playStore) {
      return 'play:${_playInfo.availableVersionCode}';
    }
    if (_channel == DiscoveredUpdateChannel.gitHub &&
        _gitHubCandidate != null) {
      return 'gh:${_gitHubCandidate!.tagName}';
    }
    return '';
  }

  /// Incoming release notes when an update is waiting, or the installed
  /// version's bundled notes when up to date.
  List<String> get relevantNotesBullets {
    if (hasAvailableUpdate) {
      final ghBullets = _gitHubCandidate?.bullets ?? const <String>[];
      if (ghBullets.isNotEmpty) return ghBullets;
      return const <String>[];
    }
    return bundledChangelog[_installedVersion] ?? const <String>[];
  }

  /// Pure decision helper (mirrors `quizbaaz`): never show "What's New" on a
  /// brand-new install (`lastSeenVersion == null`), only after an upgrade.
  static bool shouldOfferPostUpdateWhatsNew({
    required String? lastSeenVersion,
    required String currentVersion,
    required List<String> bullets,
  }) {
    if (currentVersion.isEmpty || bullets.isEmpty) return false;
    if (lastSeenVersion == null) return false;
    return lastSeenVersion != currentVersion;
  }

  /// Runs a quiet readiness check once the home screen is ready.
  Future<void> checkForUpdates({
    SharedPreferences? prefs,
    bool forceRefresh = false,
  }) async {
    _phase = UpdateInstallPhase.checking;
    notifyListeners();

    _prefs = prefs ?? _prefs ?? await SharedPreferences.getInstance();
    await _loadInstalledVersion();

    _playInfo = const PlayUpdateAvailability.none();
    _gitHubCandidate = null;
    _channel = DiscoveredUpdateChannel.none;

    switch (mode) {
      case UpdateSourceMode.playOnly:
        await _checkPlay();
        break;
      case UpdateSourceMode.gitHubOnly:
        await _checkGitHub(forceRefresh: forceRefresh);
        break;
      case UpdateSourceMode.playThenGitHub:
        await _checkPlay();
        // Also check GitHub either as fallback or to enrich Play release notes!
        await _checkGitHub(
          forceRefresh: forceRefresh,
          notesEnrichmentOnly: _channel == DiscoveredUpdateChannel.playStore,
        );
        break;
      case UpdateSourceMode.gitHubThenPlay:
        await _checkGitHub(forceRefresh: forceRefresh);
        if (_channel == DiscoveredUpdateChannel.none) {
          await _checkPlay();
        }
        break;
    }

    _phase = UpdateInstallPhase.idle;
    await _evaluateBanner();
    notifyListeners();
  }

  Future<void> _loadInstalledVersion() async {
    if (installedVersionOverride != null) {
      _installedVersion = installedVersionOverride!;
      _installedBuildNumber = installedBuildOverride ?? 1;
      _effectivePackageId = androidPackageId ?? '';
      return;
    }
    try {
      final info = await PackageInfo.fromPlatform();
      _installedVersion = info.version;
      _installedBuildNumber = int.tryParse(info.buildNumber) ?? 1;
      _effectivePackageId = androidPackageId ?? info.packageName;
    } catch (_) {
      _effectivePackageId = androidPackageId ?? '';
    }
  }

  Future<void> _checkPlay() async {
    final availability = await _playAdapter.checkAvailability();
    _playInfo = availability;
    if (availability.updateAvailable) {
      _channel = DiscoveredUpdateChannel.playStore;
    }
  }

  Future<void> _checkGitHub({
    required bool forceRefresh,
    bool notesEnrichmentOnly = false,
  }) async {
    final source = _gitHubSource;
    if (source == null) return;
    final candidate = await source.fetchLatest(
      prefs: _prefs,
      forceRefresh: forceRefresh,
    );
    if (candidate == null) return;

    final installedSemver = SemVerTag.tryParse(
          '$_installedVersion+$_installedBuildNumber',
        ) ??
        SemVerTag.tryParse(_installedVersion);

    if (installedSemver != null &&
        candidate.version.isNewerThan(installedSemver)) {
      _gitHubCandidate = candidate;
      if (!notesEnrichmentOnly) {
        _channel = DiscoveredUpdateChannel.gitHub;
      }
    }
  }

  Future<void> _evaluateBanner() async {
    final prefs = _prefs;
    if (hasAvailableUpdate) {
      final dismissed = prefs?.getString(_dismissedIdKey) ?? '';
      if (_availableUpdateId.isNotEmpty && _availableUpdateId != dismissed) {
        _bannerMode = UpdateBannerMode.availableUpdate;
      } else {
        _bannerMode = UpdateBannerMode.none;
      }
      return;
    }

    final lastSeen = prefs?.getString(_lastSeenVersionKey);
    final bullets = bundledChangelog[_installedVersion] ?? const <String>[];
    if (lastSeen == null) {
      // Record initial version quietly on first install.
      await prefs?.setString(_lastSeenVersionKey, _installedVersion);
      _bannerMode = UpdateBannerMode.none;
      return;
    }
    if (shouldOfferPostUpdateWhatsNew(
      lastSeenVersion: lastSeen,
      currentVersion: _installedVersion,
      bullets: bullets,
    )) {
      _bannerMode = UpdateBannerMode.whatsNew;
    } else {
      await prefs?.setString(_lastSeenVersionKey, _installedVersion);
      _bannerMode = UpdateBannerMode.none;
    }
  }

  /// Dismisses the available-update banner for this specific version/build.
  Future<void> dismissBanner() async {
    if (_bannerMode == UpdateBannerMode.availableUpdate &&
        _availableUpdateId.isNotEmpty) {
      await _prefs?.setString(_dismissedIdKey, _availableUpdateId);
    } else if (_bannerMode == UpdateBannerMode.whatsNew) {
      await _prefs?.setString(_lastSeenVersionKey, _installedVersion);
    }
    _bannerMode = UpdateBannerMode.none;
    notifyListeners();
  }

  /// Marks the post-update changelog as read.
  Future<void> markWhatsNewSeen() async {
    await _prefs?.setString(_lastSeenVersionKey, _installedVersion);
    if (_bannerMode == UpdateBannerMode.whatsNew) {
      _bannerMode = UpdateBannerMode.none;
      notifyListeners();
    }
  }

  /// Starts Play Store background flexible download ONLY when tapped by user.
  Future<void> startFlexiblePlayDownload() async {
    if (!canStartFlexibleInAppDownload) return;
    _phase = UpdateInstallPhase.downloading;
    notifyListeners();

    final err = await _playAdapter.startFlexibleDownload();
    if (err == null) {
      _phase = UpdateInstallPhase.readyToRestart;
    } else if (err == 'user_denied') {
      _phase = UpdateInstallPhase.idle;
    } else {
      _phase = UpdateInstallPhase.failed;
    }
    notifyListeners();
  }

  /// Completes Play Store flexible update & restarts app ONLY on explicit tap.
  Future<bool> completeFlexiblePlayInstall() async {
    final err = await _playAdapter.completeFlexibleInstall();
    if (err != null) {
      _phase = UpdateInstallPhase.failed;
      notifyListeners();
      return false;
    }
    return true;
  }

  /// Opens the external store or GitHub APK/Release download URL.
  Future<bool> openExternalUpdateLink({bool preferDirectApk = true}) async {
    Uri? target;
    if (_channel == DiscoveredUpdateChannel.gitHub &&
        _gitHubCandidate != null) {
      final url = preferDirectApk
          ? _gitHubCandidate!.bestDownloadUrl
          : _gitHubCandidate!.htmlReleaseUrl;
      target = Uri.tryParse(url);
    } else if (_effectivePackageId.isNotEmpty) {
      target = Uri.parse(
        'https://play.google.com/store/apps/details?id=$_effectivePackageId',
      );
    } else if (githubRepo != null && githubRepo!.isNotEmpty) {
      target = Uri.parse('https://github.com/$githubRepo/releases');
    }

    if (target == null) return false;
    if (onLaunchExternalUrl != null) {
      return onLaunchExternalUrl!(target);
    }
    return launchUrl(target, mode: LaunchMode.externalApplication);
  }
}
