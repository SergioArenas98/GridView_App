import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/core/theme/theme.dart';
import 'package:gridview/core/widgets/widgets.dart';
import 'package:gridview/features/settings/presentation/widgets/settings_option_list.dart';
import 'package:gridview/features/shared/presentation/visual_expression.dart';
import 'package:gridview/features/shared/presentation/widgets/portrait_tile.dart';
import 'package:gridview/features/standings/presentation/standings_row_view.dart';
import 'package:gridview/features/standings/presentation/widgets/driver_classification_row.dart';
import 'package:gridview/l10n/app_localizations.dart';

import '../support/primer_fonts.dart';

/// Round 5: the interaction craft (motion, reduced motion, haptics) and the
/// adaptive compositions at extreme text.

Future<void> pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(390, 844),
  double textScale = 1,
  bool disableAnimations = false,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: buildGridViewDarkTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (BuildContext context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: disableAnimations,
          ),
          child: Scaffold(body: child),
        ),
      ),
    ),
  );
  await tester.pump();
}

const List<GvPrimerNavItem> _items = <GvPrimerNavItem>[
  GvPrimerNavItem(icon: Icons.home_outlined, label: 'Home'),
  GvPrimerNavItem(icon: Icons.calendar_month_outlined, label: 'Calendar'),
  GvPrimerNavItem(glyph: GvPrimerGlyph.standings, label: 'Standings'),
  GvPrimerNavItem(icon: Icons.explore_outlined, label: 'Explore'),
];

StandingsRowView _row(String name) => StandingsRowView(
  entityId: 'd',
  position: '12',
  name: name,
  points: '232.5',
  isLeader: false,
  semanticLabel: '12, $name, 232.5 points',
  details: const <String>['Red Bull'],
);

