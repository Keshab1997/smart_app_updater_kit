# `smart_app_updater_kit`

2-in-1 **Play Store In-App Update** + **GitHub Release & `v*` Tag Auto-Updater** for Flutter (`EN` + `বাংলা`):

- **Play Store Native Flexible Update (`PlayStoreUpdateAdapter`)**: Automatically detects new AAB releases published on Google Play without editing any JSON config, downloads quietly in the background on user tap, and restarts only when the user taps **Restart & Update** (includes Web-safe conditional stub so `flutter build web` always succeeds).
- **GitHub Release & `v*` Tag Auto-Updater (`GitHubReleaseUpdateSource`)**: Ideal for open-source or sideloaded APK apps — checks `/releases/latest` (and falls back to `/tags` when a repo only pushes `v*` git tags!), picks the matching `.apk` asset (`arm64-v8a` or universal), parses Markdown release notes into clean bullets, and caches for 6 hours to respect GitHub API rate limits.
- **Hybrid `playThenGitHub` Strategy**: Uses Play Store Flexible In-App Update when installed from Google Play, and automatically falls back to GitHub Releases/tags for sideloaded or F-Droid/GitHub users.
- **Calm `quizbaaz`-style UX (`SmartUpdateBanner`, `SmartUpdateCenterScreen`, `UpdateSettingsTile`)**: Never hijacks the screen mid-session; remembers dismissed versions so each update nags at most once, and offers post-upgrade *"What's New"* highlights on first launch after an update.
