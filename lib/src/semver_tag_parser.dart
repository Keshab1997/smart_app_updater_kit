import 'package:flutter/foundation.dart';

/// Parsed semantic version supporting GitHub tags like `v1.0.31`,
/// `release-2.1.0+42`, and `1.3.0-beta.1`.
@immutable
class SemVerTag implements Comparable<SemVerTag> {
  const SemVerTag({
    required this.major,
    required this.minor,
    required this.patch,
    required this.rawTag,
    this.buildNumber,
    this.preRelease,
  });

  static final RegExp _semverRe = RegExp(
    r'(\d+)\.(\d+)(?:\.(\d+))?(?:-([0-9A-Za-z.\-]+))?(?:\+(\d+))?',
  );

  /// Parses a version string or git tag (`v1.2.3+10`), returning `null` if no
  /// `major.minor` pair is present.
  static SemVerTag? tryParse(String? input) {
    if (input == null) return null;
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    final match = _semverRe.firstMatch(trimmed);
    if (match == null) return null;

    final major = int.tryParse(match.group(1) ?? '');
    final minor = int.tryParse(match.group(2) ?? '');
    final patch = int.tryParse(match.group(3) ?? '0') ?? 0;
    if (major == null || minor == null) return null;

    final pre = match.group(4);
    final build = int.tryParse(match.group(5) ?? '');
    return SemVerTag(
      major: major,
      minor: minor,
      patch: patch,
      rawTag: trimmed,
      preRelease: (pre == null || pre.isEmpty) ? null : pre,
      buildNumber: build,
    );
  }

  final int major;
  final int minor;
  final int patch;
  final int? buildNumber;
  final String? preRelease;
  final String rawTag;

  bool get isPreRelease => preRelease != null && preRelease!.isNotEmpty;

  String get cleanVersion => '$major.$minor.$patch'
      '${isPreRelease ? '-$preRelease' : ''}';

  @override
  int compareTo(SemVerTag other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);

    // Stable release ranks higher than pre-release of the same M.m.p.
    if (isPreRelease != other.isPreRelease) {
      return isPreRelease ? -1 : 1;
    }
    if (isPreRelease && other.isPreRelease) {
      final preCmp = preRelease!.compareTo(other.preRelease!);
      if (preCmp != 0) return preCmp;
    }

    if (buildNumber != null && other.buildNumber != null) {
      return buildNumber!.compareTo(other.buildNumber!);
    }
    return 0;
  }

  bool isNewerThan(SemVerTag installed) => compareTo(installed) > 0;

  @override
  String toString() => cleanVersion;
}

/// Extracts clean, human-readable bullet points from a GitHub Release body.
class ReleaseNotesParser {
  const ReleaseNotesParser._();

  static List<String> extractBullets(String? markdown, {int maxBullets = 8}) {
    if (markdown == null || markdown.trim().isEmpty) {
      return const <String>[];
    }
    final lines = markdown.split(RegExp(r'\r?\n'));
    final bullets = <String>[];

    for (final rawLine in lines) {
      var line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#') || line.startsWith('```')) {
        continue;
      }
      if (line.toLowerCase().startsWith('**full changelog**')) {
        continue;
      }
      line = line.replaceFirst(RegExp(r'^[-*•+]\s+'), '');
      line = line.replaceFirst(RegExp(r'^\d+\.\s+'), '');
      // Simplify markdown links [label](url) -> label
      line = line.replaceAllMapped(
        RegExp(r'\[([^\]]+)\]\([^)]+\)'),
        (m) => m.group(1) ?? '',
      );
      line = line.replaceAll('**', '').replaceAll('`', '').trim();
      if (line.length >= 3) {
        bullets.add(line);
        if (bullets.length >= maxBullets) break;
      }
    }
    return List<String>.unmodifiable(bullets);
  }
}

/// Selects the best `.apk` asset URL from a GitHub Release `assets` array.
class GitHubAssetSelector {
  const GitHubAssetSelector._();

  static String? pickBestApkUrl(
    List<dynamic> assets, {
    String preferredAbi = 'arm64-v8a',
  }) {
    final apkUrls = <MapEntry<String, String>>[];
    for (final item in assets) {
      if (item is! Map) continue;
      final name = (item['name']?.toString() ?? '').toLowerCase();
      final url = item['browser_download_url']?.toString() ?? '';
      if (name.endsWith('.apk') && url.startsWith('https://')) {
        apkUrls.add(MapEntry<String, String>(name, url));
      }
    }
    if (apkUrls.isEmpty) return null;

    final abiLower = preferredAbi.toLowerCase();
    for (final entry in apkUrls) {
      if (entry.key.contains(abiLower)) return entry.value;
    }
    for (final entry in apkUrls) {
      if (entry.key.contains('universal') || entry.key.contains('release')) {
        return entry.value;
      }
    }
    return apkUrls.first.value;
  }
}
