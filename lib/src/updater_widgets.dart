import 'package:flutter/material.dart';

import 'smart_app_updater_controller.dart';
import 'updater_strings.dart';

/// Non-intrusive dashboard banner modeled after `quizbaaz` (`availableUpdate`
/// and post-upgrade `whatsNew`).
class SmartUpdateBanner extends StatelessWidget {
  const SmartUpdateBanner({
    super.key,
    required this.controller,
    this.isBangla = false,
    this.strings,
    this.margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
  });

  final SmartAppUpdaterController controller;
  final bool isBangla;
  final UpdaterStrings? strings;
  final EdgeInsetsGeometry margin;

  void _openUpdateCenter(BuildContext context, UpdaterStrings s) {
    if (controller.bannerMode == UpdateBannerMode.whatsNew) {
      controller.markWhatsNewSeen();
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SmartUpdateCenterScreen(
          controller: controller,
          isBangla: isBangla,
          strings: s,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final s = strings ?? UpdaterStrings.of(isBangla: isBangla);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final mode = controller.bannerMode;
        if (mode == UpdateBannerMode.none) {
          return const SizedBox.shrink();
        }
        final isWhatsNew = mode == UpdateBannerMode.whatsNew;
        final bgColor =
            isWhatsNew ? scheme.tertiaryContainer : scheme.primaryContainer;
        final fgColor =
            isWhatsNew ? scheme.onTertiaryContainer : scheme.onPrimaryContainer;
        final verBadge = controller.availableVersionLabel;
        final title = isWhatsNew
            ? '${s.bannerWhatsNewTitlePrefix}v${controller.installedVersion}'
            : (verBadge.isEmpty
                ? s.bannerAvailableTitle
                : '${s.bannerAvailableTitle} ($verBadge)');
        final subtitle =
            isWhatsNew ? s.bannerWhatsNewSubtitle : s.bannerAvailableSubtitle;
        final ctaLabel =
            isWhatsNew ? s.bannerWhatsNewCta : s.bannerAvailableCta;

        return Padding(
          padding: margin,
          child: Material(
            color: bgColor,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _openUpdateCenter(context, s),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                child: Row(
                  children: <Widget>[
                    Icon(
                      isWhatsNew
                          ? Icons.auto_awesome_rounded
                          : Icons.system_update_rounded,
                      color: fgColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: fgColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: fgColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: () => _openUpdateCenter(context, s),
                      child: Text(ctaLabel),
                    ),
                    IconButton(
                      tooltip: s.dismissTooltip,
                      visualDensity: VisualDensity.compact,
                      onPressed: controller.dismissBanner,
                      icon: Icon(Icons.close_rounded, size: 18, color: fgColor),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Full Material 3 Update Center screen supporting both Play Store Flexible
/// In-App Updates and GitHub Release / `v*` tag APK downloads.
class SmartUpdateCenterScreen extends StatelessWidget {
  const SmartUpdateCenterScreen({
    super.key,
    required this.controller,
    this.isBangla = false,
    this.strings,
  });

  final SmartAppUpdaterController controller;
  final bool isBangla;
  final UpdaterStrings? strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final s = strings ?? UpdaterStrings.of(isBangla: isBangla);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.updateCenterTitle),
        actions: <Widget>[
          IconButton(
            tooltip: s.checkNowLabel,
            onPressed: () => controller.checkForUpdates(forceRefresh: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final hasUpdate = controller.hasAvailableUpdate;
          final bullets = controller.relevantNotesBullets;
          final sourceBadge =
              controller.activeChannel == DiscoveredUpdateChannel.gitHub
                  ? s.githubSourceBadge
                  : s.playSourceBadge;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: hasUpdate
                                ? scheme.primaryContainer
                                : scheme.secondaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            hasUpdate
                                ? Icons.system_update_rounded
                                : Icons.verified_rounded,
                            color: hasUpdate
                                ? scheme.onPrimaryContainer
                                : scheme.onSecondaryContainer,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                hasUpdate
                                    ? s.bannerAvailableTitle
                                    : s.upToDateHeadline,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${s.installedVersionLabel}: v${controller.installedVersion}'
                                '${hasUpdate && controller.availableVersionLabel.isNotEmpty ? '  •  ${s.availableVersionLabel}: ${controller.availableVersionLabel}' : ''}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (hasUpdate) ...<Widget>[
                      const SizedBox(height: 12),
                      Chip(
                        avatar: Icon(
                          controller.activeChannel ==
                                  DiscoveredUpdateChannel.gitHub
                              ? Icons.tag_rounded
                              : Icons.shop_rounded,
                          size: 16,
                        ),
                        label: Text(sourceBadge),
                      ),
                    ] else ...<Widget>[
                      const SizedBox(height: 12),
                      Text(
                        s.upToDateSubtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    _UpdateActionButtons(
                      controller: controller,
                      strings: s,
                    ),
                  ],
                ),
              ),
              if (hasUpdate || bullets.isNotEmpty) ...<Widget>[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        hasUpdate
                            ? s.incomingNotesHeading
                            : s.installedNotesHeading,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (bullets.isEmpty)
                        Text(
                          s.defaultIncomingNotesFallback,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        )
                      else
                        for (final bullet in bullets)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Icon(
                                    Icons.circle,
                                    size: 7,
                                    color: scheme.primary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    bullet,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                          ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _UpdateActionButtons extends StatelessWidget {
  const _UpdateActionButtons({
    required this.controller,
    required this.strings,
  });

  final SmartAppUpdaterController controller;
  final UpdaterStrings strings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final phase = controller.phase;

    if (phase == UpdateInstallPhase.checking) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (!controller.hasAvailableUpdate) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () => controller.checkForUpdates(forceRefresh: true),
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text(strings.checkNowLabel),
        ),
      );
    }

    if (controller.activeChannel == DiscoveredUpdateChannel.playStore) {
      if (phase == UpdateInstallPhase.downloading) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            Text(strings.downloadingLabel),
          ],
        );
      }
      if (phase == UpdateInstallPhase.readyToRestart) {
        return SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: controller.completeFlexiblePlayInstall,
            icon: const Icon(Icons.restart_alt_rounded, size: 18),
            label: Text(strings.restartAndUpdateCta),
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (phase == UpdateInstallPhase.failed) ...<Widget>[
            Text(
              strings.downloadFailedMessage,
              style: TextStyle(color: scheme.error),
            ),
            const SizedBox(height: 10),
          ],
          if (controller.canStartFlexibleInAppDownload &&
              phase != UpdateInstallPhase.failed)
            FilledButton.icon(
              onPressed: controller.startFlexiblePlayDownload,
              icon: const Icon(Icons.download_rounded, size: 18),
              label: Text(strings.downloadInAppCta),
            )
          else
            FilledButton.icon(
              onPressed: controller.openExternalUpdateLink,
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text(strings.openPlayStoreCta),
            ),
        ],
      );
    }

    // GitHub Release / v* tag update actions
    final hasDirectApk = controller.gitHubCandidate?.apkDownloadUrl != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FilledButton.icon(
          onPressed: () =>
              controller.openExternalUpdateLink(preferDirectApk: true),
          icon: Icon(
            hasDirectApk ? Icons.android_rounded : Icons.open_in_new_rounded,
            size: 18,
          ),
          label: Text(
            hasDirectApk
                ? strings.downloadApkCta
                : strings.viewGitHubReleaseCta,
          ),
        ),
        if (hasDirectApk) ...<Widget>[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () =>
                controller.openExternalUpdateLink(preferDirectApk: false),
            icon: const Icon(Icons.notes_rounded, size: 18),
            label: Text(strings.viewGitHubReleaseCta),
          ),
        ],
      ],
    );
  }
}

/// 1-line Settings tile showing live update status badge (`EN` + `বাংলা`).
class UpdateSettingsTile extends StatelessWidget {
  const UpdateSettingsTile({
    super.key,
    required this.controller,
    this.isBangla = false,
    this.strings,
  });

  final SmartAppUpdaterController controller;
  final bool isBangla;
  final UpdaterStrings? strings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = strings ?? UpdaterStrings.of(isBangla: isBangla);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final hasUpdate = controller.hasAvailableUpdate;
        return ListTile(
          leading: const Icon(Icons.system_update_rounded),
          title: Text(s.updateCenterTitle),
          subtitle: Text(
            hasUpdate
                ? '${s.bannerAvailableTitle} (${controller.availableVersionLabel})'
                : '${s.settingsSubtitleUpToDate} • v${controller.installedVersion}',
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: hasUpdate
                  ? scheme.primaryContainer
                  : scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              hasUpdate ? s.settingsBadgeAvailable : s.settingsBadgeUpToDate,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: hasUpdate
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SmartUpdateCenterScreen(
                  controller: controller,
                  isBangla: isBangla,
                  strings: s,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
