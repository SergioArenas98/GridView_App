import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../../../core/theme/red_horizon/blade_border.dart';
import '../../../../../core/theme/red_horizon/red_horizon.dart';
import 'cover_facts.dart' show two;
import 'cover_kit.dart' show coverSoft, coverWhite;
import 'last_race_kit.dart' show BladePainter;
import 'route_facts.dart';

/// Race Strip: the season rounds in a row of leaning blades, edge to edge. The
/// space between two blades follows the weeks between their races, so
/// back-to-backs lock together and the long breaks open with their length.
/// Completed rounds carry their winner, the next is a film blade, the rest
/// wait in outline with their dates. Each blade opens its Grand Prix. On the first visit the strip runs from round 1 up to the present;
/// after that it keeps its position while the app runs.
class RaceStrip extends StatefulWidget {
  const RaceStrip({
    super.key,
    required this.facts,
    required this.openRound,
    required this.openCalendar,
    this.margin = 19,
  });

  final SeasonRouteFacts facts;
  final ValueChanged<int> openRound;
  final VoidCallback openCalendar;
  final double margin;

  static const blade = 60.0, nextBlade = 112.0, endBlade = 120.0, lean = .14;

  /// How much the blades grow with large text: 1 at the standard text size,
  /// so they keep their widths there.
  static double growth(TextScaler scaler) => math.max(1, scaler.scale(12) / 12);

  /// The gap before a round raced [weeks] after the previous one.
  static double gap(int weeks) => switch (weeks) {
    <= 1 => 5,
    2 => 13,
    3 => 22,
    _ => 30,
  };

  @override
  State<RaceStrip> createState() => _RaceStripState();
}

class _RaceStripState extends State<RaceStrip> {
  late final ScrollController controller;
  bool positioned = false;
  double grow = 1;

  SeasonRouteFacts get facts => widget.facts;

  double width(RouteRound round) =>
      (round.highlighted ? RaceStrip.nextBlade : RaceStrip.blade) * grow;

  @override
  void initState() {
    super.initState();
    controller = ScrollController(keepScrollOffset: false)
      ..addListener(() {
        PageStorage.maybeOf(
          context,
        )?.writeState(context, controller.offset, identifier: widget.key);
      });
  }

  /// The present: the latest round in full at the margin, the one before it
  /// just in view.
  double get target {
    final latest = facts.anchor;
    if (latest < 1) return 0;
    var start = 0.0;
    for (final (index, round) in facts.rounds.take(latest + 1).indexed) {
      if (index > 0) start += RaceStrip.gap(round.weeksAfterPrevious ?? 0);
      if (index < latest) start += width(round);
    }
    return start - 26 * grow;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    grow = RaceStrip.growth(MediaQuery.textScalerOf(context));
    if (positioned) return;
    positioned = true;
    final animate = !MediaQuery.disableAnimationsOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !controller.hasClients) return;
      final previous =
          PageStorage.maybeOf(
                context,
              )?.readState(context, identifier: widget.key)
              as double?;
      final end = (previous ?? target).clamp(
        0.0,
        controller.position.maxScrollExtent,
      );
      if (!animate || previous != null || end == 0) {
        controller.jumpTo(end);
        return;
      }
      // A short hold, then the run from round 1 up to the present. A drag
      // on the strip takes over from it at once.
      await controller.animateTo(
        end,
        duration: const Duration(milliseconds: 1320),
        curve: const Interval(.24, 1, curve: Curves.easeInOutCubic),
      );
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final scaler = MediaQuery.textScalerOf(context);
    final bladeHeight = math.max(52 + scaler.scale(12), 64 * grow);
    final children = <Widget>[];
    for (final (index, round) in facts.rounds.indexed) {
      if (index > 0) {
        children.add(_Gap(weeks: round.weeksAfterPrevious ?? 0));
      }
      children.add(
        _RoundBlade(
          round: round,
          facts: facts,
          width: width(round),
          height: bladeHeight,
          onTap: () => widget.openRound(round.round),
        ),
      );
    }
    children
      ..add(SizedBox(width: RaceStrip.gap(2)))
      ..add(
        _EndBlade(
          width: RaceStrip.endBlade * grow,
          height: bladeHeight,
          onTap: widget.openCalendar,
          label: 'Season atlas',
        ),
      );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.margin),
          child: Semantics(
            label: facts.summary,
            child: ExcludeSemantics(
              // With large text the right-hand count gives way first.
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'SEASON ROUTE',
                        style: context.type.label(8, tracking: 1.2),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${two(facts.completed)}/${facts.total}',
                        style: context.type.timing(10, color: p.ink),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      facts.remainingLabel,
                      style: context.type.label(8, tracking: 1),
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 7),
        SizedBox(
          key: const ValueKey<String>('home-race-strip'),
          height: bladeHeight,
          child: SingleChildScrollView(
            controller: controller,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: widget.margin),
            child: Row(children: children),
          ),
        ),
      ],
    );
  }
}

/// The weeks between two races: tight for a back-to-back, open for a break,
/// with its length written in from three weeks.
class _Gap extends StatelessWidget {
  const _Gap({required this.weeks});

