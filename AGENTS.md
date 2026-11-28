# AGENTS.md — `smart_app_updater_kit`

Reusable Flutter companion package (`Keshab1997/smart_app_updater_kit`). Keep Play Store (`in_app_update` conditional `io`/`stub`) and GitHub Release/`v*` tag update engines decoupled from Material 3 widgets (`Theme.of(context).colorScheme`, no hardcoded brand colors) and `UpdaterStrings` (`en` + `bn`). Never invoke immediate process-killing Play updates inside readiness checks.

- Fast gate: `python3 tool/preflight.py`
- Full check: `flutter analyze --fatal-infos && flutter test`