void main() {
  group('reduced motion', () {
    testWidgets('the navigation plate lands at once when animations are off', (
      WidgetTester tester,
    ) async {
      int selected = 0;
      await pump(
        tester,
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) => Align(
            alignment: Alignment.bottomCenter,
            child: GvPrimerBottomNav(
              items: _items,
              selectedIndex: selected,
              onSelect: (int i) => setState(() => selected = i),
            ),
          ),
        ),
        disableAnimations: true,
      );
      final Finder plate = find.byKey(const ValueKey<String>('nav-plate'));
      await tester.tap(find.byTooltip('Explore'));
      await tester.pump();
      // One frame later: already under the last destination, no travel.
      expect(
        tester.getCenter(plate).dx,
        closeTo(tester.getCenter(find.byTooltip('Explore')).dx, 0.5),
      );
    });
  });

  group('haptics', () {
    testWidgets(
      'a changed Settings choice ticks once; the current one does not',
      (WidgetTester tester) async {
        final List<String> haptics = <String>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (MethodCall call) async {
            if (call.method == 'HapticFeedback.vibrate') {
              haptics.add(call.arguments as String);
            }
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          ),
        );
        await pump(
          tester,
          Column(
            children: <Widget>[
              SettingsOption(
                label: 'Current',
                selected: true,
                onSelected: () {},
              ),
              SettingsOption(
                label: 'Other',
                selected: false,
                onSelected: () {},
              ),
            ],
          ),
        );
        await tester.tap(find.text('Current'));
        await tester.pump();
        expect(haptics, isEmpty);
        await tester.tap(find.text('Other'));
        await tester.pump();
        expect(haptics, <String>['HapticFeedbackType.selectionClick']);
      },
    );
  });

  group('press feedback', () {
    testWidgets('the pressed fill lands at once and eases away on release', (
      WidgetTester tester,
    ) async {
      const Key key = ValueKey<String>('target');
      await pump(
        tester,
        Center(
          child: GvPrimerFocusTarget(
            onActivate: () {},
            pressedColor: const Color(0xFFFF0000),
            child: const SizedBox(key: key, width: 120, height: 60),
          ),
        ),
      );
      Color? fill() {
        final Iterable<DecoratedBox> boxes = tester.widgetList<DecoratedBox>(
          find.ancestor(
            of: find.byKey(key),
            matching: find.byType(DecoratedBox),
          ),
        );
        for (final DecoratedBox b in boxes) {
          final Decoration d = b.decoration;
          if (d is BoxDecoration && d.color != null) return d.color;
        }
        return null;
      }

      final TestGesture g = await tester.startGesture(
        tester.getCenter(find.byKey(key)),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(fill(), const Color(0xFFFF0000), reason: 'immediately pressed');
      await g.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final Color? mid = fill();
      expect(mid, isNotNull, reason: 'still fading at 60ms');
      expect(mid!.a, lessThan(1));
      await tester.pumpAndSettle();
      expect(fill()?.a ?? 0, 0, reason: 'gone after the release fade');
    });
  });

  group('large text compositions', () {
    test('driver rows keep the portrait only while the name has the room', () {
      // Width per unit of text scale decides, not the scale alone.
      expect(DriverClassificationRow.tierFor(358, 1), DriverRowTier.full);
      expect(DriverClassificationRow.tierFor(288, 1), DriverRowTier.full);
      expect(DriverClassificationRow.tierFor(288, 1.3), DriverRowTier.stacked);
      expect(DriverClassificationRow.tierFor(288, 2), DriverRowTier.compact);
      expect(DriverClassificationRow.tierFor(358, 1.5), DriverRowTier.stacked);
      expect(DriverClassificationRow.tierFor(358, 2), DriverRowTier.compact);
    });

    testWidgets('a compact driver row drops the portrait tile, not the name', (
      WidgetTester tester,
    ) async {
      await loadArchivo(tester);
      for (final (double scale, bool portrait) in <(double, bool)>[
        (1, true),
        (2, false),
      ]) {
        await pump(
          tester,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DriverClassificationRow(
              row: _row('Max Verstappen'),
              team: 'Red Bull',
              pointsUnit: 'pts',
              onOpen: () {},
              first: true,
              last: true,
            ),
          ),
          size: const Size(320, 693),
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        expect(
          find.byType(PortraitTile, skipOffstage: false),
          portrait ? findsOneWidget : findsNothing,
          reason: 'scale $scale',
        );
        expect(find.text('Max Verstappen'), findsOneWidget);
      }
    });

    testWidgets('a long surname is condensed, never broken, and the scale '
        'is not capped', (WidgetTester tester) async {
      await loadArchivo(tester);
      late BuildContext context;
      await pump(
        tester,
        Builder(
          builder: (BuildContext c) {
            context = c;
            return const SizedBox();
          },
        ),
        size: const Size(320, 693),
        textScale: 2,
      );
      final double width = fitDisplayWidth(
        context,
        'Verstappen',
        GvExpressionType.display,
        size: 30,
        maxWidth: 256,
      );
      expect(width, lessThan(78), reason: 'condensed to fit');
      expect(width, greaterThanOrEqualTo(62));
      // Roomy: the accepted composition is untouched.
      expect(
        fitDisplayWidth(
          context,
          'Verstappen',
          GvExpressionType.display,
          size: 30,
          maxWidth: 2000,
        ),
        78,
      );
    });

    testWidgets('a result row at extreme text drops the portrait and narrows '
        'the rank cell, keeping the values', (WidgetTester tester) async {
      await loadArchivo(tester);
      Widget row(bool compact) => GvPrimerResultRow(
        position: '12',
        driverName: 'Andrea Kimi Antonelli',
        teamName: 'Mercedes',
        teamSemanticLabel: 'Open team Mercedes',
        onOpenTeam: () {},
        points: '6',
        pointsUnit: 'pts',
        timing: '+1 lap',
        semanticLabel: '12, Andrea Kimi Antonelli',
        onOpen: () {},
        teamColor: const Color(0xFF27F4D2),
        portrait: const SizedBox(
          key: ValueKey<String>('portrait'),
          width: 38,
          height: 46,
        ),
        dividerAbove: false,
      );
      await pump(tester, row(false), size: const Size(320, 693));
      expect(find.byKey(const ValueKey<String>('portrait')), findsOneWidget);
      await pump(tester, row(true), size: const Size(320, 693), textScale: 2);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey<String>('portrait')), findsNothing);
      expect(find.text('Andrea Kimi Antonelli'), findsOneWidget);
      expect(find.text('+1 lap'), findsOneWidget);
      expect(find.textContaining('6', findRichText: true), findsWidgets);
    });
  });
}
