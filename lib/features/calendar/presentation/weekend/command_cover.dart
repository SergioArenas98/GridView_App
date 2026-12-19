import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'cover_art.dart' show CircuitShape, FrostGround, tangentAt;
import 'nav_dock.dart';
import 'weekend_kit.dart';
import 'weekend_readout.dart';

/// Race Command's cover: a film stage for the round, the circuit drawn large
/// over its outlined round numeral, the place in italic display type and a
/// command readout of where the weekend stands. Scrolling compresses it to a
/// command bar; the Session Pass along its foot stays pinned.
class CommandCover extends StatelessWidget {
  const CommandCover({
    super.key,
    required this.link,
    this.bottomAnchor,
    this.buildLabel,
  });

  final WeekendLink link;
  final GlobalKey? bottomAnchor;
  final String? buildLabel;

  static double collapseDistance(BuildContext context, bool hasProgramme) =>
      math.max(326.0, MediaQuery.textScalerOf(context).scale(326)) +
      (hasProgramme ? 134 - 46 : 76 - 40);

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final (shift, shiftMin) = NavDock.extents(link.facts);
    final scaler = MediaQuery.textScalerOf(context);
    return SliverPersistentHeader(
      pinned: true,
      delegate: _CoverDelegate(
        link: link,
        bottomAnchor: bottomAnchor,
        buildLabel: buildLabel,
        top: top,
        shift: shift,
        shiftMin: shiftMin,
        stage: math.max(326.0, scaler.scale(326)),
      ),
    );
  }
}

class _CoverDelegate extends SliverPersistentHeaderDelegate {
  const _CoverDelegate({
    required this.link,
    required this.bottomAnchor,
    required this.buildLabel,
    required this.top,
    required this.shift,
    required this.shiftMin,
    required this.stage,
  });

  final WeekendLink link;
  final GlobalKey? bottomAnchor;

  final String? buildLabel;

  /// The navigation's height expanded ([shift]) and collapsed.
  final double top, shift, shiftMin, stage;

  static const bar = 58.0;

  @override
  double get maxExtent => top + bar + stage + shift;

  @override
  double get minExtent => top + bar + shiftMin;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final progress = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final extent = math.max(minExtent, maxExtent - shrinkOffset);
    return _CoverFrame(
      key: bottomAnchor,
      delegate: this,
      progress: progress,
      extent: extent,
    );
  }

  @override
  bool shouldRebuild(_CoverDelegate old) =>
      old.link.facts != link.facts ||
      old.link.moment != link.moment ||
      old.link.choice != link.choice ||
      old.link.time != link.time ||
      old.link.display != link.display ||
      old.bottomAnchor != bottomAnchor ||
      old.buildLabel != buildLabel ||
      old.top != top ||
      old.shift != shift ||
      old.shiftMin != shiftMin ||
      old.stage != stage;
}

double _fade(double t, double from, double to) =>
    ((t - from) / (to - from)).clamp(0.0, 1.0);

/// The cover's colours. Dark keeps Race Command's film; light sets the same
/// composition in ink on a light Red Horizon ground.
class _Tone {
  const _Tone({
    required this.light,
    required this.ink,
    required this.soft,
    required this.accent,
    required this.numeral,
  });

  factory _Tone.of(MeridianPalette p) => p.isDark
      ? _Tone(
          light: false,
          ink: coverWhite,
          soft: coverSoft,
          accent: p.filmAccent,
          numeral: coverWhite.withValues(alpha: .2),
        )
      : _Tone(
          light: true,
          ink: p.ink,
          soft: p.muted,
          accent: p.accent,
          numeral: p.accent.withValues(alpha: .2),
        );

  final bool light;
  final Color ink, soft, accent, numeral;
}

class _CoverFrame extends StatelessWidget {
  const _CoverFrame({
    super.key,
    required this.delegate,
    required this.progress,
    required this.extent,
  });

  final _CoverDelegate delegate;
  final double progress, extent;

