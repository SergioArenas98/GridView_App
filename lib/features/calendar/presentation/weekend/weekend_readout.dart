import 'package:flutter/material.dart';

import 'holding_sheet.dart' show LiveDot;
import 'state_marks.dart';

/// What the cover says about the weekend as a whole, independent of the
/// session chosen beneath it.
enum ReadoutKind {
  /// Before the first session: its name, the time left, its start.
  first,

  /// Between sessions: the next one.
  next,

  /// A session under way: which, how long since its start, its end.
  live,

  /// A winner the replay confirms: the Grand Prix classification, or the
  /// season summary where the weekend's classifications are not held.
  winner,

  /// The Grand Prix is past its end, its classification not yet published.
  pending,

  /// The weekend was run; the replay holds no result for it.
  run,

  /// No programme in the replay yet: the days to the weekend.
  toCome,
}

/// The readout's content: a label naming what it is about, one figure or
/// value, and a line beneath.
class Readout {
  const Readout({
    required this.kind,
    required this.label,
    required this.mark,
    required this.sub,
    required this.spoken,
    this.segments,
    this.value,
    this.first,
    this.teamInk,
    this.approach,
  });

  final ReadoutKind kind;
  final String label, sub, spoken;
  final Mark mark;
  final List<ClockSegment>? segments;

  /// Words in place of figures, or a winner's family name.
  final String? value;

  /// A winner's first name and team.
  final String? first;
  final Color? teamInk;

  /// Time left, inside the last hour before a session.
  final Duration? approach;

  Object get key => (kind, label, approach != null);
}

Readout readoutOf(WeekendLink link) {
  final f = link.facts;
  final gp = f.raceSession;
  final raceResult = gp == null ? null : f.classification(gp);
  final winner = gp == null ? null : f.leader(gp);
  if (winner != null) {
    final parts = driverName(winner).split(' ');
    final label = raceResult?.status == ResultStatus.finalResult
        ? 'RACE WINNER'
        : raceResult?.status == ResultStatus.provisional
        ? 'PROVISIONAL LEADER'
        : 'CLASSIFICATION LEADER';
    return Readout(
      kind: ReadoutKind.winner,
      label: label,
      mark: Mark.published,
      value: parts.last.toUpperCase(),
      first: parts.take(parts.length - 1).join(' '),
      teamInk: teamColor(winner),
      sub: teamName(winner).toUpperCase(),
      spoken: '$label, ${driverName(winner)}',
    );
  }
  if (f.live case final session?) {
    return _word(
      ReadoutKind.live,
      'WEEKEND LIVE',
      Mark.live,
      session.name,
      'SESSION UNDER WAY',
    );
  }
  if (f.liveStatusFresh &&
      f.race.status == EventStatus.inProgress &&
      !f.raceCompleted) {
    return _word(
      ReadoutKind.live,
      'WEEKEND LIVE',
      Mark.live,
      'Weekend under way',
      'SESSION STATUS UNAVAILABLE',
    );
  }
  if (raceResult != null) {
    return _word(
      ReadoutKind.run,
      'GRAND PRIX',
      Mark.published,
      'Classification',
      'RESULTS AVAILABLE',
    );
  }
  if (f.raceCompleted) {
    return _word(
      ReadoutKind.pending,
      'PUBLICATION',
      Mark.pending,
      'Race completed',
      'CLASSIFICATION PENDING',
    );
  }
  if (f.next case final next?) {
    final left = next.start!.difference(f.clock);
    final first = f.sessions.every(
      (s) => f.resultState(s) == ResultState.scheduled,
    );
    return Readout(
      kind: first ? ReadoutKind.first : ReadoutKind.next,
      label: '${first ? 'FIRST SESSION' : 'NEXT'} · ${next.name.toUpperCase()}',
      mark: Mark.next,
      segments: coarseSegments(left),
      sub: link.when(next.start).toUpperCase(),
      approach: left <= const Duration(hours: 1) ? left : null,
      spoken: '${next.name}, ${f.countdown(next.start)}',
    );
  }
  if (f.race.status == EventStatus.cancelled ||
      f.race.status == EventStatus.postponed) {
    return _word(
      ReadoutKind.toCome,
      'WEEKEND STATUS',
      Mark.missing,
      f.race.status == EventStatus.cancelled ? 'Cancelled' : 'Postponed',
      '',
    );
  }
  if (gp != null && f.resultState(gp) == ResultState.elapsed) {
    return _word(
      ReadoutKind.pending,
      'WEEKEND STATUS',
      Mark.pending,
      'Schedule elapsed',
      'RACE CLASSIFICATION UNPUBLISHED',
    );
  }
  return _word(
    ReadoutKind.toCome,
    'WEEKEND STATUS',
    Mark.missing,
    'Awaiting schedule',
    f.weekdays.toUpperCase(),
  );
}

