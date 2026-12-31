import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_performance/firebase_performance.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seed_app/core/utils/haptics.dart';

import '../core/l10n/generated/app_localizations.dart';
import '../core/theme/app_theme.dart';
import '../features/actions/presentation/providers/outbox_providers.dart';
import '../features/mascot/presentation/providers/mascot_providers.dart';
import '../features/settings/settings.dart';
import '../shared/providers/app_language_provider.dart';
import '../shared/providers/notification_providers.dart';
import '../shared/services/analytics_service.dart';
import 'launch_hold.dart';
import 'router.dart';

const _budouxLicenceAsset = 'assets/licences/budoux.txt';
const _fontLicenceAsset = 'assets/licences/mplus_rounded_1c.txt';

/// Adds the bundled code and fonts that are not pub packages (the BudouX
/// phrase model, M PLUS Rounded 1c) to the licences page.
void registerBundledLicences() {
  LicenseRegistry.addLicense(() async* {
    final budoux = await rootBundle.loadString(_budouxLicenceAsset);
    yield LicenseEntryWithLineBreaks(const ['BudouX'], budoux);
    final font = await rootBundle.loadString(_fontLicenceAsset);
    yield LicenseEntryWithLineBreaks(const ['M PLUS Rounded 1c'], font);
  });
}

class SeedApp extends ConsumerStatefulWidget {
  const SeedApp({super.key});

  @override
  ConsumerState<SeedApp> createState() => _SeedAppState();
}

class _SeedAppState extends ConsumerState<SeedApp> with WidgetsBindingObserver {
  late final LaunchHold _launch;

  @override
  void initState() {
    super.initState();
    _launch = LaunchHold(ref);
    WidgetsBinding.instance.addObserver(this);

    // Sync the collection toggle only on change. While settings load the
    // value is null, so hold the SDKs' persisted state rather than switching
    // an opted-out user back on for a moment. Each account switch passes
    // through null, so the next account's own choice is always applied.
    // The custom keys are crash triage context; they ride the toggle and
    // never hold per-user values, which would trip Crashlytics throttling.
    ref
      ..listenManual(
        userSettingsProvider.select(
          (s) => s.isLoading ? null : s.value?.analyticsEnabled,
        ),
        (_, on) {
          if (on == null) return;
          final collect = on && !kDebugMode;
          AnalyticsService.instance.setEnabled(enabled: on);
          FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(on);
          FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(collect);
          FirebasePerformance.instance.setPerformanceCollectionEnabled(collect);
        },
        fireImmediately: true,
      )
      ..listenManual(
        userSettingsProvider.select((s) => s.value?.hapticsEnabled),
        (_, on) => hapticsEnabled = on ?? true,
        fireImmediately: true,
      )
      ..listenManual(appLocaleProvider, (_, locale) {
        FirebaseCrashlytics.instance.setCustomKey(
          'locale',
          locale.toLanguageTag(),
        );
      }, fireImmediately: true)
      ..listenManual(languageSyncProvider, (_, _) {})
      ..listenManual(androidSdkProvider, (_, _) {})
      ..listenManual(reminderSchedulerProvider, (_, _) {})
      ..listenManual(activeSpeciesProvider, (_, species) {
        FirebaseCrashlytics.instance.setCustomKey(
          'species',
          species?.id ?? 'none',
        );
      }, fireImmediately: true);
  }

  @override
  void dispose() {
    _launch.end();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(actionOutboxProvider.notifier).drain(retryNow: true));
    }
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (locales != null) ref.read(osLocalesProvider.notifier).update(locales);
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final appLocale = ref.watch(appLocaleProvider);
    final themeSeed = ref.watch(activeSpeciesThemeSeedProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'Seed',
      debugShowCheckedModeBanner: false,

      // Disable Android 12+ stretch overscroll app-wide
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        overscroll: false,
      ),

      // Theme, seeded by the active mascot species
      theme: appTheme(Brightness.light, seedColor: themeSeed),
      darkTheme: appTheme(Brightness.dark, seedColor: themeSeed),
      themeMode: themeMode,
      // Behind the launch screen the user's colours apply at once.
      themeAnimationDuration: _launch.active
          ? Duration.zero
          : kThemeAnimationDuration,

      // Routing
      routerConfig: router,

      // Localization - the resolved app language, see currentLanguageProvider
      locale: appLocale,
      supportedLocales: appSupportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    );
  }
}
