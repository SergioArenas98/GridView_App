import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../../shared/domain/entities/race_result.dart';
import 'last_race_facts.dart';
import 'last_race_kit.dart';

/// Race Ticker: the points finishers on a horizontal timing board. The board
/// starts at the page margin and runs off the right edge, so the next driver
/// is always half in view. Cells snap one driver at a time; the strip ends on
/// the routes to the full classification and the other sessions.
class RaceTicker extends StatelessWidget {
  const RaceTicker({
    super.key,
    required this.facts,
    required this.actions,
    required this.margin,
  });

  final LastRaceFacts facts;
  final LastRaceActions actions;
  final double margin;

  static const cell = 150.0, endCell = 176.0, lean = .2;

  /// How far the board runs past the screen edge, so no right corner shows.
  static const bleed = 14.0;

  static double cellWidth(BuildContext context) =>
      cell * math.max(1, MediaQuery.textScalerOf(context).scale(14) / 14);

  static double heightFor(
    TextScaler scaler, {
    required bool hasTiming,
    required bool allTimed,
  }) {
    double line(double size, double height) => scaler.scale(size) * height;
    return 24 +
        line(46, .88) +
        4 +
        line(21, 1.06) +
        line(11, 1.24) +
        line(9.15, 1.2) +
        (allTimed ? 14 : 8) +
        (hasTiming ? 3 + 6 + line(14.65, 1.2) + 2 : 0) +
        line(9.15, 1.2);
  }

