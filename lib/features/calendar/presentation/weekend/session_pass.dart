import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';

import 'nav_kit.dart';

/// Concept 4, Session Pass: every session is an angular pass; the chosen
/// one opens into a raised credential with its day, start and end in both
/// clocks, its length and state, and how far it sits from its neighbours.
/// The others stand aside as narrow passes that still carry their code,
/// start and state. A swipe across the passes steps the session.
/// Collapsed, the passes become a compact strip with the chosen one named.
class SessionPass extends StatelessWidget {
  const SessionPass({super.key, required this.link, required this.t});

  final WeekendLink link;
  final double t;

  static const expanded = 134.0, collapsed = 46.0;

  @override
  Widget build(BuildContext context) {
    final f = link.facts;
    final tone = DockTone.of(context.palette);
    final type = context.type;
    final days = f.days(link.time);
    final sessions = [for (final d in days) ...d.sessions];
    final selected = link.session;
    final index = sessions.indexWhere((session) => session == selected);
    final target = _PassSelection({?selected: 1});
    final band = 1 - fade(t, .14, .46);
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth - 28;
        final top = lerp(8, 6, t);
        final passH = lerp(94, 34, t);
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v.abs() > 250) link.selectStep(v < 0 ? 1 : -1);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: TweenAnimationBuilder<_PassSelection>(
              key: ValueKey(f.race.id),
              tween: _SelectionTween(target),
              duration: duration(context, 300),
              curve: Curves.easeOutCubic,
              builder: (context, selection, _) {
                final open = lerp(3.4, 2.7, t);
                final amounts = [
                  for (final session in sessions)
                    selection.amounts[session] ?? 0.0,
                ];
                final weights = [
                  for (final amount in amounts) 1 + (open - 1) * amount,
                ];
                final rects = _rects(days, weights, w);
                final order = [
                  for (final (i, _) in sessions.indexed)
                    if (i != index) i,
                  if (index >= 0) index,
                ];
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (band > 0)
                      for (final (d, day) in days.indexed)
                        Builder(
                          builder: (context) {
                            final first = days
                                .take(d)
                                .fold(0, (n, x) => n + x.sessions.length);
                            final last = first + day.sessions.length - 1;
                            return Positioned(
                              left: rects[first].$1,
                              width: rects[last].$2 - rects[first].$1,
                              top: top + passH + 7,
                              height: 12,
                              child: Opacity(
                                opacity: band,
                                child: _DayBand(
                                  label: f
                                      .dayBand(
                                        day.sessions.first.start,
                                        link.time,
                                      )
                                      .toUpperCase(),
                                  tone: tone,
                                ),
                              ),
                            );
                          },
                        ),
                    for (final i in order)
                      Positioned(
                        key: ValueKey(sessions[i]),
                        left: rects[i].$1,
                        width: rects[i].$2 - rects[i].$1,
                        top: top - 3 * amounts[i] * (1 - t),
                        height: passH + 6 * amounts[i] * (1 - t),
                        child: _Pass(
                          link: link,
                          session: sessions[i],
                          previous: i > 0 ? sessions[i - 1] : null,
                          next: i + 1 < sessions.length
                              ? sessions[i + 1]
                              : null,
                          on: amounts[i],
                          t: t,
                          tone: tone,
                          type: type,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  static List<(double, double)> _rects(
    List<WeekendDay> days,
    List<double> weights,
    double w,
  ) {
    const dayGap = 9.0, gap = 4.0;
    final n = weights.length;
    final gaps = dayGap * (days.length - 1) + gap * (n - days.length);
    final unit = (w - gaps) / weights.fold(0.0, (a, b) => a + b);
    final out = <(double, double)>[];
    var x = 0.0;
    var k = 0;
    for (final (d, day) in days.indexed) {
      for (final (i, _) in day.sessions.indexed) {
        if (i > 0) x += gap;
        if (i == 0 && d > 0) x += dayGap;
        final width = weights[k] * unit;
        out.add((x, x + width));
        x += width;
        k++;
      }
    }
    return out;
  }
}

/// Interpolate each pass directly, so a jump across days only moves the
/// previous and chosen passes. An interrupted tween keeps its current widths.
class _PassSelection {
  const _PassSelection(this.amounts);

  final Map<WeekendSession, double> amounts;

  @override
  bool operator ==(Object other) =>
      other is _PassSelection && mapEquals(amounts, other.amounts);

  @override
  int get hashCode => Object.hashAllUnordered(
    amounts.entries.map((entry) => Object.hash(entry.key, entry.value)),
  );
}

class _SelectionTween extends Tween<_PassSelection> {
  _SelectionTween(_PassSelection end) : super(end: end);

  @override
  _PassSelection lerp(double t) {
    final from = begin!.amounts;
    final to = end!.amounts;
    return _PassSelection({
      for (final session in {...from.keys, ...to.keys})
        session: lerpDouble(from[session] ?? 0, to[session] ?? 0, t)!,
    });
  }
}

class _DayBand extends StatelessWidget {
  const _DayBand({required this.label, required this.tone});
  final String label;
  final DockTone tone;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(width: 1, height: 8, color: tone.soft),
      const SizedBox(width: 4),
      Flexible(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.type.label(6.8, color: tone.soft, tracking: 1.3),
        ),
      ),
      const SizedBox(width: 6),
      Expanded(child: Container(height: 1, color: tone.faint)),
    ],
  );
}

class _Pass extends StatelessWidget {
  const _Pass({
    required this.link,
    required this.session,
    required this.previous,
    required this.next,
    required this.on,
    required this.t,
    required this.tone,
    required this.type,
  });

