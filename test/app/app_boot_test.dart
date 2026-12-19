import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/app/app.dart';
import 'package:gridview/app/environment/app_environment.dart';
import 'package:gridview/core/theme/red_horizon/adaptive_capsule.dart';
import 'package:gridview/features/home/presentation/home_screen.dart';
import 'package:gridview/features/shared/application/providers.dart';
import 'package:gridview/features/shared/domain/entities/sync_state.dart';
import 'package:gridview/l10n/app_localizations.dart';

import '../support/domain_fixtures.dart';
import '../support/fake_repository.dart';
import '../support/router_harness.dart';

void main() {
  testWidgets('app boots into the Home branch with the pill navigation', (
    WidgetTester tester,
  ) async {
    final FakeRaceWeekendRepository repo = defaultFakeRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeRepositoryProvider.overrideWithValue(repo),
          grandPrixRepositoryProvider.overrideWithValue(repo),
          clockProvider.overrideWithValue(() => DateTime.utc(2026, 7, 18, 12)),
          // Home is season-scoped and resolves its season from the local
          // database; these tests replace the data layer with fakes, so the
          // season is supplied directly rather than opening a database (whose
          // stream timers are incompatible with pumpAndSettle).
          currentSeasonResolverProvider.overrideWithValue(() async => 2026),
          currentSeasonProvider.overrideWith(
            (Ref ref) => Stream<int?>.value(2026),
          ),
          // Home reads each module's provenance from persisted metadata; the
          // record is supplied directly for the same reason.
          resourceSyncStateProvider.overrideWith(
            (Ref ref, String key) =>
                Stream<ResourceSyncState?>.value(syncedMetadata(key)),
          ),
          appEnvironmentProvider.overrideWithValue(AppEnvironment.development),
          usesMockDataProvider.overrideWithValue(false),
        ],
        child: const GridViewApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(AdaptiveCapsule), findsOneWidget);
    // The three Adaptive Capsule destinations are labelled; Explore is
    // retired.
    Finder destination(String label) => find.descendant(
      of: find.byType(AdaptiveCapsule),
      matching: find.text(label),
    );
    expect(destination('Home'), findsOneWidget);
    expect(destination('Atlas'), findsOneWidget);
    expect(destination('Standings'), findsOneWidget);
    expect(destination('Explore'), findsNothing);
  });

  test('Spanish localization translates the navigation labels', () async {
    final AppLocalizations es = await AppLocalizations.delegate.load(
      const Locale('es'),
    );
    expect(es.appTitle, 'GridView');
    expect(es.navHome, 'Inicio');
    expect(es.navStandings, 'Clasificaciones');
    expect(es.settingsTitle, 'Ajustes');
  });

  test('only English and Spanish are supported', () {
    expect(AppLocalizations.supportedLocales, const <Locale>[
      Locale('en'),
      Locale('es'),
    ]);
  });
}
