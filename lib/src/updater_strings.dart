import 'package:flutter/foundation.dart';

/// Localized strings for [smart_app_updater_kit] (`en` + `bn`).
@immutable
class UpdaterStrings {
  const UpdaterStrings({
    required this.updateCenterTitle,
    required this.settingsSubtitleUpToDate,
    required this.settingsBadgeAvailable,
    required this.settingsBadgeUpToDate,
    required this.bannerAvailableTitle,
    required this.bannerAvailableSubtitle,
    required this.bannerAvailableCta,
    required this.bannerWhatsNewTitlePrefix,
    required this.bannerWhatsNewSubtitle,
    required this.bannerWhatsNewCta,
    required this.dismissTooltip,
    required this.installedVersionLabel,
    required this.availableVersionLabel,
    required this.upToDateHeadline,
    required this.upToDateSubtitle,
    required this.playSourceBadge,
    required this.githubSourceBadge,
    required this.downloadInAppCta,
    required this.downloadingLabel,
    required this.restartAndUpdateCta,
    required this.openPlayStoreCta,
    required this.downloadApkCta,
    required this.viewGitHubReleaseCta,
    required this.checkNowLabel,
    required this.incomingNotesHeading,
    required this.installedNotesHeading,
    required this.defaultIncomingNotesFallback,
    required this.downloadFailedMessage,
  });

  const UpdaterStrings.en()
      : updateCenterTitle = 'App Updates',
        settingsSubtitleUpToDate = 'Check Play Store or GitHub releases',
        settingsBadgeAvailable = 'Update ready',
        settingsBadgeUpToDate = 'Up to date',
        bannerAvailableTitle = 'New update available',
        bannerAvailableSubtitle =
            'Tap to see what changed and update whenever you are ready.',
        bannerAvailableCta = 'Update',
        bannerWhatsNewTitlePrefix = 'Updated to ',
        bannerWhatsNewSubtitle =
            'Tap to see the new improvements in this version.',
        bannerWhatsNewCta = "What's new",
        dismissTooltip = 'Dismiss',
        installedVersionLabel = 'Installed',
        availableVersionLabel = 'Available',
        upToDateHeadline = 'You are on the latest version',
        upToDateSubtitle =
            'No newer Play Store or GitHub release was found right now.',
        playSourceBadge = 'Google Play',
        githubSourceBadge = 'GitHub Release',
        downloadInAppCta = 'Download update',
        downloadingLabel = 'Downloading in background...',
        restartAndUpdateCta = 'Restart & install update',
        openPlayStoreCta = 'Update on Play Store',
        downloadApkCta = 'Download latest APK',
        viewGitHubReleaseCta = 'Open GitHub Release',
        checkNowLabel = 'Check for updates',
        incomingNotesHeading = "What's coming in this update",
        installedNotesHeading = "What's new in your installed build",
        defaultIncomingNotesFallback =
            'Performance improvements, bug fixes, and smoother stability.',
        downloadFailedMessage =
            'Could not complete in-app download. You can update directly from the store/release link.';

  const UpdaterStrings.bn()
      : updateCenterTitle = 'অ্যাপ আপডেট',
        settingsSubtitleUpToDate = 'Play Store বা GitHub আপডেট পরীক্ষা করুন',
        settingsBadgeAvailable = 'নতুন আপডেট',
        settingsBadgeUpToDate = 'সর্বশেষ ভার্সন',
        bannerAvailableTitle = 'নতুন আপডেট এসেছে',
        bannerAvailableSubtitle =
            'নতুন কী যুক্ত হয়েছে দেখতে ও সুবিধামতো আপডেট করতে ট্যাপ করুন।',
        bannerAvailableCta = 'আপডেট',
        bannerWhatsNewTitlePrefix = 'আপডেট হয়েছে: ',
        bannerWhatsNewSubtitle = 'এই নতুন ভার্সনে কী কী পরিবর্তন এসেছে দেখুন।',
        bannerWhatsNewCta = 'নতুন কী',
        dismissTooltip = 'বন্ধ করুন',
        installedVersionLabel = 'বর্তমান ভার্সন',
        availableVersionLabel = 'নতুন ভার্সন',
        upToDateHeadline = 'আপনি সর্বশেষ ভার্সন ব্যবহার করছেন',
        upToDateSubtitle =
            'এই মুহূর্তে Play Store বা GitHub-এ নতুন কোনো আপডেট নেই।',
        playSourceBadge = 'Google Play',
        githubSourceBadge = 'GitHub রিলিজ',
        downloadInAppCta = 'আপডেট ডাউনলোড করুন',
        downloadingLabel = 'ব্যাকগ্রাউন্ডে ডাউনলোড হচ্ছে...',
        restartAndUpdateCta = 'রিস্টার্ট ও ইনস্টল করুন',
        openPlayStoreCta = 'Play Store থেকে আপডেট করুন',
        downloadApkCta = 'নতুন APK ডাউনলোড করুন',
        viewGitHubReleaseCta = 'GitHub রিলিজ দেখুন',
        checkNowLabel = 'আপডেট খুঁজুন',
        incomingNotesHeading = 'নতুন আপডেটে যা থাকছে',
        installedNotesHeading = 'বর্তমান ভার্সনের নতুন পরিবর্তন',
        defaultIncomingNotesFallback =
            'দ্রুতগতি, বাগ ফিক্স এবং আরও স্থিতিশীল পারফরম্যান্স।',
        downloadFailedMessage =
            'অ্যাপের ভেতরে ডাউনলোড সম্পন্ন হয়নি। নিচের লিংক থেকে সরাসরি আপডেট করে নিন।';

  factory UpdaterStrings.of({required bool isBangla}) =>
      isBangla ? const UpdaterStrings.bn() : const UpdaterStrings.en();

  final String updateCenterTitle;
  final String settingsSubtitleUpToDate;
  final String settingsBadgeAvailable;
  final String settingsBadgeUpToDate;
  final String bannerAvailableTitle;
  final String bannerAvailableSubtitle;
  final String bannerAvailableCta;
  final String bannerWhatsNewTitlePrefix;
  final String bannerWhatsNewSubtitle;
  final String bannerWhatsNewCta;
  final String dismissTooltip;
  final String installedVersionLabel;
  final String availableVersionLabel;
  final String upToDateHeadline;
  final String upToDateSubtitle;
  final String playSourceBadge;
  final String githubSourceBadge;
  final String downloadInAppCta;
  final String downloadingLabel;
  final String restartAndUpdateCta;
  final String openPlayStoreCta;
  final String downloadApkCta;
  final String viewGitHubReleaseCta;
  final String checkNowLabel;
  final String incomingNotesHeading;
  final String installedNotesHeading;
  final String defaultIncomingNotesFallback;
  final String downloadFailedMessage;
}