  @override
  Widget build(BuildContext context) {
    final finishers = facts.finishers;
    final timed = finishers.where((entry) => facts.value(entry) != null).length;
    final widest = finishers.fold<double>(
      0,
      (most, entry) => math.max(most, facts.gapSeconds(entry) ?? 0),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: margin),
          child: LastRaceTitle(
            onFull: actions.openResult,
            title: facts.module.showingEarlierClassification
                ? 'Latest cached result'
                : 'Last race',
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: margin),
          child: RaceIdentity(facts: facts),
        ),
        if (finishers.isEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(margin, 8, margin, 0),
            child: Text(facts.unavailable, style: context.type.body(12)),
          ),
        if (finishers.isNotEmpty) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: heightFor(
              MediaQuery.textScalerOf(context),
              hasTiming: timed > 0,
              allTimed: timed == finishers.length,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: margin,
                  right: -bleed,
                  top: 0,
                  bottom: 0,
                  child: Panel(
                    child: ListView(
                      // Its own storage slot, so the strip keeps its place
                      // across visits without colliding with other scrollers.
                      key: PageStorageKey((
                        'last-race-ticker',
                        facts.event.season,
                        facts.event.round,
                      )),
                      scrollDirection: Axis.horizontal,
                      physics: _CellSnap(extent: cellWidth(context)),
                      padding: EdgeInsets.only(right: margin + bleed),
                      children: [
                        for (final (index, entry) in finishers.indexed)
                          _Arrival(
                            // Only the cells in view on arrival slide in; the
                            // motion points the way the strip scrolls.
                            index: index < 4 ? index : null,
                            child: _TickerCell(
                              facts: facts,
                              entry: entry,
                              widest: widest,
                              first: index == 0,
                              onTap: () => actions.openDriver(entry.driverId),
                            ),
                          ),
                        _TickerEnd(facts: facts, actions: actions),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// The ticker's cells follow the Race Strip's run to the present: they start
/// while it slows into place, so the two arrive as one sequence.
const _follow = 700;

/// A cell sliding in from the right once, staggered by [index]. Cells that
/// arrive later by scrolling ([index] null) appear without it.
class _Arrival extends StatelessWidget {
  const _Arrival({required this.index, required this.child});

  final int? index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final order = index;
    if (order == null) return child;
    return Entrance(
      id: 'ticker-$order',
      delay: _follow + order * 70,
      length: 560,
      builder: (context, t) => Opacity(
        opacity: phase(t, 0, .7),
        child: Transform.translate(
          offset: Offset(36 * (1 - phase(t, 0, 1)), 0),
          child: child,
        ),
      ),
    );
  }
}

class _TickerCell extends StatelessWidget {
  const _TickerCell({
    required this.facts,
    required this.entry,
    required this.widest,
    required this.first,
    required this.onTap,
  });

  final LastRaceFacts facts;
  final RaceResultEntry entry;
  final double widest;
  final bool first;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final type = context.type;
    final winner = facts.module.winner?.driverId == entry.driverId;
    final gap = facts.gapSeconds(entry);
    final points = entry.points;
    final team = facts.team(entry);
    final color = facts.color(entry);
    final number = facts.number(entry);
    final driverName = facts.name(entry);
    final timing = facts.value(entry);
    return SizedBox(
      width: RaceTicker.cellWidth(context),
      child: CustomPaint(
        painter: _CellPainter(
          divider: first ? null : p.line,
          tint: winner ? p.tint : null,
        ),
        child: Semantics(
          button: true,
          label: facts.describe(entry),
          excludeSemantics: true,
          onTap: onTap,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.fromLTRB(first ? 14 : 22, 12, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${entry.position}',
                        style: type.carNumber(
                          46,
                          color: winner ? p.accent : p.ink,
                        ),
                      ),
                      const Spacer(),
                      if (number != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: NumberBadge(
                            number: number.toString(),
                            teamColor: color,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    facts.code(entry),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type
                        .display(DisplayRole.feature)
                        .copyWith(fontSize: 21, letterSpacing: .5),
                  ),
                  Text(
                    driverName ?? '',
                    style: type.body(11, color: p.muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Row(
                    children: [
                      if (color != null) ...[
                        CustomPaint(
                          size: const Size(5, 9),
                          painter: BladePainter(color: color),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          team?.toUpperCase() ?? '',
                          style: type.label(8.5, tracking: .5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  if (timing != null) ...[
                    if (winner || (gap != null && widest > 0))
                      SizedBox(
                        height: 3,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: winner
                              ? _ChequerPainter(p.ink)
                              : _DeltaPainter(
                                  share: (gap ?? 0) / widest,
                                  track: p.line,
                                  fill: color ?? p.muted,
                                ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      timing,
                      style: type.timing(14, color: p.ink),
                      maxLines: 1,
                      softWrap: false,
                    ),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    points != null
                        ? facts.format.points(points).toUpperCase()
                        : '',
                    style: type.label(8.5, tracking: .5),
                    maxLines: 1,
                    softWrap: false,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The end of the strip: the full classification and the other sessions.
class _TickerEnd extends StatelessWidget {
  const _TickerEnd({required this.facts, required this.actions});

  final LastRaceFacts facts;
  final LastRaceActions actions;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final retired = facts.retired;
    return SizedBox(
      width:
          RaceTicker.endCell * RaceTicker.cellWidth(context) / RaceTicker.cell,
      child: CustomPaint(
        painter: _CellPainter(divider: p.line),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                // Its own node: without it Android merges the link into the
                // whole card and centres the target on the session links.
                child: Semantics(
                  container: true,
                  button: true,
                  child: InkWell(
                    onTap: actions.openResult,
                    borderRadius: SurfaceCorner.button.circular,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 8, 4, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            [
                              '${facts.classified} CLASSIFIED',
                              if (retired > 0) '$retired RETIRED',
                            ].join(' · '),
                            style: context.type.label(8.5, tracking: .5),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  'Full classification',
                                  style: context.type.control(13, color: p.sea),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 15,
                                color: p.sea,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The cell's leaning divider at its leading edge and the winner's tint.
class _CellPainter extends CustomPainter {
  const _CellPainter({this.divider, this.tint});

  final Color? divider, tint;

  @override
  void paint(Canvas canvas, Size size) {
    if (tint case final colour?) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = LinearGradient(
            colors: [
              colour.withValues(alpha: .62),
              colour.withValues(alpha: 0),
            ],
          ).createShader(Offset.zero & size),
      );
    }
    if (divider case final colour?) {
      const inset = 12.0;
      final run = RaceTicker.lean * (size.height - inset * 2) / 2;
      canvas.drawLine(
        Offset(run, inset),
        Offset(-run, size.height - inset),
        Paint()
          ..strokeWidth = 1
          ..color = colour.withValues(alpha: .8),
      );
    }
  }

  @override
  bool shouldRepaint(_CellPainter oldDelegate) =>
      divider != oldDelegate.divider || tint != oldDelegate.tint;
}

/// The gap to the winner against the widest gap on the board.
class _DeltaPainter extends CustomPainter {
  const _DeltaPainter({
    required this.share,
    required this.track,
    required this.fill,
  });

  final double share;
  final Color track, fill;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final end = size.width * share.clamp(.03, 1.0);
    canvas
      ..drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()
          ..strokeWidth = 1
          ..color = track.withValues(alpha: .55),
      )
      ..drawLine(
        Offset(0, y),
        Offset(end, y),
        Paint()
          ..strokeWidth = size.height
          ..color = fill,
      );
  }

  @override
  bool shouldRepaint(_DeltaPainter oldDelegate) =>
      share != oldDelegate.share ||
      track != oldDelegate.track ||
      fill != oldDelegate.fill;
}

/// A chequered tape for the winner, fading along its length.
class _ChequerPainter extends CustomPainter {
  const _ChequerPainter(this.ink);

  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final square = size.height / 2;
    final count = (size.width / square).floor();
    for (var i = 0; i < count; i++) {
      final alpha = .85 * (1 - i / count);
      final paint = Paint()..color = ink.withValues(alpha: alpha);
      canvas.drawRect(
        Rect.fromLTWH(i * square, i.isEven ? 0 : square, square, square),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ChequerPainter oldDelegate) => ink != oldDelegate.ink;
}

/// Lands a fling on a cell edge, so a driver is never cut at the left margin.
class _CellSnap extends ScrollPhysics {
  const _CellSnap({required this.extent, super.parent});

  final double extent;

  @override
  _CellSnap applyTo(ScrollPhysics? ancestor) =>
      _CellSnap(extent: extent, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    final free = super.createBallisticSimulation(position, velocity);
    final landing = free?.x(double.infinity) ?? position.pixels;
    final target = ((landing / extent).roundToDouble() * extent).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels).abs() < tolerance.distance &&
        velocity.abs() < tolerance.velocity) {
      return null;
    }
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }
}
