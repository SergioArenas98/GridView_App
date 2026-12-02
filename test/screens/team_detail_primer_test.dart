// Constructor Detail V1 in Dark and Light.
//
// Presentation only: route, origin season, line-up derivation and order,
// state, refresh and media contracts are the existing ones and are asserted
// here through the real router, providers and fakes. Every value is a test
// fixture; every name starting "Synthetic" is invented.
import '../support/runtime_breakdown.dart';

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gridview/core/api/errors/api_failure.dart';
import 'package:gridview/core/media/media_image_loader.dart';
import 'package:gridview/core/preferences/preference_values.dart';
import 'package:gridview/core/theme/theme.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/constructors/presentation/constructor_detail_screen.dart';
import 'package:gridview/features/constructors/presentation/widgets/team_lineup.dart';
import 'package:gridview/features/constructors/presentation/widgets/team_sections.dart';
import 'package:gridview/features/drivers/presentation/driver_detail_screen.dart';
import 'package:gridview/features/drivers/presentation/widgets/driver_detail_app_bar.dart';
import 'package:gridview/features/drivers/presentation/widgets/driver_detail_states.dart';
import 'package:gridview/features/shared/domain/entities/constructor.dart';
import 'package:gridview/features/shared/domain/entities/entity_profile.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/media.dart';
import 'package:gridview/features/shared/domain/entities/season_card.dart';
import 'package:gridview/features/shared/domain/entities/season_entry.dart';
import 'package:gridview/features/shared/domain/entities/standing.dart';
import 'package:gridview/features/shared/domain/entities/sync_state.dart';
import 'package:gridview/features/shared/domain/refresh_result.dart';
import 'package:gridview/features/shared/presentation/widgets/primer_detail_app_bar.dart';
import 'package:gridview/features/shared/presentation/widgets/primer_detail_notices.dart';
import 'package:gridview/features/shared/presentation/widgets/primer_detail_states.dart';
import 'package:gridview/features/standings/application/standings_state.dart';
import 'package:gridview/features/standings/presentation/standings_screen.dart';

import '../support/domain_fixtures.dart';
import '../support/entity_fixtures.dart';
import '../support/fake_entity_repository.dart';
import '../support/fake_repository.dart';
import '../support/media_fixtures.dart';
import '../support/primer_fonts.dart';
import '../support/router_harness.dart';
import '../support/synthetic_png.dart';

const String _team = '/constructors/alpine';

ResourceSyncState? _never(String key) => null;
ResourceSyncState? _stale(String key) =>
    syncedMetadata(key, staleAfter: DateTime.utc(2000));
Future<RefreshResult> _offline(String id, int season) async =>
    const RefreshFailure(ApiFailure(kind: ApiFailureKind.networkUnavailable));