  final WeekendLink link;
  final WeekendSession session;
  final WeekendSession? previous, next;
  final double on, t;
  final DockTone tone;
  final PerformanceTypography type;

  @override
  Widget build(BuildContext context) {
    final f = link.facts;
    final s = session;
    final mark = markOf(f, s);
    final detail = 1 - fade(t, .23, .52);
    final compact = fade(t, .34, .58);
    final narrowIn = 1 - fade(on, .18, .58);
    final openIn = fade(on, .35, .76);
    return Semantics(
      button: true,
      selected: s == link.session,
      label:
          '${spokenSession(link, s)}'
          '${s == f.relevant ? ', current' : ''}',
      onTap: () => chooseSession(link, s),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => chooseSession(link, s),
        child: CustomPaint(
          painter: _PassFrame(tone: tone, on: on, mark: mark, t: t),
          child: ClipPath(
            clipper: _CutClip(),
            child: Stack(
              children: [
                if (openIn * detail > 0)
                  Positioned(
                    right: -4,
                    bottom: -12,
                    child: Opacity(
                      opacity: openIn * detail,
                      child: Text(
                        s.code,
                        style: type.carNumber(
                          62,
                          color: tone.ink.withValues(
                            alpha: tone.light ? .06 : .08,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (narrowIn * detail > 0)
                  Positioned.fill(
                    child: Opacity(
                      opacity: narrowIn * detail,
                      child: OverflowBox(
                        alignment: Alignment.topLeft,
                        minHeight: 94,
                        maxHeight: 94,
                        child: _Narrow(
                          link: link,
                          session: s,
                          mark: mark,
                          tone: tone,
                        ),
                      ),
                    ),
                  ),
                if (openIn * detail > 0)
                  Positioned.fill(
                    child: Opacity(
                      opacity: openIn * detail,
                      // Laid out at its open size while the pass opens or
                      // closes, so its lines never rewrap mid-motion.
                      child: LayoutBuilder(
                        builder: (context, c) => OverflowBox(
                          alignment: Alignment.topLeft,
                          minWidth: c.maxWidth < 150 ? 150 : c.maxWidth,
                          maxWidth: c.maxWidth < 150 ? 150 : c.maxWidth,
                          minHeight: 100,
                          maxHeight: 100,
                          child: _Open(
                            link: link,
                            session: s,
                            previous: previous,
                            next: next,
                            mark: mark,
                            tone: tone,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (compact * narrowIn > 0)
                  Positioned.fill(
                    child: Opacity(
                      opacity: compact * narrowIn,
                      child: Center(child: _code(context, s, 13)),
                    ),
                  ),
                if (compact * openIn > 0)
                  Positioned.fill(
                    child: Opacity(
                      opacity: compact * openIn,
                      child: Center(
                        child: _OpenCompact(link: link, session: s, tone: tone),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _code(BuildContext context, WeekendSession s, double size) => Text(
    s.code,
    maxLines: 1,
    style: type
        .control(size, color: tone.ink)
        .copyWith(fontStyle: FontStyle.italic),
  );
}

/// A pass standing aside: code, state glyph, start, state.
class _Narrow extends StatelessWidget {
  const _Narrow({
    required this.link,
    required this.session,
    required this.mark,
    required this.tone,
  });

  final WeekendLink link;
  final WeekendSession session;
  final Mark mark;
  final DockTone tone;

  @override
  Widget build(BuildContext context) {
    final f = link.facts;
    final type = context.type;
    final leader = f.leader(session);
    return Padding(
      padding: const EdgeInsets.fromLTRB(7, 9, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LargeTextFit(
            child: Text(
              session.code,
              maxLines: 1,
              style: type
                  .control(14, color: tone.ink)
                  .copyWith(fontStyle: FontStyle.italic),
            ),
          ),
          const SizedBox(height: 5),
          MarkGlyph(mark, tone: tone, width: 12, height: 5),
          const Spacer(),
          LargeTextFit(
            child: Text(
              f.time(session.start, link.time),
              maxLines: 1,
              style: type.timing(9.5, color: tone.ink),
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              if (leader != null)
                Container(
                  width: 2.5,
                  height: 8,
                  margin: const EdgeInsets.only(right: 3),
                  color: teamColor(leader),
                ),
              Flexible(
                child: LargeTextFit(
                  child: Text(
                    mark == Mark.upcoming
                        ? mark.word
                        : shortState(f, session, link.time),
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: type.label(
                      6.3,
                      color: tone.markColour(mark),
                      tracking: .7,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The open pass: the session in full.
class _Open extends StatelessWidget {
  const _Open({
    required this.link,
    required this.session,
    required this.previous,
    required this.next,
    required this.mark,
    required this.tone,
  });

  final WeekendLink link;
  final WeekendSession session;
  final WeekendSession? previous, next;
  final Mark mark;
  final DockTone tone;

  @override
  Widget build(BuildContext context) {
    final f = link.facts;
    final type = context.type;
    final s = session;
    final crossesDay =
        link.display != null &&
        link.showsOther(s.start) &&
        f.crossesDay(s.start);
    final selectedDay = crossesDay
        ? f.displayTime(s.start, link.time)?.dayLabel ?? ''
        : f.day(s.start, link.time);
    final leader = f.leader(s);
    final before = sessionGap(previous?.end, s.start);
    final after = sessionGap(s.end, next?.start);
    return AnimatedSwitcher(
      duration: duration(context, 200),
      child: Padding(
        key: ValueKey((s, link.time, link.display, link.moment)),
        padding: const EdgeInsets.fromLTRB(11, 9, 10, 7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${selectedDay.toUpperCase()} · ${s.name.toUpperCase()}',
              maxLines: 1,
              overflow: TextOverflow.fade,
              softWrap: false,
              style: type.label(6.8, color: tone.accent, tracking: 1.1),
            ),
            const SizedBox(height: 3),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: spanOf(f, s, link.time)),
                  TextSpan(
                    text: ' ${f.zoneName(s.start, link.time)}',
                    style: type.label(7.5, color: tone.soft, tracking: .6),
                  ),
                ],
              ),
              maxLines: 1,
              style: type
                  .timing(16, color: tone.ink)
                  .copyWith(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 2),
            Text(
              [
                if (link.showsOther(s.start)) otherLine(f, s, link.time),
                if (lengthOf(s).isNotEmpty) lengthOf(s),
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.fade,
              softWrap: false,
              style: type.label(6.5, color: tone.soft, tracking: .3),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                if (leader != null)
                  Container(
                    width: 3,
                    height: 11,
                    margin: const EdgeInsets.only(right: 5),
                    color: teamColor(leader),
                  )
                else ...[
                  MarkGlyph(mark, tone: tone, width: 12, height: 5),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    stateSentence(f, s),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.body(10, color: tone.ink, bold: true),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                if (before != null)
                  Text(
                    '‹ ${lengthWords(before).toUpperCase()} AFTER ${previous!.code}',
                    style: type.label(5.8, color: tone.soft, tracking: .6),
                  ),
                const Spacer(),
                if (after != null)
                  Text(
                    '${lengthWords(after).toUpperCase()} TO ${next!.code} ›',
                    style: type.label(5.8, color: tone.soft, tracking: .6),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The open pass once the cover has closed: code, name and start.
class _OpenCompact extends StatelessWidget {
  const _OpenCompact({
    required this.link,
    required this.session,
    required this.tone,
  });

  final WeekendLink link;
  final WeekendSession session;
  final DockTone tone;

  @override
  Widget build(BuildContext context) {
    final f = link.facts;
    final type = context.type;
    final s = session;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: SizedBox(
        height: 34,
        child: Row(
          children: [
            LargeTextFit(
              child: Text(
                s.code,
                style: type
                    .control(13, color: tone.ink)
                    .copyWith(fontStyle: FontStyle.italic),
              ),
            ),
            const SizedBox(width: 7),
            MarkGlyph(markOf(f, s), tone: tone, width: 10, height: 5),
            const SizedBox(width: 7),
            Flexible(
              child: LargeTextFit(
                child: Text(
                  '${f.weekday(s.start, link.time).toUpperCase()} ${f.time(s.start, link.time)}',
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  style: type.timing(10, color: tone.ink),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CutClip extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => cutPlate(Offset.zero & size, 10);

  @override
  bool shouldReclip(_CutClip old) => false;
}

/// A pass's frame: glass outline aside, raised and shadowed with an accent
/// corner once open; a state band along its foot (solid for a result, the
/// accent while live or awaited, hatched where the replay has nothing).
class _PassFrame extends CustomPainter {
  const _PassFrame({
    required this.tone,
    required this.on,
    required this.mark,
    required this.t,
  });

  final DockTone tone;
  final double on, t;
  final Mark mark;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final path = cutPlate(r, 10);
    if (on > 0) {
      canvas.drawPath(
        path.shift(const Offset(0, 4)),
        Paint()
          ..color = Colors.black.withValues(alpha: (tone.light ? .16 : .5) * on)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
    final aside = tone.light
        ? Colors.white.withValues(alpha: .38)
        : Colors.white.withValues(alpha: .05);
    canvas.drawPath(path, Paint()..color = Color.lerp(aside, tone.raised, on)!);
    if (mark == Mark.missing) {
      canvas.save();
      canvas.clipPath(path);
      paintHatch(canvas, r, tone.ink.withValues(alpha: .08), spacing: 6);
      canvas.restore();
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Color.lerp(tone.faint, tone.ink.withValues(alpha: .5), on)!,
    );
    // The state band along the foot.
    final bandH = lerp(3, 2, t);
    final band = Rect.fromLTWH(10, size.height - bandH, size.width - 10, bandH);
    switch (mark) {
      case Mark.published:
        canvas.drawRect(band, Paint()..color = tone.done);
      case Mark.live:
        canvas.drawRect(band, Paint()..color = tone.accent);
      case Mark.pending:
        canvas.drawRect(
          Rect.fromLTWH(band.left, band.top, band.width / 2, band.height),
          Paint()..color = tone.accent,
        );
      case Mark.next:
        canvas.drawRect(
          band,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = tone.accent,
        );
      case Mark.upcoming:
      case Mark.missing:
        break;
    }
    // The accent corner of the open pass.
    if (on > 0) {
      canvas.drawPath(
        Path()
          ..moveTo(size.width - 18, 0)
          ..lineTo(size.width - 10, 0)
          ..lineTo(size.width, 10)
          ..lineTo(size.width, 18)
          ..close(),
        Paint()..color = tone.accent.withValues(alpha: on),
      );
    }
  }

  @override
  bool shouldRepaint(_PassFrame old) =>
      old.on != on ||
      old.mark != mark ||
      old.t != t ||
      old.tone.ink != tone.ink;
}