  static const _barLeft = 60.0;
  static const _barRight = 64.0;
  static const _placeTop = 22.0;
  static const _readoutTop = 43.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tone = _Tone.of(p);
    final link = delegate.link;
    final facts = link.facts;
    final barRight = link.hasClockChoice ? 152.0 : _barRight;
    final top = delegate.top;
    final width = MediaQuery.sizeOf(context).width;
    final motion = !MediaQuery.disableAnimationsOf(context);
    final eased = Curves.easeInOutSine.transform(progress);
    final artworkFade = 1 - _fade(progress, .12, .53);
    final factsFade = 1 - _fade(progress, .06, .30);
    final readoutFade = 1 - _fade(progress, .20, .45);
    final barFade = _fade(progress, .28, .58);
    // The navigation condenses late, never into the bar above it.
    final dockT = delegate.shift == delegate.shiftMin
        ? 0.0
        : NavDock.collapseOf(progress);
    final dock = math.min(
      lerpDouble(delegate.shift, delegate.shiftMin, dockT)!,
      extent - top - _CoverDelegate.bar,
    );

    // The place travels from the stage into the bar.
    final nameStyle = context.type
        .display(DisplayRole.hero, color: tone.ink)
        .copyWith(fontSize: 88, height: .92, letterSpacing: -2.6);
    final fitted = fitText(context, facts.place, nameStyle, width - 40);
    final nameSize = 88 * fitted.scale.clamp(.42, 1.0);
    final style = nameStyle.copyWith(
      fontSize: nameSize,
      letterSpacing: -nameSize * .03,
    );
    // fitText's size is already scaled: measure from the natural height.
    final nameHeight = fitted.size.height / fitted.scale * (nameSize / 88);
    final compactFit = fitText(
      context,
      facts.place,
      style.copyWith(fontSize: 22, letterSpacing: -.66),
      math.max(30, width - _barLeft - barRight),
    );
    final barSize = 22 * compactFit.scale;
    final barScale = barSize / nameSize;
    final nameTopExpanded = top + _CoverDelegate.bar + 176;
    final scale = motion ? lerpDouble(1, barScale, eased)! : 1.0;
    final stageBottom = extent - dock;
    final nameTop = motion
        ? math.min(
            lerpDouble(nameTopExpanded, top + _placeTop, eased)!,
            stageBottom - nameHeight * scale - 14,
          )
        : nameTopExpanded;
    final nameLeft = lerpDouble(20, _barLeft, eased)!;
    final compactLineTop = motion
        ? nameTop +
              nameHeight * scale +
              lerpDouble(
                5,
                _readoutTop - _placeTop - nameHeight * barScale,
                eased,
              )!
        : top + _readoutTop;
    final nameOpacity = motion ? 1.0 : 1 - barFade;

