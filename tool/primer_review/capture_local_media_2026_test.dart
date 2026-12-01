// Local visual evaluation of the accepted 2026 candidate media.
//
//   GRIDVIEW_MEDIA_WORKSPACE=<workspace> \
//     flutter test --no-pub tool/primer_review/capture_local_media_2026_test.dart
//
// Renders the production screens with the operator's local candidate catalog
// (see local_media_collection.dart): the Drivers and Constructors standings, the
// Calendar, and every Driver, Constructor and Grand Prix detail that has an
// accepted image. Captures go to build/primer-review/local-media-2026/ (ignored by
// Git). Sporting values (points, positions) are representative layout fixtures,
// not live results; names and seats come from the workspace identity snapshot.
// Without GRIDVIEW_MEDIA_WORKSPACE every capture is skipped.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gridview/app/router/entity_navigation.dart';
import 'package:gridview/app/router/route_paths.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/features/shared/domain/entities/calendar_entry.dart';
import 'package:gridview/features/shared/domain/entities/circuit.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/grand_prix.dart';
import 'package:gridview/features/shared/domain/entities/grand_prix_view.dart';
import 'package:gridview/features/shared/domain/entities/standing.dart';
import 'package:gridview/features/shared/domain/entities/standing_entry.dart';

import '../../test/support/domain_fixtures.dart';
import '../../test/support/entity_fixtures.dart';
import '../../test/support/fake_entity_repository.dart';
import '../../test/support/fake_repository.dart';
import '../../test/support/primer_fonts.dart';
import '../../test/support/router_harness.dart';
import 'local_media_collection.dart';

const String _out = 'build/primer-review/local-media-2026';
const int _season = 2026;
const Size _viewport = Size(390, 844);

// Representative team colours for layout review only.
const Map<String, String> _colors = <String, String>{
  'alpine': '#0093CC',
  'aston-martin': '#229971',
  'sauber': '#C0C0C0',
  'cadillac': '#8A8D8F',
  'ferrari': '#E8002D',
  'haas': '#B6BABD',
  'mclaren': '#FF8000',
  'mercedes': '#27F4D2',
  'racing-bulls': '#6692FF',
  'red-bull': '#3671C6',
  'williams': '#1868DB',
};

final LocalMediaCollection? _media = LocalMediaCollection.fromEnvironment();
final Object? _skip = _media == null
    ? 'GRIDVIEW_MEDIA_WORKSPACE is not set'
    : null;

Future<void> _fonts(WidgetTester tester) async {
  await loadArchivo(tester);
  final String root = Platform.environment['FLUTTER_ROOT']!;
  await tester.runAsync(() async {
    final FontLoader icons = FontLoader('MaterialIcons')
      ..addFont(
        File(
          '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
        ).readAsBytes().then(ByteData.sublistView),
      );
    await icons.load();
  });
}

