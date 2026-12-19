import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/calendar/presentation/calendar_screen.dart';
import '../../features/calendar/presentation/grand_prix_detail_screen.dart';
import '../../features/circuits/presentation/circuit_detail_screen.dart';
import '../../features/constructors/presentation/constructor_detail_screen.dart';
import '../../features/drivers/presentation/driver_detail_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/settings/presentation/about_screen.dart';
import '../../features/settings/presentation/preference_screens.dart';
import '../../features/settings/presentation/red_horizon/settings_horizon.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/settings/presentation/whats_new_screen.dart';
import '../../features/shared/domain/entities/enums.dart';
import '../../features/shared/presentation/not_found_screen.dart';
import '../../features/standings/application/standings_state.dart';
import '../../features/standings/presentation/standings_screen.dart';
import 'app_shell.dart';
import 'entity_navigation.dart';
import 'route_names.dart';
import 'route_params.dart';
import 'route_paths.dart';
import 'shell_branch_resets.dart';

/// Builds the GridView router.
///
/// A [StatefulShellRoute] preserves the navigation stack and scroll state of the
/// three primary branches through the Capsule transition. Grand Prix detail and every
/// entity/Settings route open on the **root** navigator, above the shell, so the
/// active branch (and its scroll position) is preserved for the user to return
/// to. Unknown routes and invalid parameters resolve to a recoverable
/// not-found / invalid-route screen instead of throwing.
///
/// Navigator keys are created per call so that constructing several routers in a
/// single widget-test frame never collides on a shared [GlobalKey]. Production
/// builds the router exactly once.
///
/// [initialLocation] is exposed for tests and deep-link entry points.
GoRouter buildGridViewRouter({String initialLocation = RoutePaths.home}) {
  final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
    debugLabel: 'gv-root',
  );
  final GlobalKey<NavigatorState> homeNavigatorKey = GlobalKey<NavigatorState>(
    debugLabel: 'gv-home',
  );
  final GlobalKey<NavigatorState> calendarNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'gv-calendar');
  final GlobalKey<NavigatorState> standingsNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'gv-standings');
  final ShellBranchResets branchResets = ShellBranchResets();

  return GoRouter(
    initialLocation: initialLocation,
    navigatorKey: rootNavigatorKey,
    errorBuilder: (BuildContext context, GoRouterState state) =>
        const NotFoundScreen(),
    routes: <RouteBase>[
      StatefulShellRoute(
        navigatorContainerBuilder: (_, shell, children) =>
            PrimaryNavigatorStack(
              index: shell.currentIndex,
              children: children,
            ),
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell navigationShell,
            ) => AppShell(
              navigationShell: navigationShell,
              branchResets: branchResets,
            ),
        branches: <StatefulShellBranch>[
          // --- Home branch ---
          StatefulShellBranch(
            navigatorKey: homeNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: RoutePaths.home,
                name: RouteNames.home,
                builder: (_, _) => const HomeScreen(),
              ),
            ],
          ),

          // --- Atlas branch (existing Calendar URLs) ---
          StatefulShellBranch(
            navigatorKey: calendarNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: RoutePaths.calendar,
                name: RouteNames.calendar,
                builder: (_, _) => const CalendarScreen(),
                routes: <RouteBase>[
                  // Grand Prix detail renders above the shell (root navigator)
                  // so back returns to the branch the user came from.
                  GoRoute(
                    path: RoutePaths.grandPrixRelative,
                    name: RouteNames.grandPrix,
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (BuildContext context, GoRouterState state) {
                      final int? season = RouteParams.season(
                        state.pathParameters['season'],
                      );
                      final int? round = RouteParams.round(
                        state.pathParameters['round'],
                      );
                      if (season == null || round == null) {
                        return const NotFoundScreen(
                          kind: NotFoundKind.invalidParameters,
                        );
                      }
                      return GrandPrixDetailScreen(
                        season: season,
                        round: round,
                        showResults:
                            state.uri.queryParameters['section'] == 'results',
                        resultSession:
                            state.uri.queryParameters['session'] == 'sprint'
                            ? SessionType.sprint
                            : SessionType.race,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          // --- Standings branch ---
          // The branch root is season-agnostic: no season is encoded in the
          // router. The season-specific routes remain for deep links.
          StatefulShellBranch(
            navigatorKey: standingsNavigatorKey,
            initialLocation: RoutePaths.standings,
            routes: <RouteBase>[
              GoRoute(
                path: RoutePaths.standings,
                name: RouteNames.standings,
                // Season- and championship-agnostic: the screen resolves the
                // locally current season and defaults to Drivers on the first
                // visit of an application session.
                builder: (_, _) => const StandingsScreen(),
              ),
              GoRoute(
                path: RoutePaths.standingsDriversPattern,
                name: RouteNames.standingsDrivers,
                builder: (BuildContext context, GoRouterState state) =>
                    _standings(
                      context,
                      state,
                      StandingsChampionship.drivers,
                      branchResets,
                    ),
              ),
              GoRoute(
                path: RoutePaths.standingsConstructorsPattern,
                name: RouteNames.standingsConstructors,
                builder: (BuildContext context, GoRouterState state) =>
                    _standings(
                      context,
                      state,
                      StandingsChampionship.constructors,
                      branchResets,
                    ),
              ),
            ],
          ),
        ],
      ),

      // Retired discovery links resolve to the equivalent primary surface.
      GoRoute(
        path: RoutePaths.explore,
        name: RouteNames.explore,
        redirect: (_, _) => RoutePaths.standings,
      ),
      GoRoute(
        path: RoutePaths.exploreDriversPattern,
        name: RouteNames.exploreDrivers,
        redirect: (_, _) => RoutePaths.standings,
      ),
      GoRoute(
        path: RoutePaths.exploreTeamsPattern,
        name: RouteNames.exploreTeams,
        redirect: (_, _) => RoutePaths.standings,
      ),
      GoRoute(
        path: RoutePaths.exploreCircuitsPattern,
        name: RouteNames.exploreCircuits,
        redirect: (_, _) => RoutePaths.calendar,
      ),

      // --- Root-level detail + Settings routes (above the shell) ---
      // Each detail route carries only the stable entity id. The season context
      // travels as typed navigation metadata (`EntityNavigationOrigin`), so a
      // historical origin keeps its exact season and a deep link (which carries
      // none) resolves the current season locally.
      GoRoute(
        path: RoutePaths.driverPattern,
        name: RouteNames.driver,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) {
          final String? id = RouteParams.entityId(
            state.pathParameters['driverId'],
          );
          if (id == null) {
            return const NotFoundScreen(kind: NotFoundKind.invalidParameters);
          }
          return DriverDetailScreen(
            driverId: id,
            originSeason: _originSeason(state),
            originRound: switch (state.extra) {
              EntityNavigationOrigin(:final round) => round,
              _ => null,
            },
          );
        },
      ),
      GoRoute(
        path: RoutePaths.constructorPattern,
        name: RouteNames.constructor,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) {
          final String? id = RouteParams.entityId(
            state.pathParameters['constructorId'],
          );
          if (id == null) {
            return const NotFoundScreen(kind: NotFoundKind.invalidParameters);
          }
          return ConstructorDetailScreen(
            constructorId: id,
            originSeason: _originSeason(state),
            originRound: switch (state.extra) {
              EntityNavigationOrigin(:final round) => round,
              _ => null,
            },
          );
        },
      ),
      GoRoute(
        path: RoutePaths.circuitPattern,
        name: RouteNames.circuit,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) {
          final String? id = RouteParams.entityId(
            state.pathParameters['circuitId'],
          );
          if (id == null) {
            return const NotFoundScreen(kind: NotFoundKind.invalidParameters);
          }
          return CircuitDetailScreen(
            circuitId: id,
            originSeason: _originSeason(state),
          );
        },
      ),
      // Settings and every one of its sub-screens live on the root navigator.
      // The preference and Acknowledgements routes keep their URLs and present
      // the approved Red Horizon dialogs over Settings.
      // Settings is therefore never a shell branch: opening it leaves the active
      // primary branch — and its scroll position — exactly as the user left it,
      // and back walks down through the Settings stack to that same origin.
      GoRoute(
        path: RoutePaths.settings,
        name: RouteNames.settings,
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const SettingsScreen(),
        routes: <RouteBase>[
          GoRoute(
            path: RoutePaths.settingsLanguageRelative,
            name: RouteNames.settingsLanguage,
            parentNavigatorKey: rootNavigatorKey,
            pageBuilder: (_, GoRouterState state) => SettingsDialogPage<void>(
              key: state.pageKey,
              name: state.name,
              child: const LanguageSettingsScreen(),
            ),
          ),
          GoRoute(
            path: RoutePaths.settingsThemeRelative,
            name: RouteNames.settingsTheme,
            parentNavigatorKey: rootNavigatorKey,
            pageBuilder: (_, GoRouterState state) => SettingsDialogPage<void>(
              key: state.pageKey,
              name: state.name,
              child: const ThemeSettingsScreen(),
            ),
          ),
          GoRoute(
            path: RoutePaths.settingsTimeRelative,
            name: RouteNames.settingsTime,
            parentNavigatorKey: rootNavigatorKey,
            pageBuilder: (_, GoRouterState state) => SettingsDialogPage<void>(
              key: state.pageKey,
              name: state.name,
              child: const TimeDisplaySettingsScreen(),
            ),
          ),
          GoRoute(
            path: RoutePaths.settingsWhatsNewRelative,
            name: RouteNames.settingsWhatsNew,
            parentNavigatorKey: rootNavigatorKey,
            builder: (_, _) => const WhatsNewScreen(),
          ),
          // Retired screens. Their credits moved into App information; the
          // others have no successor. An old link lands somewhere sensible
          // instead of on the not-found page.
          GoRoute(
            path: 'acknowledgements',
            parentNavigatorKey: rootNavigatorKey,
            redirect: (_, _) => RoutePaths.settingsAbout,
          ),
          GoRoute(
            path: 'data',
            parentNavigatorKey: rootNavigatorKey,
            redirect: (_, _) => RoutePaths.settingsWhatsNew,
          ),
          GoRoute(
            path: 'privacy',
            parentNavigatorKey: rootNavigatorKey,
            redirect: (_, _) => RoutePaths.settings,
          ),
          GoRoute(
            path: RoutePaths.settingsAboutRelative,
            name: RouteNames.settingsAbout,
            parentNavigatorKey: rootNavigatorKey,
            pageBuilder: (_, GoRouterState state) => SettingsDialogPage<void>(
              key: state.pageKey,
              name: state.name,
              child: const AboutSettingsScreen(),
            ),
          ),
        ],
      ),
    ],
  );
}