Readout _word(
  ReadoutKind kind,
  String label,
  Mark mark,
  String value,
  String sub,
) => Readout(
  kind: kind,
  label: label,
  mark: mark,
  value: value,
  sub: sub,
  spoken: '$label, $value, $sub',
);

class WeekendReadout extends StatelessWidget {
  const WeekendReadout({
    super.key,
    required this.link,
    required this.ink,
    required this.soft,
    required this.accent,
  });

  final WeekendLink link;
  final Color ink, soft, accent;

  @override
  Widget build(BuildContext context) {
    final r = readoutOf(link);
    return AnimatedSwitcher(
      duration: duration(context, 280),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topLeft,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, .045),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(
        key: ValueKey(r.key),
        child: _ReadoutBody(r: r, ink: ink, soft: soft, accent: accent),
      ),
    );
  }
}

class _ReadoutBody extends StatelessWidget {
  const _ReadoutBody({
    required this.r,
    required this.ink,
    required this.soft,
    required this.accent,
  });

  final Readout r;
  final Color ink, soft, accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final type = context.type;
    final tone = DockTone.of(p);
    final approach = r.approach;
    final figureColour = approach != null || r.kind == ReadoutKind.live
        ? accent
        : ink;
    final Widget value;
    if (r.segments case final segments?) {
      value = ClockFigure(
        segments: segments,
        size: 38,
        color: figureColour,
        unitColor: soft,
      );
    } else if (r.first case final first?) {
      value = Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Wide enough for the blade's lean at this height (0.22 × 34).
          TeamSlash(r.teamInk, height: 34, width: 12),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(first, maxLines: 1, style: type.body(11.5, color: soft)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    r.value!,
                    maxLines: 1,
                    style: type.carNumber(27, color: ink),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else {
      value = Text(
        r.value ?? '',
        maxLines: 2,
        style: type
            .control(17, color: ink)
            .copyWith(fontStyle: FontStyle.italic, height: 1.05),
      );
    }
    return Semantics(
      label: r.spoken,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (r.mark == Mark.live)
                LiveDot(color: accent, rest: tone.light ? p.tint : coverWhite)
              else
                MarkGlyph(r.mark, tone: tone, width: 13, height: 5),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  r.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.label(
                    7.5,
                    color: r.mark == Mark.live ? accent : soft,
                    tracking: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          value,
          const SizedBox(height: 6),
          Text(
            r.sub,
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: type.label(7, color: soft, tracking: 1),
          ),
          if (approach != null) ...[
            const SizedBox(height: 7),
            ApproachPips(left: approach, ink: ink, accent: accent),
          ],
        ],
      ),
    );
  }
}

String commandBarLine(WeekendLink link) {
  final readout = readoutOf(link);
  final next = link.facts.next;
  final compact =
      (readout.kind == ReadoutKind.next || readout.kind == ReadoutKind.first) &&
          next != null
      ? '${next.code} ${link.facts.countdown(next.start)}'
      : [readout.label, readout.value].whereType<String>().join(' · ');
  return 'R${link.facts.number} · ${compact.toUpperCase()}';
}
