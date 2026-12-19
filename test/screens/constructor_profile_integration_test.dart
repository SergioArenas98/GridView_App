import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/app/router/entity_navigation.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/core/time/session_time.dart';
import 'package:gridview/features/calendar/presentation/grand_prix_detail_screen.dart';
import 'package:gridview/features/constructors/presentation/constructor_detail_screen.dart';
import 'package:gridview/features/constructors/presentation/red_horizon/constructor_facts.dart';
import 'package:gridview/features/drivers/presentation/driver_detail_screen.dart';
import 'package:gridview/features/shared/domain/entities/constructor.dart';
import 'package:gridview/features/shared/domain/entities/entity_profile.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/race_result.dart';
import 'package:gridview/features/shared/domain/entities/standing.dart';
import 'package:gridview/features/shared/domain/refresh_result.dart';

import '../support/entity_fixtures.dart';
import '../support/fake_entity_repository.dart';
import '../support/router_harness.dart';

final _profile = TeamProfile(
  constructor: const Constructor(id: 'test-team', name: 'Test Team'),
  season: 2026,
  standing: const ConstructorStanding(
    season: 2026,
    constructorId: 'test-team',
    position: 11,
    points: 0,
    wins: 0,
  ),
  lineup: [
    lineupMember(driverId: 'first', name: 'First Driver'),
    lineupMember(driverId: 'second', name: 'Second Driver', endRound: 12),
    lineupMember(
      driverId: 'third',
      name: 'Third Driver',
      startRound: 13,
      endRound: 13,
    ),
    lineupMember(driverId: 'fourth', name: 'Fourth Driver', startRound: 13),
  ],
  recentResults: const [
    ConstructorPublishedResult(
      round: 13,
      eventName: 'Belgian Grand Prix',
      session: SessionType.sprint,
      status: ResultStatus.provisional,
      entries: [
        RaceResultEntry(
          driverId: 'third',
          constructorId: 'test-team',
          driverName: 'Third Driver',
          points: 0,
          status: FinishStatus.dnf,
        ),
      ],
    ),
  ],
);

void main() {
  test(
    'round context retains each verified driver and does not assume two',
    () {
      const time = SessionTimePresenter(locale: 'en');
      final facts = ConstructorProfileFacts(_profile, time, round: 13);
      expect(facts.drivers.map((e) => e.driverId), [
        'first',
        'third',
        'fourth',
      ]);
      expect(
        facts.resultGroups[13]!.single.entries.single.status,
        FinishStatus.dnf,
      );
      final season = ConstructorProfileFacts(_profile, time);
      expect(season.drivers.length, 4);
      expect(season.driverRound(season.drivers.last), 13);
    },
  );

  testWidgets('a cached team keeps its drivers and opens the exact links', (
    tester,
  ) async {
    final router = await pumpApp(
      tester,
      disableAnimations: true,
      surfaceSize: const Size(411, 914),
      constructors: FakeConstructorRepository(
        profile: (season, id) => _profile,
        onRefreshDetail: (id, season) async => const RefreshFailure(
          ApiFailure(kind: ApiFailureKind.networkUnavailable),
        ),
      ),
    );
    unawaited(
      router.push(
        '/constructors/test-team',
        extra: const EntityNavigationOrigin('/', season: 2026, round: 13),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Team Details'), findsOneWidget);
    expect(find.text('P11'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(2));
    expect(find.text('Second Driver'), findsNothing);
    expect(find.text('Fourth Driver'), findsOneWidget);
    expect(find.text('DNF'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Drivers')).dy,
      lessThan(tester.getTopLeft(find.text('Recent results')).dy),
    );
    final driver = find.text('Third Driver').first;
    await tester.ensureVisible(driver);
    await tester.tap(driver);
    await tester.pumpAndSettle();
    final screen = tester.widget<DriverDetailScreen>(
      find.byType(DriverDetailScreen),
    );
    expect(screen.driverId, 'third');
    expect(screen.originRound, 13);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final result = find.text('Belgian Grand Prix');
    await tester.ensureVisible(result);
    await tester.tap(result);
    await tester.pumpAndSettle();
    final gp = tester.widget<GrandPrixDetailScreen>(
      find.byType(GrandPrixDetailScreen),
    );
    expect(
      (gp.season, gp.round, gp.resultSession),
      (2026, 13, SessionType.sprint),
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ConstructorDetailScreen), findsOneWidget);
    expect(result.hitTestable(), findsOneWidget);
  });
}
