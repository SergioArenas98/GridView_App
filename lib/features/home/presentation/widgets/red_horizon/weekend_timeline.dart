import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../../shared/domain/entities/enums.dart';
import 'cover_kit.dart';

/// The weekend on one axis: a column per track day and a tick for each session
/// at its local start. The axis is drawn solid up to the current clock, then a
/// lead-in runs to the live or next session, which carries the marker.
/// Completed sessions recede; the Grand Prix keeps the major tick.
class WeekendTimeline extends StatelessWidget {
  const WeekendTimeline({super.key, required this.facts});

  final CoverFacts facts;

  static const _tick = 8.0, _gap = 7.0, _codeGap = 5.0;

  /// Height for the current text scale, so the cover can reserve it.
  static double heightFor(TextScaler scaler) =>
      scaler.scale(9.65) * 1.2 +
      _gap +
      _tick * 2 +
      _codeGap +
      scaler.scale(10.15) * 1.2;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final sessions = facts.sessions;
    if (sessions.isEmpty) return const SizedBox.shrink();
    final dayKey = DateFormat('yyyy-MM-dd', facts.locale);
    String keyOf(DateTime utc) => dayKey.format(facts.sessionDate(utc));
    final days = {
      for (final session in sessions) keyOf(session.startTime!),
    }.toList();
    double hour(DateTime local) => local.hour + local.minute / 60;
    final hours = sessions.map((s) => hour(facts.sessionDate(s.startTime!)));
    final first = hours.reduce(math.min);
    final last = hours.reduce(math.max);
    // Keep the Lab's daytime scale for a daytime programme. Shift the usable
    // window when the selected clock puts the whole programme overnight.
    final overnight = last < 8 || first > 20;
    final startHour = overnight ? first - .8 : math.min(8.0, first - .8);
    final endHour = overnight ? last + .8 : math.max(22.0, last + .8);
    final scaler = MediaQuery.textScalerOf(context);
    final dayStyle = context.type.label(9, color: coverSoft, tracking: 1);
    final axis = scaler.scale(9.65) * 1.2 + _gap + _tick;
    final states = [for (final session in sessions) facts.state(session)];
    final focus = sessions.indexWhere((s) => s.id == facts.focus?.id);
    final live = facts.focusIsLive;
    return Semantics(
      label:
          'Weekend programme, ${facts.clockLabel}. '
          '${[for (final (i, s) in sessions.indexed) '${facts.name(s)} ${facts.when(s)}, ${switch (states[i]) {
              SessionState.completed => 'completed',
              SessionState.live => 'live now',
              SessionState.upcoming => i == focus ? 'next' : 'upcoming',
              SessionState.unconfirmed => 'status unavailable',
            }}'].join('. ')}',
      child: ExcludeSemantics(
        child: SizedBox(
          height: heightFor(scaler),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final column = width / days.length;
              double position(DateTime utc) {
                final local = facts.sessionDate(utc);
                final date = dayKey.format(local);
                final day = days.indexOf(date);
                if (day < 0) {
                  final next = days.indexWhere(
                    (key) => key.compareTo(date) > 0,
                  );
                  return next < 0 ? width : column * next;
                }
                return column * day +
                    column *
                        ((hour(local) - startHour) / (endHour - startHour))
                            .clamp(.08, .92);
              }

              final xs = [
                for (final session in sessions) position(session.startTime!),
              ];
              final now = position(facts.clock);
              final crowded = scaler.scale(10) > 13.5 || width < 300;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _TimelinePainter(
                        xs: xs,
                        states: states,
                        focus: focus,
                        race: sessions.indexWhere(
                          (s) => s.type == SessionType.race,
                        ),
                        now: now,
                        days: days.length,
                        axis: axis,
                        tick: _tick,
                        ink: coverWhite,
                        accent: p.filmAccent,
                      ),
                    ),
                  ),
                  for (final (index, day) in days.indexed)
                    Positioned(
                      left: column * index + (index == 0 ? 0 : 7),
                      top: 0,
                      child: Text(
                        facts
                            .date(
                              sessions
                                  .firstWhere((s) => keyOf(s.startTime!) == day)
                                  .startTime!,
                              'EEE d',
                            )
                            .toUpperCase(),
                        style: dayStyle,
                      ),
                    ),
                  for (final (index, session) in sessions.indexed)
                    if (!crowded ||
                        index == focus ||
                        session.type == SessionType.race)
                      Positioned(
                        left: xs[index],
                        key: ValueKey(('home-timeline-session', session.id)),
                        top: axis + _tick + _codeGap,
                        child: FractionalTranslation(
                          translation: const Offset(-.5, 0),
                          child: Text(
                            index == focus && live
                                ? '${sessionCode(session)} LIVE'
                                : sessionCode(session),
                            style: context.type.label(
                              9.5,
                              color: index == focus
                                  ? p.filmAccent
                                  : coverWhite.withValues(
                                      alpha: switch (states[index]) {
                                        _
                                            when session.type ==
                                                SessionType.race =>
                                          1,
                                        SessionState.completed => .46,
                                        _ => .72,
                                      },
                                    ),
                              tracking: .6,
                            ),
                          ),
                        ),
                      ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TimelinePainter extends CustomPainter {
  const _TimelinePainter({
    required this.xs,
    required this.states,
    required this.focus,
    required this.race,
    required this.now,
    required this.days,
    required this.axis,
    required this.tick,
    required this.ink,
    required this.accent,
  });

  final List<double> xs;
  final List<SessionState> states;
  final int focus, race, days;
  final double now, axis, tick;
  final Color ink, accent;

  @override
  void paint(Canvas canvas, Size size) {
    final hair = Paint()
      ..strokeWidth = 1
      ..color = ink.withValues(alpha: .26);
    canvas.drawLine(Offset(0, axis), Offset(size.width, axis), hair);
    final column = size.width / days;
    for (var i = 1; i < days; i++) {
      canvas.drawLine(
        Offset(column * i, 0),
        Offset(column * i, axis + tick),
        hair..color = ink.withValues(alpha: .18),
      );
    }
    // Elapsed weekend: solid up to the current clock.
    if (now > 0) {
      canvas.drawLine(
        Offset(0, axis),
        Offset(now, axis),
        Paint()
          ..strokeWidth = 2
          ..color = ink.withValues(alpha: .82),
      );
    }
    for (final (index, x) in xs.indexed) {
      final major = index == race;
      final done =
          states[index] == SessionState.completed ||
          states[index] == SessionState.unconfirmed;
      final reach = major ? tick : tick * .62;
      canvas.drawLine(
        Offset(x, axis - reach),
        Offset(x, axis + reach),
        Paint()
          ..strokeWidth = major ? 2 : 1.4
          ..color = ink.withValues(alpha: major ? 1 : (done ? .5 : .72)),
      );
    }
    if (focus < 0 || states[focus] == SessionState.unconfirmed) return;
    final marker = xs[focus];
    final live = states[focus] == SessionState.live;
    final start = math.min(now, marker);
    if (states[focus] != SessionState.completed && marker > start) {
      // The lead-in from the clock to the session that matters now.
      canvas.drawLine(
        Offset(start, axis),
        Offset(marker, axis),
        Paint()
          ..strokeWidth = 2
          ..shader =
              LinearGradient(
                colors: [accent.withValues(alpha: 0), accent],
              ).createShader(
                Rect.fromLTWH(start, axis - 1, math.max(1, marker - start), 2),
              ),
      );
    }
    if (live) {
      canvas.drawCircle(
        Offset(marker, axis),
        8.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = accent.withValues(alpha: .7),
      );
    }
    canvas.save();
    canvas.translate(marker, axis);
    canvas.rotate(math.pi / 4);
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: 8, height: 8),
      Paint()..color = accent,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TimelinePainter oldDelegate) =>
      focus != oldDelegate.focus ||
      race != oldDelegate.race ||
      now != oldDelegate.now ||
      days != oldDelegate.days ||
      axis != oldDelegate.axis ||
      ink != oldDelegate.ink ||
      accent != oldDelegate.accent ||
      !_same(xs, oldDelegate.xs) ||
      !_same(states, oldDelegate.states);

  static bool _same<T>(List<T> a, List<T> b) =>
      a.length == b.length &&
      [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((e) => e);
}
