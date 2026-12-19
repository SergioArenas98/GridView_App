import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/core/time/session_time.dart';
import 'package:gridview/features/calendar/presentation/grand_prix_detail_screen.dart';
import 'package:gridview/features/drivers/presentation/driver_detail_screen.dart';
import 'package:gridview/features/drivers/presentation/red_horizon/profile_facts.dart';
import 'package:gridview/features/shared/domain/entities/detail_views.dart';
import 'package:gridview/features/shared/domain/entities/driver.dart';
import 'package:gridview/features/shared/domain/entities/entity_profile.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/race_result.dart';
import 'package:gridview/features/shared/domain/refresh_result.dart';

import '../support/entity_fixtures.dart';
import '../support/fake_entity_repository.dart';
import '../support/router_harness.dart';

const _driver = Driver(id: 'driver-a', fullName: 'Alex Smith');

const _sprint = DriverPublishedResult(
  round: 13,
  eventName: 'Belgian Grand Prix',
  session: SessionType.sprint,
  status: ResultStatus.provisional,
  row: RaceResultEntry(
    driverId: 'driver-a',
    constructorId: 'past-team',
    points: 0,
    status: FinishStatus.dnf,
  ),
);

void main() {
  test('an exact round selects only overlapping race-driver teammates', () {
    final prior = participation(
      driverId: 'driver-a',
      constructorId: 'past-team',
      teamName: 'Past Team',
      endRound: 14,
      raceNumber: 20,
    );
    final active = participation(
      driverId: 'driver-a',
      constructorId: 'new-team',
      teamName: 'New Team',
      startRound: 16,
    );
    final mate = participation(
      driverId: 'mate',
      constructorId: 'past-team',
      endRound: 13,
    );
    final profile = DriverProfile(
      driver: _driver,
      season: 2026,
      participations: [active, prior],
      recentResults: const [_sprint],
    );
    final roster = [
      SeasonDriver(
        driver: const Driver(id: 'mate', fullName: 'Jamie Taylor'),
        entry: mate.entry,
      ),
    ];
    const time = SessionTimePresenter(locale: 'en');
    final atRace = DriverProfileFacts(profile, roster, time, round: 13);
    expect(atRace.affiliation?.constructorId, 'past-team');
    expect(atRace.number, '20');
    expect(atRace.teammates.single.driver.id, 'mate');
    final gap = DriverProfileFacts(profile, roster, time, round: 15);
    expect(gap.active, isNull);
    expect(gap.affiliation?.constructorId, 'past-team');
    expect(gap.number, isNull);
    expect(gap.teammates, isEmpty);
    final now = DriverProfileFacts(profile, roster, time, round: 21);
    expect(now.affiliation?.constructorId, 'new-team');
    expect(now.resultGroups[13]!.single.row.constructorId, 'past-team');
    expect(DriverProfileFacts(profile, roster, time).affiliation, isNull);
  });

  testWidgets(
    'a cached partial driver still opens the exact sprint result and restores on Back',
    (tester) async {
      final profile = DriverProfile(
        driver: _driver,
        season: 2026,
        recentResults: const [_sprint],
      );
      final repo = FakeDriverRepository(
        profile: (season, id) => profile,
        onRefreshDetail: (id, season) async => const RefreshFailure(
          ApiFailure(kind: ApiFailureKind.networkUnavailable),
        ),
      );
      await pumpApp(
        tester,
        initialLocation: '/drivers/driver-a',
        drivers: repo,
        disableAnimations: true,
        surfaceSize: const Size(411, 914),
      );
      expect(find.text('Driver Details'), findsOneWidget);
      expect(find.text('Alex\nSmith'), findsOneWidget);
      expect(find.textContaining('CAR'), findsNothing);
      expect(find.text('Driver information'), findsNothing);
      expect(find.textContaining('coverage may be partial'), findsOneWidget);
      expect(find.text('DNF'), findsOneWidget);
      expect(find.text('0 pts'), findsOneWidget);
      final recent = find.text('Belgian Grand Prix');
      await tester.ensureVisible(recent);
      await tester.tap(recent);
      await tester.pumpAndSettle();
      final gp = tester.widget<GrandPrixDetailScreen>(
        find.byType(GrandPrixDetailScreen),
      );
      expect(gp.showResults, true);
      expect(gp.round, 13);
      expect(gp.resultSession, SessionType.sprint);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(DriverDetailScreen), findsOneWidget);
      expect(recent.hitTestable(), findsOneWidget);
      expect(repo.collectionRefreshCount, 0);
    },
  );
}
