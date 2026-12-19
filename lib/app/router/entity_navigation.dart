import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'route_paths.dart';

/// Marker carried as a route's `extra` to record the location a detail screen
/// was opened from — i.e. the page directly beneath it — and the season context
/// the origin was showing.
///
/// It is runtime-only (never serialized), so a deep-linked detail screen simply
/// arrives with no origin and pushes normally, resolving the season locally.
/// Using a dedicated type keeps this bookkeeping unambiguous and separate from
/// any real route payload.
///
/// [season] exists because the public detail routes carry only a stable entity
/// id (`/drivers/:driverId`), while the detail resources are season-scoped. The
/// originating screen therefore hands over the exact season it was rendering —
/// a historical Standings route passes its own route season, Explore passes the
/// resolved current season — so a detail never has to guess or hardcode a year.
/// It stays optional: no origin simply means "resolve the current season".
@immutable
class EntityNavigationOrigin {
  const EntityNavigationOrigin(this.location, {this.season, this.round});

  final String location;

  /// The exact season the originating screen was showing, or `null` when the
  /// origin has no season context of its own.
  final int? season, round;
}

/// Navigation helpers for opening entity detail screens and Settings.
///
/// Entity screens link to related entities (driver → constructor, constructor →
/// driver, circuit → Grand Prix, …). Naive pushes would let a user build an
/// endless `A → B → A → B` stack. Per App Flow §11.3 / §12.3, when the target is
/// the page **directly beneath** the current one we return to it instead of
/// pushing a duplicate; otherwise we push.
///
/// This relies only on go_router's public API — `GoRouterState.of`, its `uri`
/// and `extra`, and `push`/`pop` — with no dependency on internal routing-match
/// types. Each push stamps the current location as the child's origin, so the
/// child can recognise an immediate loop back to it.
extension GridViewNavigation on BuildContext {
  /// Opens an entity/detail [location], collapsing an immediate back-and-forth
  /// loop into a `pop` so the stack never accumulates duplicate entity pages.
  ///
  /// [season] is the season context the caller is currently rendering; it is
  /// handed to the target so a season-scoped detail resource resolves the exact
  /// same season the user came from. Omitting it leaves the target to resolve
  /// the locally current season.
  void openEntity(String location, {int? season, int? round}) {
    final GoRouterState state = GoRouterState.of(this);
    final Object? origin = state.extra;
    if (origin is EntityNavigationOrigin &&
        Uri.parse(location).queryParameters['section'] != 'results' &&
        _samePath(origin.location, location)) {
      pop();
    } else {
      push(
        location,
        extra: EntityNavigationOrigin(
          state.uri.toString(),
          season: season,
          round: round,
        ),
      );
    }
  }

  /// Opens a primary-branch destination — a [location] that lives **inside**
  /// the bottom-navigation shell, such as a season's Standings table — from an
  /// entity page rendered above the shell.
  ///
  /// When this page was opened from exactly that location, the call returns
  /// to it with `pop`, so the table keeps its season, championship and scroll
  /// position. Otherwise it changes the active branch with `go`, as Home's
  /// own branch actions do; it never pushes a second shell destination above
  /// the entity page, which would duplicate the shell's branch navigators.
  /// Entity-to-entity links keep using [openEntity].
  void openBranchDestination(String location) {
    final Object? origin = GoRouterState.of(this).extra;
    if (origin is EntityNavigationOrigin &&
        _samePath(origin.location, location)) {
      pop();
    } else {
      go(location);
    }
  }

  /// The season context this route was opened with, or `null` for a deep link
  /// (or any origin that had no season of its own).
  int? get entityOriginSeason {
    final Object? origin = GoRouterState.of(this).extra;
    return origin is EntityNavigationOrigin ? origin.season : null;
  }

  /// Opens Settings above the current screen without changing the active
  /// primary branch (App Flow §13.3).
  ///
  /// A repeated tap can never stack a second Settings page: when Settings — or
  /// one of its sub-screens — is already the current route, the call is a no-op.
  void openSettings() {
    final String current = GoRouterState.of(this).uri.path;
    if (current == RoutePaths.settings ||
        current.startsWith('${RoutePaths.settings}/')) {
      return;
    }
    push(RoutePaths.settings);
  }
}

bool _samePath(String a, String b) => Uri.parse(a).path == Uri.parse(b).path;
