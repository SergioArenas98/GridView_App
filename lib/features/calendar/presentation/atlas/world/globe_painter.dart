import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../../core/theme/red_horizon/blade_border.dart';
import '../../../../../core/theme/red_horizon/red_horizon.dart';
import '../atlas_facts.dart';
import '../geo/geo_data.dart';
import '../geo/projection.dart';
import '../kit.dart';
import 'globe_route.dart';
import 'globe_surface.dart';

/// The geodata on the unit sphere, built once per [GeoData].
class GlobeLayers {
  GlobeLayers._(GeoData geo)
    : land110 = SphereRing.all(geo.land110),
      land50 = SphereRing.all(geo.land50),
      lakes110 = SphereRing.all(geo.lakes110),
      lakes50 = SphereRing.all(geo.lakes50),
      borders = SphereRing.all(geo.borders50, closed: false),
      graticule = SphereRing.all(_graticule(), closed: false);

  final List<SphereRing> land110, land50, lakes110, lakes50, borders, graticule;

  static final _cache = Expando<GlobeLayers>();
  static GlobeLayers of(GeoData geo) => _cache[geo] ??= GlobeLayers._(geo);

  /// Meridians every 30° and parallels every 20°, sampled every 3°.
  static List<Float32List> _graticule() => [
    for (var lon = -180; lon < 180; lon += 30)
      Float32List.fromList([
        for (var lat = -80; lat <= 80; lat += 3) ...[
          lon.toDouble(),
          lat.toDouble(),
        ],
      ]),
    for (var lat = -60; lat <= 60; lat += 20)
      Float32List.fromList([
        for (var lon = -180; lon <= 180; lon += 3) ...[
          lon.toDouble(),
          lat.toDouble(),
        ],
      ]),
  ];
}

enum GlobeLayer { base, marks }

/// The season on an orthographic globe. [GlobeLayer.base] is the planet,
/// drawn by the Orbital program ([GlobeSurface]) in daylight or at night as
/// the appearance decides, and the leg into the selected round as a lifted
/// great circle. [GlobeLayer.marks] is every round's mark, with a label where
/// there is room for one; it repaints alone for the pulse.
class GlobePainter extends CustomPainter {
  GlobePainter({
    required this.layer,
    required this.facts,
    required this.layers,
    required this.globe,
    required this.palette,
    required this.selected,
    required this.reveal,
    this.pulse = 0,
    this.reserved = const [],
    this.surface,
    this.density = 1,
    this.language = 'en',
  });

  final GlobeSurface? surface;

  /// The device pixel ratio, for the program's edge smoothing.
  final double density;

  /// The language the selected round's place is named in.
  final String language;

  final GlobeLayer layer;

  /// Where the header and the dock sit: no labels there.
  final List<Rect> reserved;

  final AtlasFacts facts;
  final GlobeLayers layers;
  final Globe globe;
  final MeridianPalette palette;
  final AtlasRound selected;

