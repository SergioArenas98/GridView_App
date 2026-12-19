import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/core/theme/red_horizon/data_state.dart';
import 'package:gridview/features/calendar/presentation/grand_prix_detail_screen.dart';
import 'package:gridview/features/calendar/presentation/weekend/command_cover.dart';
import 'package:gridview/features/shared/domain/entities/grand_prix_view.dart';
import 'package:gridview/features/shared/domain/refresh_result.dart';

import '../support/domain_fixtures.dart';
import '../support/fake_repository.dart';
import '../support/router_harness.dart';

/// The Grand Prix detail screen is a long scrolling page (hero, weekend facts,
/// the full session schedule and the classifications). These tests assert on
/// content across the whole page, so they use a tall surface instead of
/// scrolling step by step — nothing about the assertions is relaxed.
const Size _tallDetail = Size(400, 1600);

void main() {
  // The Home dashboard's own states, navigation, accessibility and offline
  // behaviour are covered in full by `home_widget_test.dart`; what remains here
  // is the Home -> Grand Prix hand-off and the Grand Prix screen itself.
  group('Home -> Grand Prix detail', () {
    testWidgets('opens Grand Prix detail from the Home hero', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, surfaceSize: _tallDetail);
      // Home also offers the action on the latest-result card, so the hero is
      // addressed by its own key.
      await tester.tap(find.byKey(const ValueKey<String>('home-hero-open')));
      await tester.pumpAndSettle();

      expect(find.byType(GrandPrixDetailScreen), findsOneWidget);
      expect(find.byType(CommandCover), findsOneWidget);
    });
  });

  group('Grand Prix detail states', () {
    testWidgets('opens directly via deep link with ordered sessions', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/calendar/2026/13',
        surfaceSize: _tallDetail,
      );

      expect(find.byType(GrandPrixDetailScreen), findsOneWidget);
      final cover = tester.widget<CommandCover>(find.byType(CommandCover));
      expect(cover.link.facts.sessions.map((session) => session.name), [
        'Practice 1',
        'Sprint Qualifying',
        'Sprint',
        'Qualifying',
        'Race',
      ]);
    });

    testWidgets('a missing Grand Prix shows a controlled not-found state', (
      WidgetTester tester,
    ) async {
      final FakeRaceWeekendRepository repo = FakeRaceWeekendRepository(
        grandPrixStream: (int s, int r) =>
            Stream<GrandPrixDetailView?>.value(null),
        onRefreshGrandPrix: (int s, int r) async =>
            const RefreshFailure(ApiFailure(kind: ApiFailureKind.notFound)),
      );
      await pumpApp(
        tester,
        repository: repo,
        initialLocation: '/calendar/2026/22',
        disableAnimations: true,
      );

      expect(find.text('Grand Prix not found'), findsOneWidget);
    });

    testWidgets('works offline from cached detail even if refresh fails', (
      WidgetTester tester,
    ) async {
      final FakeRaceWeekendRepository repo = FakeRaceWeekendRepository(
        grandPrix: (int s, int r) => grandPrixDetailFixture(s, r),
        onRefreshGrandPrix: (int s, int r) async => const RefreshFailure(
          ApiFailure(kind: ApiFailureKind.networkUnavailable),
        ),
      );
      await pumpApp(
        tester,
        repository: repo,
        initialLocation: '/calendar/2026/13',
        disableAnimations: true,
        surfaceSize: _tallDetail,
      );

      expect(find.byType(CommandCover), findsOneWidget);
      expect(find.byType(HorizonDataNotice), findsOneWidget);
    });
  });
}
