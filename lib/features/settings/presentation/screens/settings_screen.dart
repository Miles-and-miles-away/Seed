import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/shared/providers/notification_providers.dart';
import 'package:seed_app/shared/providers/package_info_provider.dart';
import 'package:seed_app/shared/widgets/widgets.dart';
import '../../data/models/bed_time.dart';
import '../../data/models/user_settings_model.dart';
import '../providers/settings_providers.dart';
import '../widgets/language_tile.dart';
import '../widgets/settings_section.dart';
import '../widgets/settings_tile.dart';

/// Main settings screen showing all settings categories.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    final settingsAsync = ref.watch(userSettingsProvider);
    final version = ref.watch(packageInfoProvider).value?.version ?? '...';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: settingsAsync.when(
        data: (settings) => SafeArea(
          top: false,
          child: ListView(
            children: [
              SettingsSection(
                title: l10n.settingsNotifications,
                children: [
                  SettingsTile(
                    title: l10n.reminderManageTitle,
                    subtitle: _remindersBlocked(ref, settings)
                        ? l10n.notifBlockedTitle
                        : l10n.reminderManageSubtitle,
                    leading: const Icon(Icons.notifications_outlined),
                    onTap: () => context.push(appRoutes.settingsReminders),
                  ),
                  SettingsTile(
                    title: l10n.notifStyle,
                    subtitle: l10n.notifStyleSubtitle,
                    leading: const Icon(Icons.tune),
                    onTap: ref.read(notificationServiceProvider).openSettings,
                  ),
                ],
              ),

              // Preferences Section
              SettingsSection(
                title: l10n.settingsPreferences,
                showTopDivider: true,
                children: [
                  SettingsTile(
                    title: l10n.settingsLanguage,
                    subtitle: nativeLanguageName(
                      ref.watch(currentLanguageProvider),
                    ),
                    leading: const Icon(Icons.language_outlined),
                    onTap: () => context.push(appRoutes.settingsLanguage),
                  ),
                  SettingsTile(
                    title: l10n.settingsTheme,
                    leading: const Icon(Icons.brightness_6_outlined),
                    showChevron: false,
                    trailing: _ThemeModeSelector(
                      value: ref.watch(themeModeProvider),
                      onChanged: (mode) => ref
                          .read(settingsProvider.notifier)
                          .updateThemeMode(mode),
                    ),
                  ),
                  const _BedTimeTile(),
                  SettingsSwitchTile(
                    title: l10n.settingsHaptics,
                    subtitle: l10n.settingsHapticsSubtitle,
                    leading: const Icon(Icons.vibration),
                    value: settings.hapticsEnabled,
                    onChanged: (value) => ref
                        .read(settingsProvider.notifier)
                        .toggleHaptics(enabled: value),
                  ),
                ],
              ),

              // Privacy Section
              SettingsSection(
                title: l10n.settingsPrivacySection,
                showTopDivider: true,
                children: [
                  SettingsSwitchTile(
                    title: l10n.settingsAnalytics,
                    subtitle: l10n.settingsAnalyticsSubtitle,
                    leading: const Icon(Icons.analytics_outlined),
                    value: settings.analyticsEnabled,
                    onChanged: (value) {
                      ref
                          .read(settingsProvider.notifier)
                          .toggleAnalytics(enabled: value);
                    },
                  ),
                ],
              ),

              // Account Section
              SettingsSection(
                title: l10n.settingsAccount,
                showTopDivider: true,
                children: [
                  SettingsTile(
                    title: l10n.settingsAccount,
                    subtitle: l10n.settingsAccountSubtitle,
                    leading: const Icon(Icons.person_outline),
                    onTap: () => context.push(appRoutes.settingsAccount),
                  ),
                ],
              ),

              // Support Section
              SettingsSection(
                title: l10n.settingsSupport,
                showTopDivider: true,
                children: [
                  SettingsTile(
                    title: l10n.settingsFeedback,
                    subtitle: l10n.settingsFeedbackSubtitle,
                    leading: const Icon(Icons.mail_outline),
                    onTap: () => context.push(appRoutes.settingsFeedback),
                  ),
                  SettingsTile(
                    title: l10n.settingsReplayWalkthrough,
                    subtitle: l10n.settingsReplayWalkthroughSubtitle,
                    leading: const Icon(Icons.replay),
                    showChevron: false,
                    onTap: () => _confirmReplayWalkthrough(context, ref),
                  ),
                ],
              ),

              // About Section
              SettingsSection(
                title: l10n.settingsAbout,
                showTopDivider: true,
                children: [
                  SettingsTile(
                    title: l10n.settingsAbout,
                    subtitle: l10n.settingsVersionFormat(version),
                    leading: const Icon(Icons.info_outline),
                    onTap: () => context.push(appRoutes.settingsAbout),
                  ),
                ],
              ),

              const SizedBox(height: spacingXxxl),
            ],
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: ErrorDisplay(
            onRetry: () => ref.invalidate(userSettingsProvider),
          ),
        ),
      ),
    );
  }

  /// Whether a reminder switch is on while the OS blocks notifications.
  bool _remindersBlocked(WidgetRef ref, UserSettingsModel settings) =>
      (settings.notificationsEnabled || settings.actionRemindersEnabled) &&
      ref.watch(notificationPermissionStatusProvider).value == false;

  Future<void> _confirmReplayWalkthrough(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.settingsReplayWalkthrough,
      message: l10n.settingsReplayWalkthroughConfirm,
      confirmLabel: l10n.settingsReplayWalkthroughAction,
    );
    if (!confirmed || !context.mounted) return;
    // Not awaited: the local write applies at once, and offline the
    // future only completes when the server acknowledges it.
    unawaited(ref.read(settingsProvider.notifier).resetWalkthrough());
    context.go(appRoutes.home);
  }
}

