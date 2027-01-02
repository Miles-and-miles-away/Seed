import 'dart:async';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/ui_constants.dart';
import '../core/l10n/generated/app_localizations.dart';
import '../core/utils/app_logger.dart';
import '../features/actions/presentation/screens/action_history_screen.dart';
import '../features/actions/presentation/screens/action_log_screen.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import '../features/auth/presentation/screens/email_verification_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/register_screen.dart';
import '../features/challenge/presentation/screens/challenges_screen.dart';
import '../features/eco_fact/eco_fact.dart';
import '../features/energy/energy.dart';
import '../features/explore/explore.dart';
import '../features/fact_games/fact_games.dart';
import '../features/food/food.dart';
import '../features/garden/garden.dart';
import '../features/home/home.dart';
import '../features/mascot/mascot.dart';
import '../features/profile/profile.dart';
import '../features/progress/progress.dart';
import '../features/quiz/quiz.dart';
import '../features/sdg/sdg.dart';
import '../features/settings/presentation/screens/about_screen.dart';
import '../features/settings/presentation/screens/account_settings_screen.dart';
import '../features/settings/presentation/screens/feedback_screen.dart';
import '../features/settings/presentation/screens/language_settings_screen.dart';
import '../features/settings/presentation/screens/privacy_policy_screen.dart';
import '../features/settings/presentation/screens/reminders_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/settings/presentation/screens/terms_of_service_screen.dart';
import '../features/transport/transport.dart';
import '../shared/providers/analytics_providers.dart';
import '../shared/providers/notification_providers.dart';
import '../shared/services/analytics_service.dart';
import 'main_shell.dart';

part 'router.g.dart';

int _parseSdgGoalNumber(String? value) {
  final parsed = int.tryParse(value ?? '') ?? AppConstants.sdgMinGoal;
  return parsed.clamp(AppConstants.sdgMinGoal, AppConstants.sdgMaxGoal);
}

/// A route whose screen needs nothing from the router state.
///
/// Named after its path so Analytics screen_view reports read as
/// `settings`, not as route patterns like `:dateKey`.
GoRoute _route(
  String path,
  Widget child, {
  String? name,
  List<RouteBase> routes = const [],
}) => GoRoute(
  path: path,
  name: name ?? path.replaceFirst('/', ''),
  builder: (_, _) => child,
  routes: routes,
);

PlantKind? _plantKind(String? name) => PlantKind.values.asNameMap()[name];

/// Full-path routes for use at navigation call sites via [appRoutes].
///
/// Nested `GoRoute` declarations in this file still use relative path
/// literals (go_router requires this for child routes), but every
/// `context.push` / `context.go` should reference [appRoutes] so the
/// app has a single source of truth for navigation paths.
class AppRoutes {
  const AppRoutes._();

  // Top-level (accessible while unauthenticated)
  String get splash => '/';
  String get login => '/login';
  String get register => '/register';
  String get privacy => '/privacy';
  String get terms => '/terms';

  // Top-level (require authentication)
  String get emailVerification => '/verify-email';
  String get mascotSelection => '/mascot-selection';
  String get actionLog => '/log-action';
  String get transportCalculator => '/transport-calculator';
  String get foodCalculator => '/food-calculator';
  String get energyCalculator => '/energy-calculator';
  String get energyExplore => '/energy-explore';
  String get quiz => '/quiz';
  String get factPairs => '/fact-pairs';
  String get factRecall => '/fact-recall';

  /// Action log pre-filtered to a single [ActionCategory] name, used by the
  /// daily challenge card when the library lacks the action it names.
  String actionLogForCategory(String category) =>
      Uri(path: actionLog, queryParameters: {'category': category}).toString();

  /// Action log filtered to [category] with [actionId] shown first, used
  /// by the daily challenge card for the action it names. With [log] the
  /// action's log dialog opens too, for an action reminder's tap.
  String actionLogForAction(
    String category,
    String actionId, {
    bool log = false,
  }) => Uri(
    path: actionLog,
    queryParameters: {
      'category': category,
      'action': actionId,
      if (log) 'log': '1',
    },
  ).toString();

  /// Action log pre-filtered to one SDG, used by "View all actions" on the
  /// SDG detail screen.
  String actionLogForSdg(int goalNumber) =>
      Uri(path: actionLog, queryParameters: {'sdg': '$goalNumber'}).toString();

