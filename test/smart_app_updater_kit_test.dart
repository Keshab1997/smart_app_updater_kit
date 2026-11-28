import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_app_updater_kit/smart_app_updater_kit.dart';

void main() {
  group('SemVerTag, ReleaseNotesParser & GitHubAssetSelector', () {
    test('compares v* tags, build numbers, and pre-releases accurately', () {
      final v1030 = SemVerTag.tryParse('1.0.30+31')!;
      final v1031 = SemVerTag.tryParse('v1.0.31')!;
      final v1031Beta = SemVerTag.tryParse('v1.0.31-beta.1')!;

      expect(v1031.isNewerThan(v1030), isTrue);
      expect(v1031.isNewerThan(v1031Beta), isTrue);
      expect(
        SemVerTag.tryParse('1.0.30+32')!.isNewerThan(v1030),
        isTrue,
      );
    });

    test('extracts clean bullets and selects arm64 APK asset', () {
      final bullets = ReleaseNotesParser.extractBullets('''
## What's Changed
- Added **Bangla** offline search
* Fixed [issue #12](https://github.com/x/y/issues/12)
**Full Changelog**: https://github.com/x/y/compare/v1.0.0...v1.1.0
''');
      expect(bullets, <String>[
        'Added Bangla offline search',
        'Fixed issue #12',
      ]);

      final apk = GitHubAssetSelector.pickBestApkUrl(<Map<String, String>>[
        <String, String>{
          'name': 'app-armeabi-v7a-release.apk',
          'browser_download_url': 'https://github.com/dl/v7a.apk',
        },
        <String, String>{
          'name': 'app-arm64-v8a-release.apk',
          'browser_download_url': 'https://github.com/dl/arm64.apk',
        },
      ]);
      expect(apk, 'https://github.com/dl/arm64.apk');
    });
  });

  group('GitHubReleaseUpdateSource (`/releases/latest` + `/tags` fallback)',
      () {
    test('falls back to /tags when repo only pushes v* git tags', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();

      final mockClient = MockClient((req) async {
        if (req.url.path.endsWith('/releases/latest')) {
          return http.Response('{"message":"Not Found"}', 404);
        }
        if (req.url.path.endsWith('/tags')) {
          return http.Response(
            jsonEncode(<Map<String, String>>[
              <String, String>{'name': 'v1.0.29'},
              <String, String>{'name': 'v1.2.0'},
            ]),
            200,
          );
        }
        return http.Response('[]', 200);
      });

      final source = GitHubReleaseUpdateSource(
        githubRepo: 'Keshab1997/open-app',
        httpClient: mockClient,
      );
      final candidate = await source.fetchLatest(prefs: prefs);
      expect(candidate, isNotNull);
      expect(candidate!.tagName, 'v1.2.0');
      expect(
        candidate.htmlReleaseUrl,
        'https://github.com/Keshab1997/open-app/releases/tag/v1.2.0',
      );
    });
  });

  group('Play Store Flexible flow + GitHub fallback UI (`EN` + `বাংলা`)', () {
    testWidgets(
        'Play Store flexible update downloads in-app and waits for explicit Restart tap',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final fakePlay = FakePlayStoreUpdateAdapter(
        availability: const PlayUpdateAvailability(
          updateAvailable: true,
          flexibleAllowed: true,
          availableVersionCode: 42,
        ),
      );
      final controller = SmartAppUpdaterController(
        installedVersionOverride: '1.0.30',
        installedBuildOverride: 31,
        playAdapter: fakePlay,
        mode: UpdateSourceMode.playOnly,
      );
      await controller.checkForUpdates();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SmartUpdateBanner(
              controller: controller,
              isBangla: true,
            ),
          ),
        ),
      );

      expect(find.textContaining('নতুন আপডেট এসেছে'), findsOneWidget);
      // Open Update Center
      await tester.tap(find.text('আপডেট'));
      await tester.pumpAndSettle();

      // Never auto-downloaded before user tap!
      expect(fakePlay.startDownloadCount, 0);

      await tester.tap(find.text('আপডেট ডাউনলোড করুন'));
      await tester.pumpAndSettle();
      expect(fakePlay.startDownloadCount, 1);
      expect(fakePlay.completeInstallCount, 0);

      // Restart & install happens ONLY when user taps Restart CTA!
      await tester.tap(find.text('রিস্টার্ট ও ইনস্টল করুন'));
      await tester.pumpAndSettle();
      expect(fakePlay.completeInstallCount, 1);
    });

    testWidgets(
        'falls back to GitHub Release APK when Play Store has no update',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      Uri? launched;

      final mockClient = MockClient((req) async {
        final payload = utf8.encode(
          jsonEncode(<String, Object>{
            'tag_name': 'v2.0.0',
            'name': 'QuizBaaz 2.0',
            'body': '- নতুন বাংলা কুইজ মোড\n- দ্রুত লোডিং',
            'html_url':
                'https://github.com/Keshab1997/quizbaaz/releases/tag/v2.0.0',
            'assets': <Map<String, String>>[
              <String, String>{
                'name': 'quizbaaz-arm64-v8a.apk',
                'browser_download_url':
                    'https://github.com/Keshab1997/quizbaaz/releases/download/v2.0.0/quizbaaz-arm64-v8a.apk',
              },
            ],
          }),
        );
        return http.Response.bytes(
          payload,
          200,
          headers: const <String, String>{
            'content-type': 'application/json; charset=utf-8',
          },
        );
      });

      final controller = SmartAppUpdaterController(
        installedVersionOverride: '1.0.30',
        installedBuildOverride: 31,
        githubRepo: 'Keshab1997/quizbaaz',
        playAdapter: FakePlayStoreUpdateAdapter(), // Play returns none
        gitHubSource: GitHubReleaseUpdateSource(
          githubRepo: 'Keshab1997/quizbaaz',
          httpClient: mockClient,
        ),
        onLaunchExternalUrl: (uri) async {
          launched = uri;
          return true;
        },
      );
      await controller.checkForUpdates();

      await tester.pumpWidget(
        MaterialApp(
          home: SmartUpdateCenterScreen(
            controller: controller,
            isBangla: true,
          ),
        ),
      );

      expect(find.text('GitHub রিলিজ'), findsOneWidget);
      expect(find.text('নতুন বাংলা কুইজ মোড'), findsOneWidget);

      await tester.tap(find.text('নতুন APK ডাউনলোড করুন'));
      await tester.pumpAndSettle();
      expect(launched.toString(), endsWith('quizbaaz-arm64-v8a.apk'));
    });
  });
}