/// The season context an entity route was opened with, or `null` for a deep
/// link. Runtime-only metadata: it is never parsed from the URL and never
/// substituted by a hardcoded year.
int? _originSeason(GoRouterState state) {
  final Object? extra = state.extra;
  return extra is EntityNavigationOrigin ? extra.season : null;
}

Widget _standings(
  BuildContext context,
  GoRouterState state,
  StandingsChampionship championship,
  ShellBranchResets branchResets,
) {
  final int? season = RouteParams.season(state.pathParameters['season']);
  if (season == null) {
    // The invalid route is shown inside the Standings branch, which would
    // keep it as the branch's location. While it is mounted the page reports
    // itself to the shell, so leaving through another tab and coming back
    // opens Standings at its initial location (NF-03). "Go to Home" also
    // asks for that reset explicitly (NF-02).
    return ShellBranchInvalidPage(
      resets: branchResets,
      child: NotFoundScreen(
        kind: NotFoundKind.invalidParameters,
        onGoHome: () {
          // The branch the screen is shown in, read from the shell rather
          // than duplicated as a constant, so a branch reorder cannot reset
          // the wrong one.
          final int? branch = StatefulNavigationShell.maybeOf(
            context,
          )?.currentIndex;
          if (branch != null) branchResets.request(branch);
          GoRouter.of(context).go(RoutePaths.home);
        },
      ),
    );
  }
  return StandingsScreen(championship: championship, season: season);
}
