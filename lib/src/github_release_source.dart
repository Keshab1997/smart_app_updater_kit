import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'semver_tag_parser.dart';

/// Candidate update discovered from GitHub `/releases/latest` or `/tags`.
@immutable
class GitHubReleaseCandidate {
  const GitHubReleaseCandidate({
    required this.tagName,
    required this.version,
    required this.htmlReleaseUrl,
    this.releaseTitle,
    this.bullets = const <String>[],
    this.apkDownloadUrl,
    this.isPreRelease = false,
  });

  final String tagName;
  final SemVerTag version;
  final String? releaseTitle;
  final List<String> bullets;
  final String? apkDownloadUrl;
  final String htmlReleaseUrl;
  final bool isPreRelease;

  /// Direct `.apk` asset URL if attached to the GitHub Release, otherwise the
  /// GitHub Release/Tag web page URL.
  String get bestDownloadUrl => apkDownloadUrl ?? htmlReleaseUrl;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'tagName': tagName,
        'releaseTitle': releaseTitle,
        'bullets': bullets,
        'apkDownloadUrl': apkDownloadUrl,
        'htmlReleaseUrl': htmlReleaseUrl,
        'isPreRelease': isPreRelease,
      };

  static GitHubReleaseCandidate? fromJson(Map<String, dynamic> json) {
    final tag = json['tagName']?.toString() ?? '';
    final parsed = SemVerTag.tryParse(tag);
    if (parsed == null) return null;
    final rawBullets = json['bullets'];
    final bullets = rawBullets is List
        ? rawBullets.map((e) => e.toString()).toList(growable: false)
        : const <String>[];
    return GitHubReleaseCandidate(
      tagName: tag,
      version: parsed,
      releaseTitle: json['releaseTitle']?.toString(),
      bullets: bullets,
      apkDownloadUrl: json['apkDownloadUrl']?.toString(),
      htmlReleaseUrl: json['htmlReleaseUrl']?.toString() ?? '',
      isPreRelease: json['isPreRelease'] == true,
    );
  }
}

/// Queries GitHub Releases (`/releases/latest`) with automatic fallback to
/// GitHub `/tags` when a repo pushes `v*` git tags without formal Releases.
class GitHubReleaseUpdateSource {
  GitHubReleaseUpdateSource({
    required this.githubRepo,
    this.preferredAbi = 'arm64-v8a',
    this.includePreReleases = false,
    this.cacheTtl = const Duration(hours: 6),
    http.Client? httpClient,
    DateTime Function()? clock,
  })  : _httpClient = httpClient ?? http.Client(),
        _clock = clock ?? DateTime.now;

  /// GitHub `owner/repo` slug, e.g. `'Keshab1997/quizbaaz'`.
  final String githubRepo;
  final String preferredAbi;
  final bool includePreReleases;
  final Duration cacheTtl;
  final http.Client _httpClient;
  final DateTime Function() _clock;

  String get _cacheDataKey => 'smart_updater_gh_json_v1_$githubRepo';
  String get _cacheTimeKey => 'smart_updater_gh_ts_v1_$githubRepo';

  Map<String, String> get _headers => const <String, String>{
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
        'User-Agent': 'smart-app-updater-kit',
      };

  /// Fetches the latest GitHub release/tag candidate, serving from the 6-hour
  /// local cache unless [forceRefresh] is `true`.
  Future<GitHubReleaseCandidate?> fetchLatest({
    SharedPreferences? prefs,
    bool forceRefresh = false,
  }) async {
    if (githubRepo.trim().isEmpty || !githubRepo.contains('/')) {
      return null;
    }

    if (!forceRefresh && prefs != null) {
      final cachedAtMs = prefs.getInt(_cacheTimeKey);
      final cachedRaw = prefs.getString(_cacheDataKey);
      if (cachedAtMs != null && cachedRaw != null) {
        final age = _clock().difference(
          DateTime.fromMillisecondsSinceEpoch(cachedAtMs),
        );
        if (age < cacheTtl) {
          try {
            final decoded = jsonDecode(cachedRaw);
            if (decoded is Map<String, dynamic>) {
              final restored = GitHubReleaseCandidate.fromJson(decoded);
              if (restored != null) return restored;
            }
          } catch (_) {
            // Ignore malformed cache and fetch fresh.
          }
        }
      }
    }

    final fresh = await _fetchFromNetwork();
    if (fresh != null && prefs != null) {
      await prefs.setString(_cacheDataKey, jsonEncode(fresh.toJson()));
      await prefs.setInt(_cacheTimeKey, _clock().millisecondsSinceEpoch);
    }
    return fresh;
  }