/// Unmounts the previous app, so a second scenario in the same test starts
/// with a fresh `ProviderScope`.
Future<void> _reset(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

/// Opens Team Detail above Home, as from any origin, so Back exists.
Future<GoRouter> _open(
  WidgetTester tester, {
  TeamProfile? Function(int season, String id)? profile,
  Stream<TeamProfile?> Function(int season, String id)? profileStream,
  ResourceSyncState? Function(String key)? metadata,
  Future<RefreshResult> Function(String id, int season)? refresh,
  Size size = const Size(390, 2400),
  double textScale = 1,
  Locale locale = const Locale('en'),
  AppThemePreference theme = AppThemePreference.dark,
  MediaImageLoader? mediaLoader,
  int? currentSeason = 2026,
}) async {
  await _reset(tester);
  final GoRouter router = await pumpApp(
    tester,
    surfaceSize: size,
    textScale: textScale,
    locale: locale,
    currentSeason: currentSeason,
    preferences: AppPreferences.defaults.copyWith(theme: theme),
    syncMetadata: metadata,
    mediaLoader: mediaLoader,
    constructors: FakeConstructorRepository(
      profile: profileStream == null
          ? (profile ??
                (int s, String id) =>
                    teamProfileFixture(season: s, constructorId: id))
          : null,
      profileStream: profileStream,
      onRefreshDetail: refresh,
    ),
  );
  unawaited(router.push(_team));
  await profileAsync('scenario-settle', tester.pumpAndSettle);
  return router;
}

Finder _key(String k) => find.byKey(ValueKey<String>(k));
Finder get _back => _key('team-detail-back');
Finder get _rows => find.byType(TeamLineupRow);
Finder _rowLink(int i) => find.descendant(
  of: _rows.at(i),
  matching: find.byType(GvPrimerFocusTarget),
);
Finder get _standingsLink => find.descendant(
  of: find.byType(GvPrimerLinkRow),
  matching: find.byType(GvPrimerFocusTarget),
);

FocusNode _nodeOf(WidgetTester tester, Finder target) => Focus.of(
  tester.element(
    find.descendant(of: target, matching: find.byType(GestureDetector)).first,
  ),
);

List<String> _traversal(SemanticsNode node) => <String>[
  if (node.label.isNotEmpty) node.label,
  for (final SemanticsNode child in node.debugListChildrenInOrder(
    DebugSemanticsDumpOrder.traversalOrder,
  ))
    ..._traversal(child),
];

double _contrast(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  return ((la > lb ? la : lb) + 0.05) / ((la > lb ? lb : la) + 0.05);
}

TeamProfile _card(
  int s,
  String id, {
  required String stable,
  required String seasonName,
  required String color,
  required TeamLineupMember member,
}) => TeamProfile(
  constructor: Constructor(id: id, name: stable, colorPrimary: color),
  season: s,
  seasonEntry: ConstructorSeasonEntry(
    id: '$s-$id',
    season: s,
    constructorId: id,
    fullName: seasonName,
    shortName: stable,
    colorPrimary: color,
  ),
  lineup: <TeamLineupMember>[member],
);

TeamProfile _redBull(int s, String id) => _card(
  s,
  id,
  stable: 'Red Bull',
  seasonName: 'Oracle Red Bull Racing',
  color: '#1E41FF',
  member: lineupMember(
    driverId: 'max-verstappen',
    name: 'Max Verstappen',
    shortCode: 'VER',
    raceNumber: 1,
  ),
);

TeamProfile _withMedia(
  int s,
  String id, {
  MediaCategory category = MediaCategory.logo,
}) {
  final TeamProfile p = teamProfileFixture(season: s, constructorId: id);
  final Constructor c = p.constructor;
  return TeamProfile(
    constructor: Constructor(
      id: c.id,
      name: c.name,
      nationality: c.nationality,
      colorPrimary: c.colorPrimary,
      biography: c.biography,
      media: <MediaAsset>[
        portraitAsset(
          id: '$id-logo-v1',
          owner: id,
          entityType: MediaEntityType.constructor,
          category: category,
        ),
      ],
    ),
    season: p.season,
    seasonEntry: p.seasonEntry,
    standing: p.standing,
    lineup: p.lineup,
  );
}

/// Long and rebranded names and long facts, realistic figures: synthetic.
TeamProfile _long(int s, String id) => TeamProfile(
  constructor: Constructor(
    id: id,
    name: 'Synthetic Heritage Constructors Engineering',
    nationality: 'Synthetic Extraordinarily Long Nationality',
    colorPrimary: '#FFFFFF',
    biography: 'Synthetic biography for layout testing only.',
  ),
  season: s,
  seasonEntry: ConstructorSeasonEntry(
    id: '$s-$id',
    season: s,
    constructorId: id,
    fullName:
        'Synthetic Extraordinarily Long Rebranded Title Sponsor Formula One '
        'Racing Team',
    colorPrimary: '#FFFFFF',
    powerUnit: 'Synthetic Hybrid Power Unit Manufacturer',
    base: 'Synthetic Municipality of the Very Long Place Name',
  ),
  standing: ConstructorStanding(
    season: s,
    constructorId: id,
    position: 10,
    points: 666,
    wins: 21,
  ),
  lineup: <TeamLineupMember>[
    lineupMember(
      driverId: 'synthetic-a',
      name: 'Synthetic Maximilian-Alexander Long-Surname Testdriver',
      shortCode: 'SYA',
      raceNumber: 88,
      endRound: 11,
    ),
    lineupMember(
      driverId: 'synthetic-b',
      name: 'Synthetic Second Driver',
      raceNumber: 99,
      startRound: 12,
      endRound: 23,
    ),
    lineupMember(driverId: 'synthetic-c', name: 'Synthetic Unnumbered Driver'),
  ],
);

void main() {
  group('structure', () {
    for (final AppThemePreference theme in <AppThemePreference>[
      AppThemePreference.dark,
      AppThemePreference.light,
    ]) {
      testWidgets('${theme.wire}: banner, then Championship before Drivers '
          '(TM-01), Team details and About', (WidgetTester tester) async {
        await _open(tester, theme: theme);
        expect(tester.takeException(), isNull);
        double top(Finder f) => tester.getTopLeft(f).dy;
        final List<double> order = <double>[
          top(_key('team-banner')),
          top(_key('team-section-championship')),
          top(_key('team-section-lineup')),
          top(_key('team-section-facts')),
          top(_key('team-section-about')),
        ];
        expect(order, List<double>.of(order)..sort());
        expect(find.text('French'), findsOneWidget);
        expect(
          tester.getSize(_key('team-banner')).width,
          390 - 2 * GvPrimerLayout.gutter,
        );
      });
    }

    testWidgets('the season line follows the ready season, never a guess', (
      WidgetTester tester,
    ) async {
      await _open(tester, currentSeason: 2024);
      expect(find.text('2024 season'), findsOneWidget);
      await _open(tester, locale: const Locale('es'));
      expect(find.text('Temporada 2026'), findsOneWidget);
    });

    testWidgets(
      'the concise headline preserves the official and stable names',
      (WidgetTester tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        await _open(tester, profile: _redBull);
        expect(tester.widget<Text>(_key('team-banner-name')).data, 'Red Bull');
        expect(find.text('Oracle Red Bull Racing'), findsOneWidget);
        expect(find.bySemanticsLabel('Oracle Red Bull Racing'), findsOneWidget);
        expect(find.text('Red Bull'), findsOneWidget);
        await _open(tester, profile: _long);
        expect(
          find.bySemanticsLabel(
            'Team: Synthetic Heritage Constructors Engineering',
          ),
          findsOneWidget,
        );
        handle.dispose();
      },
    );

    testWidgets('a country code alone is shown without a term', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await _open(
        tester,
        profile: (int s, String id) => TeamProfile(
          constructor: Constructor(id: id, name: 'Alpine', countryCode: 'FR'),
          season: s,
        ),
      );
      expect(find.text('FR'), findsOneWidget);
      expect(find.bySemanticsLabel('FR'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Nationality')), findsNothing);
      handle.dispose();
    });

    testWidgets('missing data hides whole sections, never invents values', (
      WidgetTester tester,
    ) async {
      await _open(
        tester,
        profile: (int s, String id) => TeamProfile(
          constructor: Constructor(id: id, name: 'Synthetic Missing Facts'),
          season: s,
        ),
      );
      expect(tester.takeException(), isNull);
      for (final String section in <String>[
        'championship',
        'lineup',
        'facts',
        'about',
      ]) {
        expect(_key('team-section-$section'), findsNothing);
      }
      expect(_key('team-banner-pinstripe'), findsNothing);
      expect(find.text('0'), findsNothing);
    });

    testWidgets('unranked is a word, null wins are omitted, a zero stays', (
      WidgetTester tester,
    ) async {
      await _open(
        tester,
        profile: (int s, String id) => teamProfileFixture(
          season: s,
          constructorId: id,
          standing: ConstructorStanding(
            season: s,
            constructorId: id,
            points: 0,
          ),
        ),
      );
      final GvPrimerStatStrip strip = tester.widget(
        find.byType(GvPrimerStatStrip),
      );
      expect(strip.style, GvPrimerStatStripStyle.team);
      expect(strip.stats, hasLength(2));
      expect(strip.stats.first.kind, GvPrimerStatKind.word);
      expect(strip.stats.first.value, 'Unranked');
      await _open(tester);
      final GvPrimerStatStrip full = tester.widget(
        find.byType(GvPrimerStatStrip),
      );
      expect(full.stats.map((GvPrimerStat s) => s.value), <String>[
        '6',
        '22',
        '0',
      ]);
    });

    testWidgets('championship enables content-aware stat layout', (
      WidgetTester tester,
    ) async {
      await _open(tester);
      expect(
        tester
            .widget<GvPrimerStatStrip>(find.byType(GvPrimerStatStrip))
            .fitContent,
        isTrue,
      );
    });

    for (final (String lang, Size size, double scale, int lines)
        in <(String, Size, double, int)>[
          ('en', const Size(390, 2400), 1, 2),
          ('es', const Size(320, 2400), 2, 3),
        ]) {
      testWidgets('stress figures stack instead of splitting a label '
          '($lang ${size.width.toInt()} @${(scale * 100).toInt()}%)', (
        WidgetTester tester,
      ) async {
        await loadArchivo(tester);
        for (final AppThemePreference theme in <AppThemePreference>[
          AppThemePreference.dark,
          AppThemePreference.light,
        ]) {
          await _open(
            tester,
            size: size,
            textScale: scale,
            locale: Locale(lang),
            theme: theme,
            profile: (int s, String id) => teamProfileFixture(
              season: s,
              constructorId: id,
              standing: ConstructorStanding(
                season: s,
                constructorId: id,
                position: 10,
                points: 1234.5,
                wins: 12,
              ),
            ),
          );
          expect(tester.takeException(), isNull);
          final Finder strip = find.byType(GvPrimerStatStrip);
          for (final Element e
              in find
                  .descendant(of: strip, matching: find.byType(RichText))
                  .evaluate()) {
            final RenderParagraph p = e.renderObject! as RenderParagraph;
            expect(
              p.getMaxIntrinsicWidth(double.infinity),
              lessThanOrEqualTo(p.size.width + 0.5),
              reason: 'no label or value wraps',
            );
          }
          final List<String> labels = lang == 'es'
              ? <String>['Posición', 'Puntos', 'Victorias']
              : <String>['Position', 'Points', 'Wins'];
          final Set<double> tops = <double>{
            for (final String l in labels)
              tester
                  .getTopLeft(
                    find.descendant(of: strip, matching: find.text(l)),
                  )
                  .dy,
          };
          expect(tops, hasLength(lines));
        }
      });
    }

    testWidgets('a provisional standing shows the known chip', (
      WidgetTester tester,
    ) async {
      await _open(
        tester,
        profile: (int s, String id) => teamProfileFixture(
          season: s,
          constructorId: id,
          standing: ConstructorStanding(
            season: s,
            constructorId: id,
            position: 6,
            points: 22,
            provisional: true,
          ),
        ),
      );
      final GvPrimerStatusChip chip = tester.widget(
        find.byType(GvPrimerStatusChip),
      );
      expect(chip.label, 'Provisional');
      expect(chip.kind, GvPrimerChipKind.known);
    });

    testWidgets('season facts are a spec sheet of present values only', (
      WidgetTester tester,
    ) async {
      await _open(
        tester,
        profile: (int s, String id) => teamProfileFixture(
          season: s,
          constructorId: id,
          teamPrincipal: null,
          chassis: '  ',
        ),
      );
      final TeamSpecSheet sheet = tester.widget(find.byType(TeamSpecSheet));
      expect(sheet.specs.map((TeamSpec s) => s.label), <String>[
        'Power unit',
        'Base',
      ]);
    });
  });

  group('line-up', () {
    testWidgets('order is the read model\'s; one row per participation span', (
      WidgetTester tester,
    ) async {
      await _open(
        tester,
        profile: (int s, String id) => teamProfileFixture(
          season: s,
          constructorId: id,
          lineup: <TeamLineupMember>[
            lineupMember(
              driverId: 'jack-doohan',
              name: 'Jack Doohan',
              shortCode: 'DOO',
              raceNumber: 7,
              endRound: 6,
            ),
            lineupMember(
              driverId: 'pierre-gasly',
              name: 'Pierre Gasly',
              shortCode: 'GAS',
              raceNumber: 10,
            ),
            lineupMember(
              driverId: 'jack-doohan',
              name: 'Jack Doohan',
              shortCode: 'DOO',
              raceNumber: 7,
              startRound: 12,
            ),
          ],
        ),
      );
      final List<String> keys = <String>[
        for (final Widget w in tester.widgetList(_rows))
          (w.key! as ValueKey<String>).value,
      ];
      expect(keys, <String>[
        'team-lineup-2026-jack-doohan',
        'team-lineup-2026-pierre-gasly',
        'team-lineup-2026-jack-doohan-12',
      ]);
      expect(find.text('Until round\u00A06'), findsOneWidget);
      expect(find.text('From round\u00A012'), findsOneWidget);
    });

    testWidgets('an open span from season start uses non-predictive wording', (
      WidgetTester tester,
    ) async {
      await _open(tester);
      expect(
        find.descendant(
          of: _rows.at(0),
          matching: find.text('From season start'),
        ),
        findsOneWidget,
      );
      expect(find.text('Full season'), findsNothing);
      expect(
        find.descendant(of: _rows.at(0), matching: find.text('Race driver')),
        findsOneWidget,
      );
    });

    testWidgets('the observed span is neutral metadata, legible in both '
        'themes', (WidgetTester tester) async {
      // Owner, 2026-12-01: descriptive metadata must not look like a
      // warning, so the span is never the accent colour.
      for (final (AppThemePreference theme, GvPrimerRoles roles)
          in <(AppThemePreference, GvPrimerRoles)>[
            (AppThemePreference.dark, GvPrimerRoles.dark),
            (AppThemePreference.light, GvPrimerRoles.light),
          ]) {
        await _open(tester, theme: theme);
        final Text span = tester.widget<Text>(_key('team-lineup-span').first);
        final Color ink = Color.lerp(
          roles.text.primary,
          roles.text.secondary,
          0.35,
        )!;
        expect(span.style!.color, ink);
        expect(span.style!.color, isNot(roles.text.accent));
        expect(span.style!.fontWeight, FontWeight.w600);
        expect(_contrast(ink, roles.surface.page), greaterThanOrEqualTo(4.5));
      }
    });

    testWidgets('no number or code anywhere: no figure column, no seam', (
      WidgetTester tester,
    ) async {
      await _open(
        tester,
        profile: (int s, String id) => teamProfileFixture(
          season: s,
          constructorId: id,
          lineup: <TeamLineupMember>[
            lineupMember(driverId: 'jack-doohan', name: 'Jack Doohan'),
            lineupMember(driverId: 'pierre-gasly', name: 'Pierre Gasly'),
          ],
        ),
      );
      expect(_key('team-lineup-seam'), findsNothing);
      expect(_key('team-lineup-number'), findsNothing);
      expect(
        tester.getTopLeft(_key('team-lineup-name').first).dx,
        GvPrimerLayout.gutter + 14,
      );
    });

    testWidgets('narrow (320 @200%): figures share the chevron line, no seam', (
      WidgetTester tester,
    ) async {
      await _open(tester, size: const Size(320, 2400), textScale: 2);
      expect(tester.takeException(), isNull);
      expect(_key('team-lineup-seam'), findsNothing);
      final Rect number = tester.getRect(_key('team-lineup-number').first);
      final Rect name = tester.getRect(_key('team-lineup-name').first);
      expect(name.top, greaterThan(number.bottom));
    });

    testWidgets('the seam is the 2px XT-3 shape in the team colour', (
      WidgetTester tester,
    ) async {
      await _open(tester);
      expect(tester.getSize(_key('team-lineup-seam').first).width, 2);
      final GvPrimerTeamMark mark = tester.widget(
        find.descendant(
          of: _key('team-lineup-seam').first,
          matching: find.byType(GvPrimerTeamMark),
        ),
      );
      expect(mark.shape, GvPrimerTeamShape.seam);
      expect(mark.color, const Color(0xFF0093CC));
      // Without a colour the seam is a hairline, not a team mark.
      await _open(
        tester,
        profile: (int s, String id) => TeamProfile(
          constructor: Constructor(id: id, name: 'Alpine'),
          season: s,
          lineup: <TeamLineupMember>[
            lineupMember(
              driverId: 'pierre-gasly',
              name: 'Pierre Gasly',
              raceNumber: 10,
            ),
          ],
        ),
      );
      expect(_key('team-lineup-seam'), findsOneWidget);
      expect(
        find.descendant(
          of: _key('team-lineup-seam'),
          matching: find.byType(GvPrimerTeamMark),
        ),
        findsNothing,
      );
    });
  });

  group('team colour', () {
    for (final theme in [AppThemePreference.dark, AppThemePreference.light]) {
      testWidgets(
        '${theme.wire}: marks preserve colour and use the local contrast edge',
        (tester) async {
          await _open(tester, profile: _redBull, theme: theme);
          final roles = theme == AppThemePreference.dark
              ? GvPrimerRoles.dark
              : GvPrimerRoles.light;
          final pinstripe = _key('team-banner-pinstripe');
          final seam = find.descendant(
            of: _key('team-lineup-seam'),
            matching: find.byType(GvPrimerTeamMark),
          );
          for (final finder in [pinstripe, seam]) {
            final mark = tester.widget<GvPrimerTeamMark>(finder);
            final paint = tester.widget<CustomPaint>(
              find.descendant(of: finder, matching: find.byType(CustomPaint)),
            );
            final painter = paint.painter! as GvPrimerTeamMarkPainter;
            expect(painter.color, const Color(0xFF1E41FF));
            expect(
              painter.edge,
              roles.teamEdgeFor(mark.color, surface: mark.surface!),
            );
          }
          expect(tester.getSize(pinstripe), const Size(26, 3));
        },
      );
    }
  });

  group('season and navigation', () {
    testWidgets('a historical Standings origin keeps its season everywhere', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: '/standings/constructors/2024',
        surfaceSize: const Size(390, 2400),
        standings: FakeStandingsRepository(
          constructors: (int season) =>
              constructorStandingsFixture(season: season),
        ),
      );
      await tester.tap(find.text('McLaren Formula 1 Team').first);
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      final ConstructorDetailScreen screen = tester.widget(
        find.byType(ConstructorDetailScreen),
      );
      expect(screen.constructorId, 'mclaren');
      expect(screen.originSeason, 2024);
      expect(find.text('2024 season'), findsOneWidget);

      // Team → Driver carries the stable driver id and the season.
      await tester.tap(_rowLink(0));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      final DriverDetailScreen driver = tester.widget(
        find.byType(DriverDetailScreen),
      );
      expect(driver.driverId, 'pierre-gasly');
      expect(driver.originSeason, 2024);

      // Back to the team, then its standings link returns to the 2024
      // table it came from (openBranchDestination), never a pushed copy.
      await tester.pageBack();
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      await tester.tap(_standingsLink);
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(find.byType(ConstructorDetailScreen), findsNothing);
      final StandingsScreen standings = tester.widget(
        find.byType(StandingsScreen),
      );
      expect(standings.season, 2024);
      expect(standings.championship, StandingsChampionship.constructors);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a deep link resolves the current season and has no Back', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: _team,
        surfaceSize: const Size(390, 2400),
      );
      expect(find.byType(ConstructorDetailScreen), findsOneWidget);
      expect(_back, findsNothing);
      expect(find.text('2026 season'), findsOneWidget);
      // The title stays in place behind the empty back column.
      expect(
        tester.getTopLeft(find.text('Team').first).dx,
        6 + GvPrimerLayout.minTarget + 4,
      );
    });

    testWidgets('keyboard: Back, rows and standings by Tab and Enter', (
      WidgetTester tester,
    ) async {
      await _open(tester);
      _nodeOf(tester, _back).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(
        FocusManager.instance.primaryFocus,
        _nodeOf(tester, _standingsLink),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(FocusManager.instance.primaryFocus, _nodeOf(tester, _rowLink(0)));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(FocusManager.instance.primaryFocus, _nodeOf(tester, _rowLink(1)));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(
        tester
            .widget<DriverDetailScreen>(find.byType(DriverDetailScreen))
            .driverId,
        'jack-doohan',
      );

      // Space on Back pops to the origin.
      await _open(tester);
      _nodeOf(tester, _back).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(find.byType(ConstructorDetailScreen), findsNothing);
    });

    testWidgets('focus rings: circular Back per theme, row geometry on links', (
      WidgetTester tester,
    ) async {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      for (final (AppThemePreference theme, double backOffset)
          in <(AppThemePreference, double)>[
            (AppThemePreference.dark, 3),
            (AppThemePreference.light, 1),
          ]) {
        await _open(tester, theme: theme);
        final GvPrimerFocusTarget back = tester.widget(_back);
        expect(back.geometry.offset, backOffset);
        expect(back.geometry.radius, 24);
        expect(
          tester.widget<GvPrimerFocusTarget>(_rowLink(0)).geometry,
          GvPrimerFocusGeometry.row,
        );
        for (final Finder target in <Finder>[
          _back,
          _rowLink(0),
          _standingsLink,
        ]) {
          _nodeOf(tester, target).requestFocus();
          await profileAsync('scenario-settle', tester.pumpAndSettle);
          final CustomPaint ring = tester
              .widgetList<CustomPaint>(
                find.descendant(of: target, matching: find.byType(CustomPaint)),
              )
              .firstWhere(
                (CustomPaint p) =>
                    p.foregroundPainter is GvPrimerFocusRingPainter,
              );
          expect(
            (ring.foregroundPainter! as GvPrimerFocusRingPainter).visible,
            isTrue,
          );
        }
      }
    });
  });

  group('states and notices', () {
    testWidgets('notices: failure, stale, combined, partial (N-1, N-2)', (
      WidgetTester tester,
    ) async {
      List<String> messages() => <String>[
        for (final GvPrimerNotice n in tester.widgetList(
          find.byType(GvPrimerNotice),
        ))
          n.message,
      ];
      await _open(tester);
      expect(messages(), isEmpty);
      await _open(tester, refresh: _offline);
      expect(messages(), <String>['Update failed']);
      await _open(tester, metadata: _stale, refresh: _offline);
      expect(messages(), hasLength(1));
      expect(find.text('Team details'), findsOneWidget, reason: 'content kept');
      await _open(
        tester,
        profile: (int s, String id) =>
            partialTeamProfileFixture(season: s, constructorId: id),
        metadata: _never,
        refresh: _offline,
      );
      expect(messages(), <String>[
        'Update failed',
        'Some profile information is unavailable',
      ]);
      expect(find.text('BWT Alpine Formula One Team'), findsOneWidget);
    });

    testWidgets('loading is the static Team skeleton, announced once', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await _reset(tester);
      final GoRouter router = await pumpApp(
        tester,
        surfaceSize: const Size(390, 844),
        constructors: FakeConstructorRepository(
          profileStream: (int s, String id) =>
              const Stream<TeamProfile?>.empty(),
        ),
      );
      unawaited(router.push(_team));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(TeamDetailSkeleton), findsOneWidget);
      final List<Rect> blocks = <Rect>[
        for (final Element e in find.byType(GvPrimerSkeleton).evaluate())
          () {
            final RenderBox box = e.renderObject! as RenderBox;
            return box.localToGlobal(Offset.zero) & box.size;
          }(),
      ];
      expect(blocks.first.height, TeamDetailSkeleton.bannerHeight);
      expect(blocks.first.width, 390);
      expect(blocks[1].size, const Size(140, 18));
      expect(blocks.skip(2).map((Rect r) => r.height), <double>[72, 72, 72]);
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('full-page states keep the app bar and offer retry', (
      WidgetTester tester,
    ) async {
      final FakeConstructorRepository constructors = FakeConstructorRepository(
        profile: (int s, String id) => null,
        onRefreshDetail: _offline,
      );
      final GoRouter router = await pumpApp(
        tester,
        surfaceSize: const Size(320, 693),
        textScale: 2,
        constructors: constructors,
      );
      unawaited(router.push(_team));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(find.byType(PrimerDetailAppBar), findsOneWidget);
      expect(find.byType(PrimerDetailMessage), findsOneWidget);
      expect(find.text("Can't load this profile"), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(GvPrimerButton));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(constructors.detailRefreshCount, 2);
    });
  });

  group('media', () {
    testWidgets('a cached logo remains a separate stable identity mark', (
      WidgetTester tester,
    ) async {
      await _open(tester, profile: _withMedia);
      final Finder logo = _key('team-banner-media');
      final String key = tester.widget<GvRemoteImage>(logo).request!.cacheKey;
      final Directory temporary = Directory.systemTemp.createTempSync(
        'gv_team_logo',
      );
      addTearDown(() => temporary.deleteSync(recursive: true));
      final File png = writePng(temporary, 'logo.png', bandedPng(32, 32));
      final FakeMediaImageLoader loader = FakeMediaImageLoader(
        cachedFiles: <String, File>{key: png},
      );
      await _open(tester, profile: _withMedia, mediaLoader: loader);
      final Finder shown = find.ancestor(
        of: logo,
        matching: find.byWidgetPredicate(
          (widget) => widget is Opacity && widget.opacity == 1,
        ),
      );
      for (int frame = 0; frame < 40 && shown.evaluate().isEmpty; frame++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
      expect(shown, findsOneWidget);
      expect(loader.cacheProbes, [key]);
      expect(loader.fetches, isEmpty);
      expect(
        tester.getTopRight(_key('team-banner-name')).dx,
        lessThan(tester.getTopLeft(logo).dx),
      );
      expect(_key('team-banner-car'), findsNothing);
    });

    testWidgets('seasonless owner artwork cannot fill the car slot', (
      WidgetTester tester,
    ) async {
      final FakeMediaImageLoader loader = FakeMediaImageLoader();
      await _open(
        tester,
        profile: (s, id) => _withMedia(s, id, category: MediaCategory.car),
        mediaLoader: loader,
      );
      expect(loader.cacheProbes, isEmpty);
      expect(_key('team-banner-car'), findsNothing);
      expect(_key('team-banner-media'), findsNothing);
    });

    testWidgets('absent, pending and failed media: no icon, banner unmoved', (
      WidgetTester tester,
    ) async {
      Future<Rect> banner({
        bool media = false,
        MediaImageLoader? loader,
      }) async {
        await _open(
          tester,
          profile: media ? _withMedia : null,
          mediaLoader: loader,
        );
        return tester.getRect(_key('team-banner'));
      }

      final Rect none = await banner();
      expect(_key('team-banner-media'), findsNothing);

      final Rect pending = await banner(media: true);
      expect(find.byKey(GvRemoteImage.pendingPlaceholderKey), findsOneWidget);
      expect(pending, none);

      final FakeMediaImageLoader loader = FakeMediaImageLoader();
      final Rect failed = await banner(media: true, loader: loader);
      expect(find.byKey(GvRemoteImage.failedPlaceholderKey), findsOneWidget);
      expect(failed, none);
      expect(loader.fetches, hasLength(1));

      for (final (bool media, MediaImageLoader? l)
          in <(bool, MediaImageLoader?)>[
            (false, null),
            (true, null),
            (true, FakeMediaImageLoader()),
          ]) {
        await banner(media: media, loader: l);
        expect(find.byType(GvImagePlaceholder), findsNothing);
        expect(
          find.byWidgetPredicate(
            (Widget w) => w is Icon && w.icon == Icons.shield_outlined,
          ),
          findsNothing,
        );
      }
      // The stable imagery is decorative: no node, no identifier.
      final GvRemoteImage image = tester.widget(_key('team-banner-media'));
      expect(image.decorative, isTrue);
      expect(image.showPlaceholder, isFalse);
      expect(find.textContaining('logo-v1'), findsNothing);
    });
  });

  group('responsive', () {
    testWidgets('long branding and driver facts wrap at 320dp and 200% text', (
      WidgetTester tester,
    ) async {
      await loadArchivo(tester);
      await _open(
        tester,
        profile: _long,
        size: const Size(320, 693),
        textScale: 2,
        locale: const Locale('es'),
        theme: AppThemePreference.light,
      );
      final Text name = tester.widget(_key('team-banner-name'));
      expect(name.data, _long(2026, 'alpine').displayName);
      expect(name.maxLines, isNull);
      expect(name.overflow, isNull);
      await tester.dragUntilVisible(
        _key('team-lineup-2026-synthetic-c'),
        _key('team-detail-list'),
        const Offset(0, -250),
      );
      expect(find.text('Synthetic Unnumbered Driver'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('accessibility', () {
    testWidgets('reading order: heading, season, meta, sections, row facts', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await _open(
        tester,
        profile: (int s, String id) => teamProfileFixture(
          season: s,
          constructorId: id,
          lineup: <TeamLineupMember>[
            lineupMember(
              driverId: 'jack-doohan',
              name: 'Jack Doohan',
              shortCode: 'DOO',
              raceNumber: 7,
              endRound: 6,
            ),
            lineupMember(driverId: 'synthetic-x', name: 'Synthetic Bare'),
          ],
        ),
      );
      final List<String> order = _traversal(
        tester.getSemantics(find.byType(ConstructorDetailScreen)),
      );
      final List<int> positions = <int>[
        for (final String label in <String>[
          'Team',
          'BWT Alpine Formula One Team',
          '2026 season',
          'Nationality: French',
          'Championship',
          "View constructors' standings",
          'Drivers',
          'Open driver Jack Doohan',
          'Race number 7',
          'DOO',
          'Participation\nUntil round\u00A06',
          'Open driver Synthetic Bare',
          'Team details',
          'About',
        ])
          order.indexOf(label),
      ];
      expect(positions, isNot(contains(-1)), reason: order.join(' | '));
      expect(
        positions,
        List<int>.of(positions)..sort(),
        reason: order.join(' | '),
      );
      // Each value exactly once; the visible name only in the link label.
      for (final String label in <String>[
        'Race number 7',
        'DOO',
        'Participation\nUntil round\u00A06',
        'Jack Doohan',
      ]) {
        expect(
          order.where((String l) => l == label).length,
          label == 'Jack Doohan' ? 0 : 1,
          reason: label,
        );
      }
      // The bare row has an open span and role with no number or code.
      final int bare = order.indexOf('Open driver Synthetic Bare');
      expect(order[bare + 1], 'Participation\nFrom season start');
      expect(order[bare + 2], 'Role\nRace driver');
      expect(
        order.where((String l) => l.startsWith('Race number')),
        hasLength(1),
      );
      handle.dispose();
    });

    testWidgets('headings, link roles and names', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await _open(tester);
      final SemanticsNode heading = tester.getSemantics(
        _key('team-banner-name'),
      );
      expect(heading.flagsCollection.isHeader, isTrue);
      for (final String section in <String>[
        'Championship',
        'Drivers',
        'Team details',
        'About',
      ]) {
        expect(
          tester.getSemantics(find.text(section)).flagsCollection.isHeader,
          isTrue,
          reason: section,
        );
      }
      final SemanticsNode row = tester.getSemantics(_rowLink(0));
      expect(row.label, 'Open driver Pierre Gasly');
      expect(row.flagsCollection.isLink, isTrue);
      expect(tester.getSemantics(_back).label, 'Back');
      handle.dispose();
    });

    testWidgets('interaction targets meet 48dp', (WidgetTester tester) async {
      await _open(tester, size: const Size(320, 2400), textScale: 2);
      expect(tester.getSize(_back), const Size(48, 48));
      expect(tester.getSize(_rowLink(0)).height, greaterThanOrEqualTo(72));
      expect(
        tester.getSize(_rowLink(0)).width,
        320 - 2 * GvPrimerLayout.gutter,
      );
      expect(tester.getSize(_standingsLink).height, greaterThanOrEqualTo(56));
    });

    testWidgets('system insets: the bar clears the top, the end the bottom', (
      WidgetTester tester,
    ) async {
      final GoRouter router = await pumpApp(
        tester,
        surfaceSize: const Size(390, 844),
        padding: const EdgeInsets.only(top: 24, bottom: 48),
      );
      unawaited(router.push(_team));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(tester.getTopLeft(find.byType(PrimerDetailAppBar)).dy, 24);
      final ListView list = tester.widget(_key('team-detail-list'));
      expect((list.padding! as EdgeInsets).bottom, 32 + 48);
    });
  });

  group('shared detail components (Step 55C.10 extraction)', () {
    test('Driver names are aliases of the shared components', () {
      expect(DriverDetailAppBar, PrimerDetailAppBar);
      expect(DriverNoticeSpec, DetailNoticeSpec);
    });

    testWidgets('Driver and Team render the same shared app bar and notices', (
      WidgetTester tester,
    ) async {
      await _open(tester, refresh: _offline);
      expect(find.byType(PrimerDetailAppBar), findsOneWidget);
      expect(find.byType(PrimerDetailNotices), findsOneWidget);
      expect(_key('team-detail-notices'), findsOneWidget);
      await _reset(tester);
      final GoRouter router = await pumpApp(
        tester,
        surfaceSize: const Size(390, 2400),
        drivers: FakeDriverRepository(
          profile: (int s, String id) =>
              driverProfileFixture(season: s, driverId: id),
          onRefreshDetail: _offline,
        ),
      );
      unawaited(router.push('/drivers/max-verstappen'));
      await profileAsync('scenario-settle', tester.pumpAndSettle);
      expect(find.byType(PrimerDetailAppBar), findsOneWidget);
      expect(_key('driver-detail-back'), findsOneWidget);
      expect(_key('driver-detail-notices'), findsOneWidget);
      expect(find.byType(DriverDetailSkeleton), findsNothing);
    });
  });
}
