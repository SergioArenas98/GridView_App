import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gridview/core/theme/red_horizon/adaptive_capsule.dart';
import 'package:gridview/core/theme/red_horizon/data_state.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/shared/domain/entities/calendar_entry.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/sync_state.dart';

import '../support/a11y_harness.dart';
import '../support/component_harness.dart';
import '../support/domain_fixtures.dart';
import '../support/fake_repository.dart';
import '../support/router_harness.dart';

/// Cross-screen accessibility coverage: reading order (B1), the semantic flags
/// the shared states and controls must carry (B3), and the three Home module
/// states (B6).
///
/// Reading order is asserted as a sequence of landmarks rather than as a dump
/// of every internal node: a snapshot of the whole tree fails whenever a screen
/// changes its layout at all, which teaches nobody anything and trains everyone
/// to re-bless it. What must not silently change is that the Standings title is
/// read before the championship selector, which is read before the first row.
void main() {
  const Size tall = Size(390, 1600);

  /// The Primer V2 Home (Step 55C.1) is a longer page than the legacy one; a
  /// surface that lays out every section keeps all of them in the tree.
  const Size homeTall = Size(390, 3600);

  Future<void> open(WidgetTester tester, String location) => pumpApp(
    tester,
    initialLocation: location,
    surfaceSize: location == '/' ? homeTall : tall,
    disableAnimations: true,
  );

  group('B1 reading order', () {
    final Map<String, (String, List<String>)> families =
        <String, (String, List<String>)>{
          // Red Horizon retired the Primer reading orders of Home, Calendar
          // (Season Atlas), Grand Prix (Race Weekend), both Standings tables,
          // Driver detail and Team detail. Their new orders are validated in
          // the deferred accessibility phase (GridView_Red_Horizon_Integration,
          // "Deferred accessibility checks"), not re-baselined here.
          'Circuit detail': (
            '/circuits/spa-francorchamps',
            <String>[
              'Back',
              'Circuit Details',
              'Circuit de Spa-Francorchamps',
              'Belgian Grand Prix',
              'Locate in Season Atlas',
            ],
          ),
          'Settings': (
            '/settings',
            <String>[
              'Settings',
              'Appearance',
              'Language',
              'Time display',
              'Acknowledgements',
              'No privacy policy is configured',
              "What's new",
            ],
          ),
          'Settings language': (
            '/settings/language',
            <String>['Language', 'System default', 'Español', 'Close'],
          ),
          'Settings theme': (
            '/settings/theme',
            <String>['Appearance', 'System', 'Dark', 'Light', 'Close'],
          ),
          'Settings time': (
            '/settings/time',
            <String>[
              'Time display',
              'Device time',
              'Event time',
              'Both',
              'Close',
            ],
          ),
          // The information screens merge their whole field list into one
          // node, so the landmarks here are node-granular rather than
          // field-granular: the order that matters is back, title, then the
          // content.
          'Settings whats new': (
            '/settings/whats-new',
            <String>['Back', "What's new", 'Coming soon', '2.0.0', '1.2.1'],
          ),
          'Settings about': (
            '/settings/about',
            <String>[
              'Acknowledgements',
              'Jolpica F1',
              'Terms of use',
              'Natural Earth',
              'Tomislav Bacinger',
              'independent application',
              'Licences and notices',
              'Close',
            ],
          ),
        };

    families.forEach((String family, (String, List<String>) spec) {
      final (String location, List<String> landmarks) = spec;
      testWidgets('$family reads its landmarks in order', (
        WidgetTester tester,
      ) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        await open(tester, location);

        expectReadingOrder(tester, landmarks);
        handle.dispose();
      });
    });

    testWidgets('every screen family is covered', (WidgetTester tester) async {
      // A guard against a family being quietly dropped from the table above
      // (seven Red Horizon families are deferred; see the note above).
      expect(families, hasLength(7));
    });
  });

  group('B3 semantic flags on shared states and controls', () {
    testWidgets('a bottom-navigation destination is a button, and the current '
        'one is selected', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await open(tester, '/calendar');

      // The Adaptive Capsule: each destination is one button node.
      Finder destination(String label) => find.descendant(
        of: find.byType(AdaptiveCapsule),
        matching: find.byTooltip(label),
      );
      expect(
        tester.getSemantics(destination('Atlas')),
        isSemantics(label: 'Atlas', isButton: true, isSelected: true),
      );
      expect(
        tester.getSemantics(destination('Home')),
        isSemantics(label: 'Home', isButton: true, isSelected: false),
      );
      handle.dispose();
    });

    testWidgets('the championship selector flags the selected segment', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await open(tester, '/standings/constructors/2026');

      // The Standings Tower's championship control.
      final List<SemanticsData> options = semanticsDataList(
        tester,
      ).where((SemanticsData d) => d.label.endsWith(' championship')).toList();
      expect(options.map((SemanticsData d) => d.label), <String>[
        'Drivers championship',
        'Constructors championship',
      ]);
      for (final SemanticsData option in options) {
        expect(option.flagsCollection.isButton, isTrue);
        expect(
          option.flagsCollection.isSelected,
          option.label.startsWith('Constructors')
              ? Tristate.isTrue
              : Tristate.isFalse,
        );
      }
      handle.dispose();
    });

    testWidgets('a preference option is a checked member of a mutually '
        'exclusive group', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await open(tester, '/settings/theme');

      // The Red Horizon choices are Material radio rows in a dialog; the row
      // value under the barrier also reads "Dark", so the dialog is the scope.
      Finder option(String label) =>
          find.descendant(of: find.byType(Dialog), matching: find.text(label));
      expect(
        tester.getSemantics(option('Dark')),
        isSemantics(
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(option('Light')),
        isSemantics(isChecked: false, isInMutuallyExclusiveGroup: true),
      );
      handle.dispose();
    });

    testWidgets('a settings row is a button carrying its whole name', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await open(tester, '/settings');

      expect(
        tester.getSemantics(find.text('Language')),
        isSemantics(isButton: true),
      );
      handle.dispose();
    });

    // Retired with the Primer Grand Prix: "an empty state on a real screen is
    // one live region with a heading title". Race Weekend states an unavailable
    // classification inside its session panel, without a live region; the
    // deferred accessibility phase decides whether it should announce.

    testWidgets('a section header is a heading', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await open(tester, '/calendar/2026/13');

      final Iterable<String> headingLabels = headings(
        tester,
      ).map((SemanticsData d) => d.label);
      // Red Horizon Race Weekend: the bar title and the event name are
      // headings (its Sessions and Results section titles were retired).
      for (final String title in <String>[
        'Race Weekend',
        'Belgian Grand Prix',
      ]) {
        expect(
          headingLabels.any((String label) => label.contains(title)),
          isTrue,
          reason:
              '"$title" must be reachable as a heading; '
              'headings were $headingLabels',
        );
      }
      handle.dispose();
    });

    testWidgets('a loading screen is one live region and nothing is a '
        'heading below it', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        initialLocation: '/standings/drivers/2026',
        surfaceSize: tall,
        disableAnimations: true,
        standings: FakeStandingsRepository(),
        syncMetadata: (String key) => null,
      );

      final List<SemanticsData> regions = liveRegions(tester);
      expect(regions, hasLength(1));
      expect(regions.single.label, 'Loading');
      handle.dispose();
    });

    testWidgets('an offline notice is a live region carrying its message '
        'once', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        initialLocation: '/calendar',
        surfaceSize: tall,
        disableAnimations: true,
        // Synced, but past its freshness horizon, so the cached-data notice is
        // the state under test rather than a first load.
        syncMetadata: (String key) => syncedMetadata(
          key,
          lastSuccessAt: DateTime.utc(2026, 7, 1),
          staleAfter: DateTime.utc(2026, 7, 2),
        ),
      );

      // The Season Atlas uses the Red Horizon data notice.
      expect(find.byType(HorizonDataNotice), findsOneWidget);
      final String message = tester
          .widget<HorizonDataNotice>(find.byType(HorizonDataNotice))
          .message;
      expect(labelOccurrences(tester, message), 1);
      expect(
        liveRegions(
          tester,
        ).where((SemanticsData d) => d.label.contains(message)),
        hasLength(1),
      );
      handle.dispose();
    });

    testWidgets('an informative image is flagged as an image and named once', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpComponent(
        tester,
        const SizedBox(
          width: 120,
          child: GvRemoteImage(
            request: null,
            aspectRatio: 1,
            logicalWidth: 120,
            semanticLabel: 'Portrait of Max Verstappen',
          ),
        ),
      );

      final SemanticsData data = nodeLabelled(
        tester,
        'Portrait of Max Verstappen',
      );
      expect(data.flagsCollection.isImage, isTrue);
      expect(labelOccurrences(tester, 'Portrait of Max Verstappen'), 1);
      handle.dispose();
    });

    testWidgets('a decorative image contributes no semantics at all', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpComponent(
        tester,
        const SizedBox(
          width: 120,
          child: GvRemoteImage(
            request: null,
            aspectRatio: 1,
            logicalWidth: 120,
            decorative: true,
          ),
        ),
      );

      expect(renderedLabels(tester), isEmpty);
      expect(
        semanticsDataList(
          tester,
        ).where((SemanticsData d) => d.flagsCollection.isImage),
        isEmpty,
      );
      handle.dispose();
    });
  });

  group('B6 Home module states', () {
    /// Metadata streams that are open but have emitted nothing, so the module's
    /// materialization record is genuinely still being read.
    ({
      Stream<ResourceSyncState?> Function(String key) streams,
      void Function() close,
    })
    pending() {
      final Map<String, StreamController<ResourceSyncState?>> controllers =
          <String, StreamController<ResourceSyncState?>>{};
      return (
        streams: (String key) => controllers
            .putIfAbsent(key, StreamController<ResourceSyncState?>.broadcast)
            .stream,
        close: () {
          for (final StreamController<ResourceSyncState?> c
              in controllers.values) {
            c.close();
          }
        },
      );
    }

    Future<void> pumpHome(
      WidgetTester tester, {
      List<CalendarEntry>? upcoming,
      ResourceSyncState? Function(String key)? syncMetadata,
      Stream<ResourceSyncState?> Function(String key)? syncMetadataStream,
    }) => pumpApp(
      tester,
      surfaceSize: homeTall,
      disableAnimations: true,
      syncMetadata: syncMetadata,
      syncMetadataStream: syncMetadataStream,
      repository: FakeRaceWeekendRepository(
        dashboard: homeDashboardFixture(upcoming: upcoming),
        home: homeViewFixture(),
        calendar: (int season) => calendarFixture(season: season),
        grandPrix: (int season, int round) =>
            grandPrixDetailFixture(season, round),
      ),
    );

    testWidgets('resolving asserts nothing about stored data and adds no live '
        'region of its own', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final ({
        Stream<ResourceSyncState?> Function(String key) streams,
        void Function() close,
      })
      records = pending();
      addTearDown(records.close);

      await pumpHome(
        tester,
        upcoming: const <CalendarEntry>[],
        syncMetadataStream: records.streams,
      );

      // The section header is still read; the module below it says nothing,
      // because nothing is known yet.
      expect(labelOccurrences(tester, 'Upcoming events'), 1);
      expect(labelOccurrences(tester, 'No upcoming events'), 0);
      expect(labelOccurrences(tester, 'Upcoming events unavailable'), 0);
      expect(
        liveRegions(tester),
        isEmpty,
        reason: 'a module that knows nothing yet must not announce a state',
      );
      handle.dispose();
    });

    testWidgets('unavailable announces its own copy exactly once', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpHome(
        tester,
        upcoming: const <CalendarEntry>[],
        syncMetadata: unmaterialized(<String>{'calendar:2026'}),
      );

      expect(labelOccurrences(tester, 'Upcoming events unavailable'), 1);
      expect(labelOccurrences(tester, 'No upcoming events'), 0);
      handle.dispose();
    });

    testWidgets('available-empty under Next Grand Prix omits the section and '
        'announces nothing (HM-01)', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpHome(tester, upcoming: const <CalendarEntry>[]);

      expect(labelOccurrences(tester, 'Upcoming events'), 0);
      expect(labelOccurrences(tester, 'No upcoming events'), 0);
      expect(labelOccurrences(tester, 'Upcoming events unavailable'), 0);
      handle.dispose();
    });

    testWidgets('available-empty after the race announces its own, different '
        'copy exactly once', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        surfaceSize: homeTall,
        disableAnimations: true,
        repository: FakeRaceWeekendRepository(
          dashboard: homeDashboardFixture(
            focus: homeFocusFixture(status: EventStatus.completed),
            upcoming: const <CalendarEntry>[],
          ),
          home: homeViewFixture(),
          calendar: (int season) => calendarFixture(season: season),
          grandPrix: (int season, int round) =>
              grandPrixDetailFixture(season, round),
        ),
      );

      expect(labelOccurrences(tester, 'No upcoming events'), 1);
      expect(labelOccurrences(tester, 'Upcoming events unavailable'), 0);
      handle.dispose();
    });

    testWidgets('resolving into unavailable announces the new state once, not '
        'twice', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final Map<String, StreamController<ResourceSyncState?>> controllers =
          <String, StreamController<ResourceSyncState?>>{};
      addTearDown(() {
        for (final StreamController<ResourceSyncState?> c
            in controllers.values) {
          c.close();
        }
      });

      await pumpHome(
        tester,
        upcoming: const <CalendarEntry>[],
        syncMetadataStream: (String key) => controllers
            .putIfAbsent(key, StreamController<ResourceSyncState?>.broadcast)
            .stream,
      );
      expect(labelOccurrences(tester, 'Upcoming events unavailable'), 0);

      final ResourceSyncState? Function(String key) resolved = unmaterialized(
        <String>{'calendar:2026'},
      );
      for (final MapEntry<String, StreamController<ResourceSyncState?>> entry
          in controllers.entries) {
        entry.value.add(resolved(entry.key));
      }
      await tester.pumpAndSettle();

      expect(
        labelOccurrences(tester, 'Upcoming events unavailable'),
        1,
        reason: 'the resolved state is announced once, from one node',
      );
      handle.dispose();
    });
  });
}