    // The round and format lines grow with the reader's text size; the
    // readout below them moves down with them rather than overlapping. At the
    // default size the approved offset (46) is kept.
    final roundStyle = context.type.label(
      8.5,
      color: tone.accent,
      tracking: 1.4,
    );
    final formatStyle = context.type.label(
      7.5,
      color: tone.soft,
      tracking: 1.2,
    );
    double lineHeight(TextStyle style) =>
        fitText(context, 'R', style, double.infinity).size.height;
    final readoutOffset = math.max(
      46.0,
      6 + lineHeight(roundStyle) + 5 + lineHeight(formatStyle) + 6,
    );
    // The compact line keeps clear of the build badge, however wide the
    // reader's text makes it.
    final badgeStyle = context.type.label(6.3, color: tone.soft, tracking: .7);
    final badgeRight = switch (delegate.buildLabel) {
      final badge? => math.max(
        143.0,
        60 +
            fitText(context, badge, badgeStyle, double.infinity).size.width +
            8,
      ),
      null => 0.0,
    };

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value:
          (tone.light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
              .copyWith(statusBarColor: Colors.transparent),
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (tone.light) ...[
              _Daylight(progress: progress),
              FrostGround(progress: progress, from: .5),
            ] else
              _Film(progress: progress),
            // Circuit and numeral recede as the title moves across the stage.
            Positioned(
              left: 0,
              right: 0,
              top: top + _CoverDelegate.bar - (motion ? 30 * eased : 0),
              height: delegate.stage,
              child: IgnorePointer(
                ignoring: true,
                child: Opacity(
                  opacity: artworkFade,
                  child: _Stage(link: link),
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 190,
              top: top + _CoverDelegate.bar + 6,
              child: Opacity(
                opacity: factsFade,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(facts.roundLabel, style: roundStyle),
                    const SizedBox(height: 5),
                    Text(
                      [
                        facts.formatCaps,
                        ?delegate.buildLabel,
                      ].where((part) => part.isNotEmpty).join('  /  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: formatStyle,
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 190,
              top:
                  top +
                  _CoverDelegate.bar +
                  readoutOffset -
                  (motion ? 44 * _fade(progress, .12, .46) : 0),
              child: ExcludeSemantics(
                excluding: barFade >= .5,
                child: Opacity(
                  opacity: readoutFade,
                  child: WeekendReadout(
                    link: link,
                    ink: tone.ink,
                    soft: tone.soft,
                    accent: tone.accent,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              top: nameTopExpanded + nameHeight + 4,
              child: Opacity(
                opacity: factsFade,
                child: _VenueFacts(facts: facts, tone: tone),
              ),
            ),
            if (!motion)
              Positioned(
                left: _barLeft,
                top: top + _placeTop,
                child: Opacity(
                  opacity: barFade,
                  child: Semantics(
                    header: true,
                    label: '${facts.race.name}, round ${facts.number}',
                    excludeSemantics: true,
                    hidden: barFade < .5,
                    child: Text(
                      facts.place,
                      style: style.copyWith(
                        fontSize: barSize,
                        letterSpacing: -.03 * barSize,
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: motion ? nameLeft : 20,
              top: nameTop,
              child: Opacity(
                opacity: nameOpacity,
                child: ExcludeSemantics(
                  excluding: !motion && barFade >= .5,
                  child: Transform.scale(
                    scale: scale,
                    alignment: Alignment.topLeft,
                    child: Semantics(
                      header: true,
                      label: '${facts.race.name}, round ${facts.number}',
                      child: ExcludeSemantics(
                        child: Text(facts.place, maxLines: 1, style: style),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // The shorter readout travels with the title into the bar.
            Positioned(
              left: motion ? nameLeft : _barLeft,
              right: math.max(barRight, badgeRight),
              top: compactLineTop,
              child: Opacity(
                opacity: barFade,
                child: ExcludeSemantics(
                  excluding: barFade < .5,
                  child: Text(
                    commandBarLine(link),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.label(
                      7.5,
                      color: tone.accent,
                      tracking: 1.1,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: _barLeft,
              right: barRight,
              top: top + 2,
              height: 20,
              child: FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: WeekendTitle(color: tone.ink),
              ),
            ),
            if (delegate.buildLabel case final badge? when barFade > 0)
              Positioned(
                right: 60,
                top: top + 44,
                child: Opacity(
                  opacity: barFade,
                  child: Text(
                    badge,
                    key: const ValueKey('weekend-build-label'),
                    style: badgeStyle,
                  ),
                ),
              ),
            Positioned(
              left: 4,
              right: 4,
              top: top + 5,
              child: Row(
                children: [
                  BackTile(link: link, film: !tone.light),
                  const Spacer(),
                  if (link.hasClockChoice)
                    TimeSwitch(link: link, film: !tone.light),
                  AppearanceTile(link: link, film: !tone.light),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: dock,
              child: NavDock.build(link, dockT),
            ),
          ],
        ),
      ),
    );
  }
}

/// The film ground: the dark of the race cover with a warm glow behind the
/// circuit and a cool one low left, both easing as the cover closes.
class _Film extends StatelessWidget {
  const _Film({required this.progress});
  final double progress;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final glow = 1 - progress * .7;
    return DecoratedBox(
      decoration: BoxDecoration(color: p.film),
      child: CustomPaint(
        painter: _FilmPainter(
          warm: p.filmAccent.withValues(alpha: .16 * glow),
          cool: coverSoft.withValues(alpha: .07 * glow),
          slash: coverWhite.withValues(alpha: .035),
        ),
      ),
    );
  }
}

class _FilmPainter extends CustomPainter {
  const _FilmPainter({
    required this.warm,
    required this.cool,
    required this.slash,
  });

  final Color warm, cool, slash;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(.55, -.35),
          radius: .95,
          colors: [warm, warm.withValues(alpha: 0)],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: Alignment.bottomLeft,
          radius: 1.1,
          colors: [cool, cool.withValues(alpha: 0)],
        ).createShader(rect),
    );
    // Two long brand slashes across the stage.
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * .1, h)
      ..lineTo(w * .1 + h * .32, 0)
      ..lineTo(w * .1 + h * .32 + 34, 0)
      ..lineTo(w * .1 + 34, h)
      ..close();
    canvas.drawPath(path, Paint()..color = slash);
    canvas.drawPath(
      path.shift(const Offset(52, 0)),
      Paint()..color = slash.withValues(alpha: slash.a * .6),
    );
  }

  @override
  bool shouldRepaint(_FilmPainter old) =>
      old.warm != warm || old.cool != cool || old.slash != slash;
}

/// The light ground: Red Horizon in daylight. A cool high wash over a warm
/// blush, a rose bloom behind the circuit, a cool one low left, fine grain
/// and the same two brand slashes in ink. It fades out at its foot into the
/// page, so the cover belongs to the screen rather than sitting on it; the
/// frost over it takes over as the cover closes.
class _Daylight extends StatelessWidget {
  const _Daylight({required this.progress});
  final double progress;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return CustomPaint(
      painter: _DaylightPainter(
        ink: p.ink,
        tint: p.tint,
        glow: 1 - progress * .6,
      ),
    );
  }
}

class _DaylightPainter extends CustomPainter {
  const _DaylightPainter({
    required this.ink,
    required this.tint,
    required this.glow,
  });

  final Color ink, tint;
  final double glow;

  static const _high = Color(0xffeef0f4);
  static const _rose = Color(0xffef9aa8);
  static const _cool = Color(0xff9fb4cf);
  static const _bloom = Color(0xffe0566e);

  static final _grain = () {
    final random = math.Random(7);
    return [
      for (var i = 0; i < 360; i++)
        Offset(random.nextDouble(), random.nextDouble()),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final w = size.width, h = size.height;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _high.withValues(alpha: .9),
            tint.withValues(alpha: .55),
            tint.withValues(alpha: 0),
          ],
          stops: const [0, .7, 1],
        ).createShader(rect),
    );
    void bloom(Offset centre, double radius, Color colour, double alpha) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  colour.withValues(alpha: alpha * glow),
                  colour.withValues(alpha: alpha * .35 * glow),
                  colour.withValues(alpha: 0),
                ],
                stops: const [0, .45, 1],
              ).createShader(
                Rect.fromCircle(
                  center: centre,
                  radius: math.min(radius, h - centre.dy),
                ),
              ),
      );
    }

    bloom(Offset(w * .74, h * .24), w * .6, _rose, .5);
    bloom(Offset(w * .06, h * .72), w * .55, _cool, .3);
    bloom(Offset(w * .62, h * .14), w * .28, _bloom, .1);
    final dot = Paint()..color = ink.withValues(alpha: .045);
    for (final g in _grain) {
      canvas.drawCircle(Offset(g.dx * w, g.dy * h * .85), .55, dot);
    }
    final slash = ink.withValues(alpha: .03);
    final path = Path()
      ..moveTo(w * .1, h)
      ..lineTo(w * .1 + h * .32, 0)
      ..lineTo(w * .1 + h * .32 + 34, 0)
      ..lineTo(w * .1 + 34, h)
      ..close();
    LinearGradient slashFade(Color color) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [color, color, color.withValues(alpha: 0)],
      stops: const [0, .72, 1],
    );
    canvas.drawPath(
      path,
      Paint()..shader = slashFade(slash).createShader(rect),
    );
    canvas.drawPath(
      path.shift(const Offset(52, 0)),
      Paint()
        ..shader = slashFade(
          slash.withValues(alpha: slash.a * .6),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_DaylightPainter old) =>
      old.glow != glow || old.ink != ink || old.tint != tint;
}

/// The light circuit, after Race Atmosphere: a fine wine core inside a soft
/// rose halo and a wide glow, with a faint flattened reflection, drawn on by
/// a point of light.
class _Filament extends CustomPainter {
  const _Filament({
    required this.shape,
    required this.draw,
    required this.glow,
  });

  final CircuitShape shape;
  final double draw, glow;

  static const _core = Color(0xff4b1824);
  static const _halo = Color(0xffe0566e);

  @override
  void paint(Canvas canvas, Size size) {
    final box = Rect.fromLTWH(0, 0, size.width, size.height * .86).deflate(22);
    final full = CircuitShape.pathOf(shape.placed(box));
    final path = partialPath(full, draw);
    final mirror = Matrix4.identity()
      ..translateByDouble(0, box.bottom + 8, 0, 1)
      ..scaleByDouble(1, -.24, 1, 1)
      ..translateByDouble(0, -box.bottom, 0, 1);
    canvas.drawPath(
      path.transform(mirror.storage),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = _halo.withValues(alpha: .12 * glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeJoin = StrokeJoin.round
        ..color = _halo.withValues(alpha: .2 * glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeJoin = StrokeJoin.round
        ..color = _halo.withValues(alpha: .38 * glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round
        ..color = _core,
    );
    if (draw < 1) {
      final at = tangentAt(full, draw);
      if (at != null) {
        canvas.drawCircle(
          at.position,
          10,
          Paint()
            ..color = _halo.withValues(alpha: .6)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
        );
        canvas.drawCircle(at.position, 2.4, Paint()..color = _core);
      }
    }
  }

  @override
  bool shouldRepaint(_Filament old) =>
      old.draw != draw || old.glow != glow || old.shape != shape;
}

/// The expanded artwork, layered behind the place and readout.
class _Stage extends StatelessWidget {
  const _Stage({required this.link});

  final WeekendLink link;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tone = _Tone.of(p);
    final f = link.facts;
    final shape = tone.light ? CircuitShape.of(f.layout) : null;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // The outlined round numeral, behind the circuit.
        Positioned(
          right: 6,
          top: 2,
          width: 260,
          height: 180,
          child: GhostNumeral(
            from: f.number,
            to: f.number,
            t: 1,
            direction: 1,
            color: tone.numeral,
          ),
        ),
        Positioned(
          right: 4,
          top: 0,
          width: 250,
          height: 184,
          child: PlayOnce(
            token: (f.race.round, link.moment),
            length: tone.light ? 1650 : 1500,
            builder: (context, t) => shape != null
                ? CustomPaint(
                    painter: _Filament(
                      shape: shape,
                      draw: Curves.easeInOutCubic.transform(phase(t, 0, .7)),
                      glow: Curves.easeOut.transform(phase(t, .35, 1)),
                    ),
                  )
                : CustomPaint(
                    painter: CircuitStroke(
                      layout: f.layout,
                      draw: Curves.easeInOutCubic.transform(phase(t, 0, .78)),
                      echo: Curves.easeOutCubic.transform(phase(t, .55, 1)),
                      line: coverWhite,
                      ribbon: p.filmAccent.withValues(alpha: .22),
                      pen: p.filmAccent,
                      echoColor: p.filmAccent.withValues(alpha: .3),
                      lineWidth: 2.2,
                      ribbonWidth: 9,
                      echoes: const [44, 28, 16],
                      inset: 22,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _VenueFacts extends StatelessWidget {
  const _VenueFacts({required this.facts, required this.tone});

  final WeekendFacts facts;
  final _Tone tone;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          facts.circuitLabel ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: type.body(12.5, color: tone.ink, bold: true),
        ),
        const SizedBox(height: 3),
        Text(
          [
            facts.weekdays,
            facts.utcOffset(TimeContext.track),
          ].where((part) => part.isNotEmpty).join('  /  '),
          maxLines: 1,
          overflow: TextOverflow.fade,
          softWrap: false,
          style: type.label(8, color: tone.soft, tracking: .5),
        ),
      ],
    );
  }
}