  /// How much of the route is drawn, 0 to 1: the entrance runs it to the
  /// present.
  final double reveal;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    if (layer == GlobeLayer.marks) {
      _paintMarks(canvas, size);
      return;
    }
    if (surface case final program?) {
      program.paint(
        canvas,
        size,
        globe,
        dark: palette.isDark,
        density: density,
      );
    } else {
      _paintPlaceholder(canvas);
    }
    paintSelectedLeg(
      GlobeScene(
        canvas: canvas,
        size: size,
        globe: globe,
        palette: palette,
        facts: facts,
        layers: layers,
        selected: selected,
        reveal: reveal,
      ),
    );
  }

  /// A plain disc while the program and its textures load.
  void _paintPlaceholder(Canvas canvas) {
    final p = palette;
    canvas.drawCircle(globe.origin, globe.radius, Paint()..color = p.mapWater);
    canvas.drawCircle(
      globe.origin,
      globe.radius,
      Paint()
        ..color = p.ink.withValues(alpha: p.isDark ? .22 : .14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8,
    );
  }

  void _paintMarks(Canvas canvas, Size size) {
    final p = palette;
    final placed = <Rect>[...reserved];
    final visible = <(AtlasRound, Offset, double)>[];
    for (final round in facts.rounds) {
      final where = round.where;
      if (where == null) continue;
      final facing = globe.facing(where);
      if (facing <= .02) continue;
      final at = globe.project(where);
      if (at == null) continue;
      if (!(Offset.zero & size).inflate(20).contains(at)) continue;
      visible.add((round, at, facing));
    }
    // Upcoming first, so the season so far and the selection sit on top.
    final order = [...visible]
      ..sort((a, b) => _rank(a.$1).compareTo(_rank(b.$1)));
    final ground = markGround(p);
    // Each mark's reserved space, by round: a label keeps clear of every
    // mark but its own.
    final marks = <int, Rect>{};
    for (final (round, at, facing) in order) {
      final isSelected = round.round == selected.round;
      canvas.saveLayer(
        null,
        Paint()
          ..color = Colors.white.withValues(alpha: (facing * 4).clamp(0, 1)),
      );
      canvas.drawCircle(
        at,
        isSelected ? 12 : 8,
        Paint()
          ..color = ground
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      paintRoundMark(
        canvas,
        at,
        round,
        p,
        size: isSelected ? 9 : 7.5,
        selected: isSelected,
        pulse: round.isFocus ? pulse : 0,
      );
      canvas.restore();
      marks[round.round] = Rect.fromCircle(
        center: at,
        radius: isSelected ? 14 : 6,
      );
    }
    bool clearOfMarks(Rect box, int own) =>
        !marks.entries.any((m) => m.key != own && m.value.overlaps(box));
    // Labels by priority: the selection, the focus, then by round.
    final labelled = [...visible]
      ..sort((a, b) => _priority(a.$1).compareTo(_priority(b.$1)));
    final screen = (Offset.zero & size).deflate(4);
    for (final (round, at, facing) in labelled) {
      if (facing < .18) continue;
      final isSelected = round.round == selected.round;
      final big = isSelected || globe.radius > 440;
      final text = labelPainter(
        isSelected
            ? '${round.number}  ${round.placeIn(language).toUpperCase()}'
            : '${round.number} ${round.code}',
        size: isSelected
            ? 11
            : big
            ? 9.5
            : 8.5,
        color: isSelected
            ? p.ink
            : p.ink.withValues(alpha: round.done ? .7 : .86),
        weight: isSelected ? 760 : 640,
        tracking: .7,
      );
      // The selected label sits beyond its own mark's brackets, on a leaning
      // plate that holds the whole text: the plate's slants take [_plateRun]
      // at each end, so it is padded by that much and the text is clear.
      final gap = isSelected ? 14.0 + _plateRun + 4 : 8.0;
      final candidates = [
        Offset(at.dx + gap, at.dy - text.height / 2),
        Offset(at.dx - gap - text.width, at.dy - text.height / 2),
        Offset(at.dx - text.width / 2, at.dy - gap - text.height),
        Offset(at.dx - text.width / 2, at.dy + gap),
      ];
      // A label is whole or absent: none runs off the screen's edge. The
      // selection is placed first and keeps clear of other marks if it can;
      // failing that it takes the first free position over one, since it
      // must always be identifiable.
      var drawn = false;
      for (final strict in isSelected ? const [true, false] : const [true]) {
        for (final origin in candidates) {
          final box = isSelected
              ? Rect.fromLTRB(
                  origin.dx - _plateRun,
                  origin.dy - 4,
                  origin.dx + text.width + _plateRun,
                  origin.dy + text.height + 4,
                )
              : (origin & text.size).inflate(2);
          if (!screen.contains(box.topLeft) ||
              !screen.contains(box.bottomRight)) {
            continue;
          }
          if (placed.any(box.overlaps)) continue;
          if (strict && !clearOfMarks(box, round.round)) continue;
          if (isSelected) {
            canvas.drawPath(
              HorizonBladeBorder(lean: _plateLean).getOuterPath(box),
              Paint()..color = p.surface.withValues(alpha: .94),
            );
          } else {
            _halo(canvas, text, origin, labelHalo(p));
          }
          text.paint(canvas, origin);
          placed.add(box);
          drawn = true;
          break;
        }
        if (drawn) break;
      }
      text.dispose();
    }
  }

  /// A wash behind a label, so it reads over the photograph and the route.
  void _halo(Canvas canvas, TextPainter text, Offset origin, Color wash) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (origin & text.size).inflate(1.5),
        const Radius.circular(2),
      ),
      Paint()..color = wash,
    );
  }

  /// The selected label's plate: how far it leans, and how far its slants
  /// reach into the text's line.
  static const _plateLean = .5, _plateRun = 11.0;

  static int _rank(AtlasRound r) => switch (r.state) {
    AtlasState.live || AtlasState.next => 0,
    AtlasState.completed => 1,
    _ => 2,
  };

  int _priority(AtlasRound r) => r.round == selected.round
      ? -2
      : r.isFocus
      ? -1
      : r.round;

  @override
  bool shouldRepaint(GlobePainter old) =>
      old.surface != surface ||
      old.density != density ||
      old.language != language ||
      old.globe.centre != globe.centre ||
      old.globe.radius != globe.radius ||
      old.globe.origin != globe.origin ||
      old.palette != palette ||
      old.selected != selected ||
      old.reveal != reveal ||
      (layer == GlobeLayer.marks && old.pulse != pulse) ||
      old.facts != facts;
}