  // Main shell tabs
  String get home => '/home';
  String get progress => '/progress';
  String get progressEcoDex => '$progress?tab=$progressTabEcoDex';
  String get explore => '/explore';
  String get profile => '/profile';

  // Nested under explore
  String get garden => '/explore/garden';
  String gardenPlanting(PlantKind kind) => '$garden?plant=${kind.name}';
  String get gardenShop => '/explore/garden/shop';
  String gardenSeed(PlantKind kind) => '$gardenShop/seed/${kind.name}';

  // Nested under home
  String get dailyFact => '/home/daily-fact';
  String get challenges => '/home/challenges';
  String sdgDetail(int goalNumber) => '/home/sdg/$goalNumber';
  String dailyFactDetail(String dateKey) => '/home/daily-fact/$dateKey';

  /// Push, never go: a go leaves `/home` and resets the SDG carousel.
  String get mascot => '/home/mascot';

  /// Exists in debug builds only.
  String get mascotLab => '/home/mascot/lab';

  /// Exists in debug builds only.
  String get actionHistory => '/progress/history';

  // Nested under profile
  String get settings => '/profile/settings';
  String get settingsLanguage => '/profile/settings/language';
  String get settingsReminders => '/profile/settings/reminders';
  String get settingsAccount => '/profile/settings/account';
  String get settingsAbout => '/profile/settings/about';
  String get settingsFeedback => '/profile/settings/feedback';
}

/// Single shared instance for navigation call sites.
const appRoutes = AppRoutes._();