/// Compact system / light / dark picker for the theme tile. Icon-only
/// so the three options fit beside the tile title at phone widths;
/// the labels ride along as tooltips and semantics.
class _ThemeModeSelector extends StatelessWidget {
  const _ThemeModeSelector({required this.value, required this.onChanged});

  final ThemeMode value;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final labels = {
      ThemeMode.system: l10n.settingsThemeSystem,
      ThemeMode.light: l10n.settingsThemeLight,
      ThemeMode.dark: l10n.settingsThemeDark,
    };
    const icons = {
      ThemeMode.system: Icons.brightness_auto_outlined,
      ThemeMode.light: Icons.light_mode_outlined,
      ThemeMode.dark: Icons.dark_mode_outlined,
    };

    return SegmentedButton<ThemeMode>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: spacingSm),
      ),
      segments: [
        for (final mode in ThemeMode.values)
          ButtonSegment(
            value: mode,
            icon: Icon(icons[mode], semanticLabel: labels[mode]),
            tooltip: labels[mode],
          ),
      ],
      selected: {value},
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
  }
}

/// The bed time of the mascot. A tap asks for the start, then the end.
class _BedTimeTile extends ConsumerWidget {
  const _BedTimeTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final bedTime = ref.watch(bedTimeProvider);
    return SettingsTile(
      title: l10n.settingsBedTime,
      subtitle: bedTime.isNever
          ? l10n.settingsBedTimeNever
          : l10n.settingsBedTimeRange(
              bedTime.start.format(context),
              bedTime.end.format(context),
            ),
      leading: const Icon(Icons.bedtime_outlined),
      showChevron: false,
      onTap: () async {
        final start = await showTimePicker(
          context: context,
          initialTime: bedTime.start,
          helpText: l10n.settingsBedTimeStart,
        );
        if (start == null || !context.mounted) return;
        final end = await showTimePicker(
          context: context,
          initialTime: bedTime.end,
          helpText: l10n.settingsBedTimeEnd,
        );
        if (end == null || !context.mounted) return;
        unawaited(
          ref.read(settingsProvider.notifier).updateBedTime((
            start: start,
            end: end,
          )),
        );
      },
    );
  }
}