  Future<GitHubReleaseCandidate?> _fetchFromNetwork() async {
    try {
      final latestUri = Uri.parse(
        'https://api.github.com/repos/$githubRepo/releases/latest',
      );
      final res = await _httpClient
          .get(latestUri, headers: _headers)
          .timeout(const Duration(seconds: 12));

      if (res.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is Map<String, dynamic>) {
          final candidate = _parseReleaseObject(decoded);
          if (candidate != null) return candidate;
        }
      }

      if (includePreReleases) {
        final allReleasesUri = Uri.parse(
          'https://api.github.com/repos/$githubRepo/releases?per_page=5',
        );
        final listRes = await _httpClient
            .get(allReleasesUri, headers: _headers)
            .timeout(const Duration(seconds: 12));
        if (listRes.statusCode == 200) {
          final list = jsonDecode(utf8.decode(listRes.bodyBytes));
          if (list is List) {
            for (final item in list) {
              if (item is Map<String, dynamic> && item['draft'] != true) {
                final candidate = _parseReleaseObject(item);
                if (candidate != null) return candidate;
              }
            }
          }
        }
      }

      // Fallback when a repo pushes `v*` git tags without formal Releases!
      final tagsUri = Uri.parse(
        'https://api.github.com/repos/$githubRepo/tags?per_page=10',
      );
      final tagsRes = await _httpClient
          .get(tagsUri, headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (tagsRes.statusCode == 200) {
        final tagsList = jsonDecode(utf8.decode(tagsRes.bodyBytes));
        if (tagsList is List) {
          GitHubReleaseCandidate? best;
          for (final entry in tagsList) {
            if (entry is! Map) continue;
            final tagName = entry['name']?.toString() ?? '';
            final parsed = SemVerTag.tryParse(tagName);
            if (parsed == null) continue;
            if (!includePreReleases && parsed.isPreRelease) continue;
            if (best == null || parsed.isNewerThan(best.version)) {
              best = GitHubReleaseCandidate(
                tagName: tagName,
                version: parsed,
                htmlReleaseUrl:
                    'https://github.com/$githubRepo/releases/tag/$tagName',
              );
            }
          }
          return best;
        }
      }
    } catch (e) {
      debugPrint('smart_app_updater_kit: GitHub check skipped: $e');
    }
    return null;
  }

  GitHubReleaseCandidate? _parseReleaseObject(Map<String, dynamic> json) {
    final tag = json['tag_name']?.toString() ?? '';
    final parsed = SemVerTag.tryParse(tag);
    if (parsed == null) return null;
    final pre = json['prerelease'] == true || parsed.isPreRelease;
    if (pre && !includePreReleases) return null;

    final assets = json['assets'];
    final apkUrl = assets is List
        ? GitHubAssetSelector.pickBestApkUrl(
            assets,
            preferredAbi: preferredAbi,
          )
        : null;
    final htmlUrl = json['html_url']?.toString() ??
        'https://github.com/$githubRepo/releases/tag/$tag';
    final bullets = ReleaseNotesParser.extractBullets(json['body']?.toString());

    return GitHubReleaseCandidate(
      tagName: tag,
      version: parsed,
      releaseTitle: json['name']?.toString(),
      bullets: bullets,
      apkDownloadUrl: apkUrl,
      htmlReleaseUrl: htmlUrl,
      isPreRelease: pre,
    );
  }
}