/// Lets the real file decodes finish (they run in real async time).
Future<void> _settleImages(WidgetTester tester) async {
  bool pending() {
    final Iterable<Element> images = find.byType(RawImage).evaluate();
    return images.isEmpty ||
        images.any((Element e) => (e.widget as RawImage).image == null);
  }

  for (int frame = 0; frame < 60 && pending(); frame++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, String name, Size size) async {
  expect(tester.takeException(), isNull);
  final OffsetLayer layer =
      tester.binding.renderViews.single.debugLayer! as OffsetLayer;
  final double ratio = tester.view.devicePixelRatio;
  await tester.runAsync(() async {
    final ui.Image image = await layer.toImage(
      Rect.fromLTWH(0, 0, size.width * ratio, size.height * ratio),
    );
    final ByteData png = (await image.toByteData(
      format: ui.ImageByteFormat.png,
    ))!;
    image.dispose();
    Directory(_out).createSync(recursive: true);
    File('$_out/$name.png').writeAsBytesSync(png.buffer.asUint8List());
  });
}

Future<GoRouter> _pump(
  WidgetTester tester, {
  required String location,
  Size size = _viewport,
  AppThemePreference theme = AppThemePreference.dark,
  FakeStandingsRepository? standings,
  FakeRaceWeekendRepository? repository,
  FakeDriverRepository? drivers,
  FakeConstructorRepository? constructors,
}) async {
  final LocalMediaCollection media = _media!;
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  return pumpApp(
    tester,
    initialLocation: location,
    surfaceSize: size,
    padding: const EdgeInsets.symmetric(vertical: 24),
    disableAnimations: true,
    clock: DateTime.utc(_season, 7, 18, 12, 10),
    preferences: AppPreferences.defaults.copyWith(theme: theme),
    currentSeason: _season,
    standings: standings,
    repository: repository,
    drivers: drivers,
    constructors: constructors,
    syncMetadata: (String key) =>
        key.startsWith('standings:') ? null : syncedMetadata(key),
    mediaLoader: media.loader,
    seasonMedia: media.repository,
  );
}

FakeStandingsRepository _standings(LocalMediaCollection media) =>
    FakeStandingsRepository(
      drivers: (int season) => <DriverStandingEntry>[
        for (final (int i, LocalSeat seat) in media.portraitSeats.indexed)
          driverStandingEntry(
            season: season,
            order: i,
            position: i + 1,
            points: (media.portraitSeats.length - i) * 10.0,
            driverId: seat.driverId,
            driverName: seat.name,
            constructorId: seat.constructorId,
            constructorName: media.teamName(seat.constructorId),
            teamColor: _colors[seat.constructorId],
          ),
      ],
      constructors: (int season) => <ConstructorStandingEntry>[
        for (final (int i, String team) in media.carTeams.indexed)
          constructorStandingEntry(
            season: season,
            order: i,
            position: i + 1,
            points: (media.carTeams.length - i) * 20.0,
            constructorId: team,
            seasonName: media.teamName(team),
            stableName: media.teamName(team),
            teamColor: _colors[team],
          ),
      ],
    );

FakeRaceWeekendRepository _weekends(LocalMediaCollection media) {
  GrandPrix event(LocalRound r) => GrandPrix(
    id: '$_season-${r.circuitId}',
    season: _season,
    round: r.round,
    eventSlug: r.name.toLowerCase().replaceAll(' ', '-'),
    name: r.name,
    circuitId: r.circuitId,
    status: EventStatus.scheduled,
    format: WeekendFormat.standard,
    timezone: 'UTC',
    sessions: const [],
    hasResults: false,
  );
  // The layout slots require the round's resolved circuit (local sporting
  // data); the review name is the circuit id in title case.
  Circuit circuit(LocalRound r) => Circuit(
    id: r.circuitId,
    name: r.circuitId
        .split('-')
        .map((String w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' '),
  );
  return FakeRaceWeekendRepository(
    calendar: (int season) => <CalendarEntry>[
      for (final LocalRound r in media.layoutRounds)
        calendarEntry(
          season: season,
          round: r.round,
          name: r.name,
          circuit: circuit(r),
        ),
    ],
    grandPrix: (int season, int round) {
      final LocalRound r = media.layoutRounds.firstWhere(
        (LocalRound r) => r.round == round,
      );
      return GrandPrixDetailView(grandPrix: event(r), circuit: circuit(r));
    },
  );
}

void main() {
  group('lists', () {
    for (final (String name, String location, double height)
        in <(String, String, double)>[
          ('standings-drivers', RoutePaths.standingsDrivers(_season), 2600),
          (
            'standings-constructors',
            RoutePaths.standingsConstructors(_season),
            1700,
          ),
          ('calendar', '/calendar', 3200),
        ]) {
      for (final AppThemePreference theme in <AppThemePreference>[
        AppThemePreference.dark,
        AppThemePreference.light,
      ]) {
        testWidgets('$name ${theme.name}', skip: _skip != null, (
          WidgetTester tester,
        ) async {
          await _fonts(tester);
          final Size size = Size(_viewport.width, height);
          await _pump(
            tester,
            location: location,
            size: size,
            theme: theme,
            standings: _standings(_media!),
            repository: _weekends(_media!),
          );
          await _settleImages(tester);
          await _capture(tester, '$name-${theme.name}', size);
          await _capture(tester, '$name-${theme.name}-viewport', _viewport);
        });
      }
    }
  });

  group('driver detail', () {
    for (final LocalSeat seat in _media?.portraitSeats ?? <LocalSeat>[]) {
      testWidgets(
        '${seat.driverId} ${seat.constructorId}',
        skip: _skip != null,
        (WidgetTester tester) async {
          await _fonts(tester);
          final LocalMediaCollection media = _media!;
          final GoRouter router = await _pump(
            tester,
            location: '/',
            drivers: FakeDriverRepository(
              profile: (int s, String id) => id != seat.driverId
                  ? null
                  : driverProfileFixture(
                      season: s,
                      driverId: seat.driverId,
                      name: seat.name,
                      shortCode: null,
                      permanentNumber: null,
                      nationality: null,
                      dateOfBirth: null,
                      placeOfBirth: null,
                      biography: null,
                      participations: [
                        participation(
                          season: s,
                          driverId: seat.driverId,
                          constructorId: seat.constructorId,
                          teamName: media.teamName(seat.constructorId),
                          teamColor: _colors[seat.constructorId],
                        ),
                      ],
                      standing: DriverStanding(
                        season: s,
                        driverId: seat.driverId,
                        constructorId: seat.constructorId,
                        position: 5,
                        points: 100,
                      ),
                    ),
            ),
          );
          unawaited(
            router.push(
              RoutePaths.driver(seat.driverId),
              extra: const EntityNavigationOrigin('/', season: _season),
            ),
          );
          await tester.pumpAndSettle();
          await _settleImages(tester);
          await _capture(
            tester,
            'driver-${seat.driverId}-${seat.constructorId}',
            _viewport,
          );
        },
      );
    }
  });

  group('constructor detail', () {
    for (final String team in _media?.carTeams ?? <String>[]) {
      testWidgets(team, skip: _skip != null, (WidgetTester tester) async {
        await _fonts(tester);
        final LocalMediaCollection media = _media!;
        final GoRouter router = await _pump(
          tester,
          location: '/',
          constructors: FakeConstructorRepository(
            profile: (int s, String id) => id != team
                ? null
                : teamProfileFixture(
                    season: s,
                    constructorId: team,
                    stableName: media.teamName(team),
                    seasonName: media.teamName(team),
                    nationality: null,
                    biography: null,
                    powerUnit: null,
                    teamPrincipal: null,
                    base: null,
                    chassis: null,
                    lineup: const [],
                  ),
          ),
        );
        unawaited(
          router.push(
            RoutePaths.constructor(team),
            extra: const EntityNavigationOrigin('/', season: _season),
          ),
        );
        await tester.pumpAndSettle();
        await _settleImages(tester);
        await _capture(tester, 'constructor-$team', _viewport);
      });
    }
  });

  group('grand prix detail', () {
    for (final LocalRound r in _media?.layoutRounds ?? <LocalRound>[]) {
      testWidgets('round ${r.round} ${r.circuitId}', skip: _skip != null, (
        WidgetTester tester,
      ) async {
        await _fonts(tester);
        await _pump(
          tester,
          location: RoutePaths.grandPrix(season: _season, round: r.round),
          repository: _weekends(_media!),
        );
        await _settleImages(tester);
        await _capture(
          tester,
          'gp-r${r.round.toString().padLeft(2, '0')}-${r.circuitId}',
          _viewport,
        );
      });
    }
  });
}