@riverpod
GoRouter router(Ref ref) {
  // A notification tapped while signed out must not open for whoever
  // signs in next.
  final tapped = ref.read(notificationServiceProvider).tappedRoute;
  void dropSignedOutTap() {
    final auth = ref.read(authStateChangesProvider);
    if (auth.hasValue && auth.value == null) tapped.value = null;
  }

  ref.onDispose(() => tapped.removeListener(dropSignedOutTap));
  tapped.addListener(dropSignedOutTap);

  // redirect reads authStateChangesProvider with ref.read (a watch would
  // recreate the router and reset the navigation stack on every auth
  // emission). read alone does not retain an autoDispose provider, so a
  // listen keeps it alive. Registered before the refresh stream
  // subscribes so the provider observes each auth event first and redirect
  // never reads a stale value.
  ref.listen(authStateChangesProvider, (_, _) => dropSignedOutTap());

  // Re-evaluates redirect on every auth event. Built once per provider
  // lifetime and disposed below so the Firebase subscription cannot leak.
  // userChanges() (not authStateChanges()) so email verification via
  // reload() re-runs the redirect and lets a verified user reach home.
  final refreshStream = GoRouterRefreshStream(
    ref.watch(firebaseAuthProvider).userChanges(),
  );

  final analyticsObserver = AnalyticsService.instance.observer;
  final routeKeyObserver = _RouteKeyObserver(ref.read(crashlyticsProvider));

  final router = GoRouter(
    initialLocation: appRoutes.splash,
    debugLogDiagnostics: kDebugMode,
    observers: [?analyticsObserver, routeKeyObserver],

    // Refresh router when auth state changes
    refreshListenable: refreshStream,

    routes: [
      // Splash / Loading screen
      _route(appRoutes.splash, const SplashScreen(), name: 'splash'),

      // Auth routes
      GoRoute(
        path: appRoutes.login,
        name: 'login',
        pageBuilder: (_, state) =>
            _LaunchPage(state, child: const LoginScreen()),
      ),
      _route(appRoutes.register, const RegisterScreen()),
      GoRoute(
        path: appRoutes.emailVerification,
        name: 'verify-email',
        pageBuilder: (_, state) =>
            _LaunchPage(state, child: const EmailVerificationScreen()),
      ),

      // Mascot selection (shown after signup if user has no mascot)
      _route(appRoutes.mascotSelection, const MascotSelectionScreen()),

      // Main app routes with bottom navigation
      StatefulShellRoute.indexedStack(
        pageBuilder: (_, state, navigationShell) => _LaunchPage(
          state,
          child: MainShell(navigationShell: navigationShell),
        ),
        branches: [
          // Home tab (index 0)
          StatefulShellBranch(
            routes: [
              _route(
                appRoutes.home,
                const HomeScreen(),
                routes: [
                  // SDG detail is nested under home
                  GoRoute(
                    path: 'sdg/:goalNumber',
                    name: 'sdg-detail',
                    builder: (_, state) {
                      final goalNumber = _parseSdgGoalNumber(
                        state.pathParameters['goalNumber'],
                      );
                      return SdgDetailScreen(goalNumber: goalNumber);
                    },
                  ),
                  // Daily eco-fact inbox nested under home
                  _route(
                    'daily-fact',
                    const EcoFactScreen(),
                    routes: [
                      GoRoute(
                        path: ':dateKey',
                        name: 'daily-fact-detail',
                        builder: (_, state) {
                          final dateKey = state.pathParameters['dateKey'] ?? '';
                          return EcoFactDetailScreen(dateKey: dateKey);
                        },
                      ),
                    ],
                  ),
                  // Multi-day challenges screen
                  _route('challenges', const ChallengesScreen()),
                  _route(
                    'mascot',
                    const MascotScreen(),
                    routes: [
                      if (kDebugMode)
                        _route(
                          'lab',
                          const MascotLabScreen(),
                          name: 'mascot-lab',
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),

          // Progress tab (index 1)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: appRoutes.progress,
                name: 'progress',
                builder: (_, state) => ProgressScreen(
                  initialTab: state.uri.queryParameters['tab'],
                ),
                routes: [
                  if (kDebugMode)
                    _route('history', const ActionHistoryScreen()),
                ],
              ),
            ],
          ),

          // Explore tab (index 2)
          StatefulShellBranch(
            routes: [
              _route(
                appRoutes.explore,
                const ExploreScreen(),
                routes: [
                  GoRoute(
                    path: 'garden',
                    name: 'garden',
                    builder: (_, state) => GardenScreen(
                      seed: _plantKind(state.uri.queryParameters['plant']),
                    ),
                    routes: [
                      _route(
                        'shop',
                        const GardenShopScreen(),
                        name: 'garden-shop',
                        routes: [
                          GoRoute(
                            path: 'seed/:kind',
                            name: 'garden-seed',
                            builder: (_, state) => GardenSeedScreen(
                              kind:
                                  _plantKind(state.pathParameters['kind']) ??
                                  PlantKind.sunflower,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),

          // Profile tab (index 3)
          StatefulShellBranch(
            routes: [
              _route(
                appRoutes.profile,
                const ProfileScreen(),
                routes: [
                  _route(
                    'settings',
                    const SettingsScreen(),
                    routes: [
                      _route('language', const LanguageSettingsScreen()),
                      _route('reminders', const RemindersScreen()),
                      _route('account', const AccountSettingsScreen()),
                      _route('about', const AboutScreen()),
                      _route('feedback', const FeedbackScreen()),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),

      // Action log: a primary nav destination reached via the centre Action
      // button (and contextual cards). NoTransitionPage makes entering and
      // leaving instant, matching the shell tabs' IndexedStack swap, instead
      // of sliding in as a pushed page and out to the edge on exit.
      GoRoute(
        path: appRoutes.actionLog,
        name: 'log-action',
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          name: state.name,
          child: ActionLogScreen(
            initialCategory: state.uri.queryParameters['category'],
            initialSdg: int.tryParse(state.uri.queryParameters['sdg'] ?? ''),
            initialActionId: state.uri.queryParameters['action'],
            logInitialAction: state.uri.queryParameters['log'] == '1',
          ),
        ),
      ),

      // Transport carbon calculator: educational tool pushed
      // full-screen from contextual entry points (Phase 8).
      _route(appRoutes.transportCalculator, const TransportCalculatorScreen()),

      // Food carbon calculator: educational tool pushed full-screen
      // from contextual entry points (Phase 8, Part 2).
      _route(appRoutes.foodCalculator, const FoodCalculatorScreen()),

      // Home energy calculator: teaching tool pushed full-screen from
      // contextual entry points (Phase 8, Part 3). Banks nothing.
      _route(appRoutes.energyCalculator, const EnergyCalculatorScreen()),

      // The two energy teaching surfaces promoted out of the
      // methodology page (decision E8): the ranked list of where energy
      // goes, and the higher-or-lower quiz over the same rows.
      _route(appRoutes.energyExplore, const EnergyExploreScreen()),
      _route(appRoutes.quiz, const HigherOrLowerScreen()),

      // Games over the user's unlocked eco-facts; bank nothing.
      _route(appRoutes.factPairs, const FactPairsScreen()),
      _route(appRoutes.factRecall, const FactRecallScreen()),

      // Legal documents - canonical paths, accessible unauthenticated so
      // the register screen can link to them before sign-up.
      _route(appRoutes.privacy, const PrivacyPolicyScreen()),
      _route(appRoutes.terms, const TermsOfServiceScreen()),
    ],

    // Redirect logic based on auth state
    redirect: (_, state) {
      final authState = ref.read(authStateChangesProvider);
      return authState.when(
        data: (user) {
          final currentPath = state.matchedLocation;
          final isOnAuthPage =
              currentPath == appRoutes.login ||
              currentPath == appRoutes.register;
          final isOnSplash = currentPath == appRoutes.splash;
          final isOnVerification = currentPath == appRoutes.emailVerification;
          final isOnPublicLegal =
              currentPath == appRoutes.privacy ||
              currentPath == appRoutes.terms;

          // Not logged in - allow auth pages and public legal docs only
          if (user == null) {
            return (isOnAuthPage || isOnPublicLegal) ? null : appRoutes.login;
          }

          // Logged in but email not verified (email/password users only)
          final isEmailPasswordUser = user.providerData.any(
            (p) => p.providerId == 'password',
          );
          if (!user.emailVerified && isEmailPasswordUser) {
            if (isOnVerification || isOnPublicLegal) return null;
            return appRoutes.emailVerification;
          }

          // Logged in and verified - bounce away from auth/splash pages
          if (isOnAuthPage || isOnSplash || isOnVerification) {
            return appRoutes.home;
          }

          return null;
        },
        loading: () {
          // Show splash while loading
          final isOnSplash = state.matchedLocation == appRoutes.splash;
          return isOnSplash ? null : appRoutes.splash;
        },
        error: (_, _) {
          // On error, redirect to login
          final isOnAuthPage =
              state.matchedLocation == appRoutes.login ||
              state.matchedLocation == appRoutes.register;
          return isOnAuthPage ? null : appRoutes.login;
        },
      );
    },

    // Error handling
    errorBuilder: (context, state) {
      appLogger.warning('No route for ${state.uri}');
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(AppLocalizations.of(context).routeNotFound),
              const SizedBox(height: spacingLg),
              FilledButton(
                onPressed: () => context.go(appRoutes.home),
                child: Text(AppLocalizations.of(context).routeNotFoundAction),
              ),
            ],
          ),
        ),
      );
    },
  );

  // Router first: GoRouter detaches from refreshStream in its dispose,
  // which must happen while the ChangeNotifier is still usable.
  ref.onDispose(() {
    router.dispose();
    refreshStream.dispose();
  });

  return router;
}

/// Records the current route as a Crashlytics custom key so crash reports
/// say which screen the user was on.
class _RouteKeyObserver extends NavigatorObserver {
  _RouteKeyObserver(this._crashlytics);

  final FirebaseCrashlytics _crashlytics;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _record(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _record(previousRoute);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _record(newRoute);

  void _record(Route<dynamic>? route) {
    final name = route?.settings.name;
    if (name != null) unawaited(_crashlytics.setCustomKey('route', name));
  }
}

/// A page that the splash redirects to. Behind the launch screen it opens
/// with no transition, so the first visible frame shows it in full.
class _LaunchPage extends MaterialPage<void> {
  _LaunchPage(GoRouterState state, {required super.child})
    : super(key: state.pageKey, name: state.name);

  @override
  Route<void> createRoute(BuildContext context) =>
      WidgetsBinding.instance.firstFrameRasterized
      ? super.createRoute(context)
      : _LaunchPageRoute(this);
}

class _LaunchPageRoute extends PageRoute<void>
    with MaterialRouteTransitionMixin<void> {
  _LaunchPageRoute(_LaunchPage page) : super(settings: page);

  @override
  Widget buildContent(BuildContext context) => (settings as _LaunchPage).child;

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  bool get maintainState => true;
}

/// Splash screen shown while determining auth state, and for a new user until
/// the account is ready.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.eco, size: 80, color: theme.colorScheme.primary),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

/// Helper class that notifies GoRouter when auth state changes.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