  final int weeks;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final width = RaceStrip.gap(weeks);
    if (weeks < 3) return SizedBox(width: width);
    return SizedBox(
      width: width,
      child: Center(
        child: RotatedBox(
          quarterTurns: 3,
          child: Text(
            '$weeks WK',
            style: context.type.label(
              7,
              color: p.muted.withValues(alpha: .7),
              tracking: 1,
            ),
            maxLines: 1,
          ),
        ),
      ),
    );
  }
}

class _RoundBlade extends StatelessWidget {
  const _RoundBlade({
    required this.round,
    required this.facts,
    required this.width,
    required this.height,
    required this.onTap,
  });

  final RouteRound round;
  final SeasonRouteFacts facts;
  final double width, height;
  final VoidCallback onTap;

  String get spoken {
    final head = 'Round ${round.round}, ${round.event.grandPrix.name}';
    if (round.winner case final winner?) return '$head, won by ${winner.name}';
    return [
      head,
      if (round.highlighted) round.marker,
      if (round.elapsed && !round.highlighted) 'schedule elapsed',
      if (round.awaitingResults) 'results pending',
      ?round.dates,
      if (round.sprint) 'sprint weekend',
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final run = RaceStrip.lean * height;
    final Color fill, edge;
    if (round.highlighted) {
      fill = p.film;
      edge = p.film;
    } else if (round.done) {
      fill = p.glass;
      edge = p.line.withValues(alpha: .74);
    } else {
      fill = p.surface.withValues(alpha: p.isDark ? .18 : .32);
      edge = p.line.withValues(alpha: .62);
    }
    final shape = HorizonBladeBorder(
      lean: RaceStrip.lean,
      side: BorderSide(color: edge),
    );
    // Rows step left with the lean.
    EdgeInsets row(double y) =>
        EdgeInsets.only(left: run * (1 - y) + 6, right: run * y + 4);
    final number = round.highlighted
        ? p.filmAccent
        : p.ink.withValues(alpha: round.done ? .58 : .5);
    return Semantics(
      button: true,
      label: spoken,
      onTap: onTap,
      child: ExcludeSemantics(
        child: SizedBox(
          key: ValueKey('home-race-round-${round.round}'),
          width: width,
          height: height,
          child: Material(
            color: fill,
            shape: shape,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              customBorder: shape,
              splashColor: round.highlighted
                  ? p.filmAccent.withValues(alpha: .16)
                  : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: row(.1),
                      child: Row(
                        children: [
                          Text(
                            two(round.round),
                            style: context.type
                                .carNumber(15, color: number)
                                .copyWith(height: 1),
                          ),
                          if (round.highlighted) ...[
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                round.marker,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.type.label(
                                  7.5,
                                  color: p.filmAccent,
                                  tracking: 1.2,
                                ),
                              ),
                            ),
                          ] else
                            const Spacer(),
                          if (round.sprint)
                            Text(
                              round.highlighted ? 'SPRINT' : 'S',
                              style: context.type.label(
                                7,
                                color: round.highlighted ? coverSoft : p.accent,
                                tracking: .9,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Padding(
                      padding: row(.5),
                      child: Row(
                        children: [
                          Flexible(
                            flex: round.highlighted ? 0 : 1,
                            child: Text(
                              round.code,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.type.body(
                                12,
                                bold: true,
                                color: round.highlighted
                                    ? coverWhite
                                    : p.ink.withValues(
                                        alpha: round.done ? 1 : .82,
                                      ),
                              ),
                            ),
                          ),
                          if (round.highlighted) ...[
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                round.place,
                                style: context.type.body(11, color: coverSoft),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Padding(padding: row(.9), child: _foot(context)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _foot(BuildContext context) {
    final p = context.palette;
    if (round.winner case final winner?) {
      return Row(
        children: [
          if (winner.color case final color?) ...[
            CustomPaint(
              size: const Size(5, 9),
              painter: BladePainter(color: color, lean: .25),
            ),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              winner.code,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.type.label(
                8,
                color: round.highlighted ? coverWhite : p.ink,
                tracking: .7,
              ),
            ),
          ),
        ],
      );
    }
    final date = round.raceDay;
    final day = date == null
        ? ''
        : DateFormat(
            'd MMM',
            facts.format.time.locale,
          ).format(date).toUpperCase();
    return Text(
      round.highlighted
          ? round.dates?.toUpperCase() ?? day
          : round.elapsed
          ? 'ELAPSED'
          : day,
      style: context.type.label(
        7.5,
        color: round.highlighted ? coverSoft : p.muted,
        tracking: .7,
      ),
      maxLines: 1,
      overflow: TextOverflow.clip,
    );
  }
}

/// The route to the whole calendar, following the final round.
class _EndBlade extends StatelessWidget {
  const _EndBlade({
    required this.width,
    required this.height,
    required this.onTap,
    required this.label,
  });

  final double width, height;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final shape = HorizonBladeBorder(
      lean: RaceStrip.lean,
      side: BorderSide(color: p.line.withValues(alpha: .74)),
    );
    final run = RaceStrip.lean * height;
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: SizedBox(
          width: width,
          height: height,
          child: Material(
            color: p.glass,
            shape: shape,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              customBorder: shape,
              child: Padding(
                padding: EdgeInsets.fromLTRB(run * .5 + 8, 8, run + 6, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: context.type.control(12, color: p.sea),
                      maxLines: 1,
                      softWrap: false,
                    ),
                    const SizedBox(height: 4),
                    Icon(Icons.arrow_forward_rounded, size: 16, color: p.sea),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
