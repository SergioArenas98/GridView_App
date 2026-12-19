import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/red_horizon/blade_border.dart';
import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../home/presentation/widgets/red_horizon/championship_kit.dart'
    show duration;
import '../../../home/presentation/widgets/red_horizon/cover_kit.dart'
    show coverWhite;
import '../atlas/geo/geo_data.dart';
import '../atlas/kit.dart' show CircuitPainter;
import 'weekend_facts.dart';

export '../../../../core/theme/red_horizon/blade_border.dart';
export '../../../../core/theme/red_horizon/red_horizon.dart';
export '../../../home/presentation/widgets/red_horizon/championship_kit.dart'
    show MiniSwitch, PositionPlate, TeamSlash, duration;
export '../../../home/presentation/widgets/red_horizon/cover_kit.dart'
    show coverSoft, coverWhite, fitText;
export '../../../home/presentation/widgets/red_horizon/last_race_kit.dart'
    show BladePainter, phase;
export '../../../shared/domain/entities/enums.dart';
export '../atlas/geo/geo_data.dart' show CircuitLayout;
export '../atlas/panel/command_parts.dart'
    show CutBorder, GhostNumeral, SlashPainter;
export '../atlas/panel/panel_kit.dart'
    show ShiftSwitcher, PanelGlass, partialPath, pointAlong;
export 'weekend_facts.dart';

/// Everything a Race Weekend concept needs from the page that hosts it.
class WeekendLink {
  const WeekendLink({
    required this.facts,
    required this.choice,
    required this.select,
    required this.follow,
    required this.backAction,
    required this.time,
    this.display,
    required this.setTime,
    required this.onTheme,
    required this.openDriver,
    required this.openTeam,
    this.openCircuit,
    required this.moment,
  });

  final WeekendFacts facts;
  final SessionChoice choice;
  final ValueChanged<WeekendSession> select;

  /// Back to following the weekend: the relevant session again.
  final VoidCallback follow;
  final VoidCallback backAction;
  final TimeContext time;
  final TimeDisplayPreference? display;
  final ValueChanged<TimeContext> setTime;
  final VoidCallback onTheme;

  final ValueChanged<String> openDriver;

  final ValueChanged<String>? openTeam;
  final VoidCallback? openCircuit;

  /// The event identity stays stable during programme and result refreshes.
  final Object moment;

  WeekendSession? get session => choice.resolve(facts);
  bool get hasClockChoice => facts.hasDistinctClocks;
  bool showsOther(DateTime? instant) =>
      display == TimeDisplayPreference.both && facts.showsBoth(instant);

  String when(DateTime? instant) {
    final first = facts.when(instant, time);
    return showsOther(instant)
        ? '$first · ${facts.when(instant, time == TimeContext.track ? TimeContext.device : TimeContext.track)}'
        : first;
  }

  /// The session [by] places from the shown one, if there is one.
  WeekendSession? step(int by) {
    final shown = session;
    if (shown == null) return null;
    final i = shown.index + by;
    return i < 0 || i >= facts.sessions.length ? null : facts.sessions[i];
  }

  void selectStep(int by) {
    final target = step(by);
    if (target == null) return;
    HapticFeedback.selectionClick();
    select(target);
  }

  void back() => backAction();
}

// Words.

/// One spoken line for a session.
String spokenSession(WeekendLink link, WeekendSession s) =>
    '${s.name}, ${link.when(s.start)}';

class WeekendTitle extends StatelessWidget {
  const WeekendTitle({super.key, this.color});
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      'Race Weekend',
      maxLines: 1,
      style: context.type
          .display(DisplayRole.section, color: color)
          .copyWith(fontSize: 18, height: 1.1, letterSpacing: -.3),
    ),
  );
}

// Header controls.

/// A 44 dp frosted tile in a 48 dp target, the Atlas and Standings header
/// control.
class GlassTile extends StatelessWidget {
  const GlassTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.onLongPress,
    this.film = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  /// On a film ground, where the icon is cover white.
  final bool film;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      onLongPress: onLongPress,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child: ClipRRect(
            borderRadius: SurfaceCorner.button.circular,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 13, sigmaY: 13),
              child: Material(
                color: film
                    ? p.film.withValues(alpha: .3)
                    : p.surface.withValues(alpha: p.isDark ? .42 : .55),
                shape: RoundedRectangleBorder(
                  borderRadius: SurfaceCorner.button.circular,
                  side: BorderSide(
                    color: film
                        ? coverWhite.withValues(alpha: .26)
                        : p.line.withValues(alpha: .7),
                  ),
                ),
                child: InkWell(
                  onTap: onTap,
                  onLongPress: onLongPress,
                  child: SizedBox.square(
                    dimension: 44,
                    child: Icon(
                      icon,
                      size: 20,
                      color: film ? coverWhite : p.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BackTile extends StatelessWidget {
  const BackTile({super.key, required this.link, this.film = false});
  final WeekendLink link;
  final bool film;

  @override
  Widget build(BuildContext context) => GlassTile(
    icon: Icons.arrow_back_rounded,
    label: 'Back',
    film: film,
    onTap: link.back,
  );
}

/// The appearance tile uses the existing saved theme preference.
class AppearanceTile extends StatelessWidget {
  const AppearanceTile({super.key, required this.link, this.film = false});
  final WeekendLink link;
  final bool film;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GlassTile(
      icon: p.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
      label: p.isDark
          ? 'Switch to light appearance'
          : 'Switch to dark appearance',
      film: film,
      onTap: link.onTheme,
    );
  }
}

/// TRACK or YOURS: which clock the weekend's times are read in. The
/// Atlas's leaning selector on frosted glass.
class TimeSwitch extends StatelessWidget {
  const TimeSwitch({super.key, required this.link, this.film = false});

  final WeekendLink link;
  final bool film;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ink = film ? coverWhite : p.ink;
    final on = film ? coverWhite : p.ink;
    final onText = film ? p.film : p.surface;
    Widget option(TimeContext value) {
      final selected = link.time == value;
      final canSelect = !selected || link.display == TimeDisplayPreference.both;
      final zone = value == TimeContext.track
          ? 'circuit time, ${link.facts.zoneName(link.facts.referenceTime, value)}'
          : 'device time';
      return Semantics(
        container: true,
        button: true,
        selected: selected,
        label: 'Show times in $zone',
        onTap: canSelect ? () => link.setTime(value) : null,
        excludeSemantics: true,
        child: InkWell(
          onTap: canSelect
              ? () {
                  HapticFeedback.selectionClick();
                  link.setTime(value);
                }
              : null,
          customBorder: const HorizonBladeBorder(lean: .3),
          child: Container(
            height: 44,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 1.5),
            child: AnimatedContainer(
              duration: duration(context, 220),
              curve: Curves.easeOutCubic,
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: selected ? on : Colors.transparent,
                shape: const HorizonBladeBorder(lean: .3),
              ),
              child: Text(
                value.caps,
                maxLines: 1,
                style: context.type.label(
                  7,
                  color: selected ? onText : ink,
                  tracking: 1,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final glass = HorizonBladeBorder(
      lean: .3,
      side: BorderSide(
        color: film
            ? coverWhite.withValues(alpha: .3)
            : p.line.withValues(alpha: .7),
        width: .8,
      ),
    );
    return SizedBox(
      height: 48,
      child: Center(
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: glass),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 13, sigmaY: 13),
            child: Material(
              color: film
                  ? p.film.withValues(alpha: .3)
                  : p.surface.withValues(alpha: p.isDark ? .42 : .55),
              shape: glass,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final value in TimeContext.values) option(value),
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

/// A pulse for live things: 0 → 1 → 0 every 1.6 s; still under reduced
/// motion.
class Pulse extends StatefulWidget {
  const Pulse({super.key, required this.builder, this.active = true});

  final Widget Function(BuildContext context, double t) builder;
  final bool active;

  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Pulse old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final run = widget.active && !MediaQuery.disableAnimationsOf(context);
    if (run && !controller.isAnimating) {
      controller.repeat(reverse: true);
    } else if (!run && controller.isAnimating) {
      controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) =>
        widget.builder(context, Curves.easeInOut.transform(controller.value)),
  );
}

// The circuit.

/// A circuit from the bundled geometry, laid down by a pen: an optional
/// ribbon under a centreline, isoline echoes that spread once it is laid,
/// and the pen itself while it draws. Colours are explicit so it works on
/// film and on the page.
class CircuitStroke extends CustomPainter {
  const CircuitStroke({
    required this.layout,
    required this.draw,
    required this.line,
    this.echo = 0,
    this.ribbon,
    this.pen,
    this.echoColor,
    this.lineWidth = 1.8,
    this.ribbonWidth = 10,
    this.echoes = const [54, 36, 22],
    this.inset = 14,
  });

  final CircuitLayout? layout;
  final double draw, echo;
  final Color line;
  final Color? ribbon, pen, echoColor;
  final double lineWidth, ribbonWidth, inset;
  final List<double> echoes;

  static Path pathIn(CircuitLayout layout, Rect box) =>
      CircuitPainter.outline(layout, box);

  @override
  void paint(Canvas canvas, Size size) {
    final data = layout;
    if (data == null) return;
    final path = pathIn(data, (Offset.zero & size).deflate(inset));
    if (echoColor case final colour? when echo > 0) {
      canvas.saveLayer(Offset.zero & size, Paint());
      for (final (i, full) in echoes.indexed) {
        final w = lerpDouble(lineWidth * 3, full, echo)!;
        final fade = (1 - i / math.max(1, echoes.length)) * .6 + .4;
        canvas.drawPath(
          path,
          Paint()
            ..color = colour.withValues(alpha: colour.a * fade * echo)
            ..style = PaintingStyle.stroke
            ..strokeWidth = w
            ..strokeJoin = StrokeJoin.round,
        );
        canvas.drawPath(
          path,
          Paint()
            ..blendMode = BlendMode.clear
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(0, w - 1.1)
            ..strokeJoin = StrokeJoin.round,
        );
      }
      canvas.restore();
    }
    final laid = partialOf(path, draw);
    if (ribbon case final colour?) {
      canvas.drawPath(
        laid,
        Paint()
          ..color = colour
          ..style = PaintingStyle.stroke
          ..strokeWidth = ribbonWidth
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawPath(
      laid,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = lineWidth
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    if (pen case final colour? when draw > 0 && draw < 1) {
      for (final metric in path.computeMetrics()) {
        final at = metric.getTangentForOffset(metric.length * draw)?.position;
        if (at != null) {
          canvas.drawCircle(
            at,
            lineWidth * 4,
            Paint()..color = colour.withValues(alpha: .24),
          );
          canvas.drawCircle(at, lineWidth * 1.8, Paint()..color = colour);
        }
        break;
      }
    }
  }

  static Path partialOf(Path path, double fraction) {
    if (fraction >= 1) return path;
    final drawn = Path();
    for (final metric in path.computeMetrics()) {
      drawn.addPath(
        metric.extractPath(0, metric.length * fraction.clamp(0, 1)),
        Offset.zero,
      );
    }
    return drawn;
  }

  @override
  bool shouldRepaint(CircuitStroke old) =>
      old.layout != layout ||
      old.draw != draw ||
      old.echo != echo ||
      old.line != line ||
      old.ribbon != ribbon ||
      old.pen != pen ||
      old.echoColor != echoColor ||
      old.lineWidth != lineWidth ||
      old.inset != inset;
}

/// Runs 0 → 1 once when it first appears and again when [token] changes.
/// Under reduced motion it starts at 1.
class PlayOnce extends StatefulWidget {
  const PlayOnce({
    super.key,
    required this.builder,
    this.token,
    this.length = 1100,
    this.delay = 0,
  });

  final Widget Function(BuildContext context, double t) builder;
  final Object? token;
  final int length, delay;

  @override
  State<PlayOnce> createState() => _PlayOnceState();
}

class _PlayOnceState extends State<PlayOnce>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.length + widget.delay),
  );
  late final Animation<double> progress = CurvedAnimation(
    parent: controller,
    curve: Interval(widget.delay / (widget.length + widget.delay), 1),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _run();
  }

  @override
  void didUpdateWidget(PlayOnce old) {
    super.didUpdateWidget(old);
    if (old.token != widget.token) _run();
  }

  void _run() {
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.value = 1;
    } else {
      controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: progress,
    builder: (context, _) => widget.builder(context, progress.value),
  );
}

/// A horizontal fling or deliberate drag across [child] steps the session:
/// left for the next, right for the previous. Vertical scrolling is left to
/// the page.
class SessionSwipe extends StatefulWidget {
  const SessionSwipe({super.key, required this.link, required this.child});

  final WeekendLink link;
  final Widget child;

  @override
  State<SessionSwipe> createState() => _SessionSwipeState();
}

class _SessionSwipeState extends State<SessionSwipe> {
  double _travel = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onHorizontalDragStart: (_) => _travel = 0,
    onHorizontalDragUpdate: (d) => _travel += d.delta.dx,
    onHorizontalDragEnd: (d) {
      final v = d.primaryVelocity ?? 0;
      final by = v.abs() > 300
          ? (v < 0 ? 1 : -1)
          : _travel.abs() > 56
          ? (_travel < 0 ? 1 : -1)
          : 0;
      _travel = 0;
      if (by != 0) widget.link.selectStep(by);
    },
    child: widget.child,
  );
}

/// The direction of travel between two sessions, for transitions.
int travel(WeekendSession? from, WeekendSession? to) =>
    from == null || to == null || to.index >= from.index ? 1 : -1;

/// Remembers the last session shown, so a change can run in its direction.
class SessionTravel {
  WeekendSession? _last;
  int direction = 1;

  void note(WeekendSession? now) {
    if (now != _last) direction = travel(_last, now);
    _last = now;
  }
}

/// Says that the weekend's times are the device's because the circuit's
/// time zone is unavailable, instead of falling back silently.
class TrackTimeNote extends StatelessWidget {
  const TrackTimeNote({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      key: const ValueKey<String>('weekend-track-time-unavailable'),
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(Icons.schedule, size: 14, color: p.muted),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              AppLocalizations.of(context).timeTrackUnavailableLabel,
              style: context.type.body(11.5, color: p.muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// The circuit: its outline from the bundled geometry and the facts the
/// replay holds, none estimated.
class CircuitCard extends StatelessWidget {
  const CircuitCard({super.key, required this.link});
  final WeekendLink link;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final f = link.facts;
    final type = context.type;
    final rows = [
      if (f.venueLocation case final location?) ('LOCATION', location),
      if (f.lengthKm case final km?)
        ('LAP LENGTH', '${km.toStringAsFixed(3)} km'),
      if (f.firstGrandPrix case final year?) ('FIRST GRAND PRIX', '$year'),
      if (f.lapRecord case final record?) ('LAP RECORD', record),
      if (f.race.timezone case final zone?
          when f.utcOffset(TimeContext.track).isNotEmpty)
        (
          'TIME ZONE',
          '${zone.replaceAll('_', ' ')} · ${f.utcOffset(TimeContext.track)}',
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Circuit',
          style: type.display(DisplayRole.section).copyWith(fontSize: 22),
        ),
        const SizedBox(height: 10),
        Panel(
          corner: SurfaceCorner.compact,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (f.layout != null)
                  SizedBox(
                    width: 112,
                    height: 112,
                    child: CustomPaint(
                      painter: CircuitStroke(
                        layout: f.layout,
                        draw: 1,
                        line: p.ink,
                        ribbon: p.accent.withValues(alpha: .18),
                        ribbonWidth: 6,
                        lineWidth: 1.6,
                        inset: 8,
                      ),
                    ),
                  ),
                if (f.layout != null) const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        f.circuitLabel ?? 'Circuit details',
                        style: type.body(14, bold: true),
                      ),
                      const SizedBox(height: 8),
                      for (final (label, value) in rows) ...[
                        Text(label, style: type.label(7, tracking: 1)),
                        const SizedBox(height: 1),
                        Text(value, style: type.body(12)),
                        const SizedBox(height: 6),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (f.layout != null) ...[
          const SizedBox(height: 8),
          Text(
            'Outline from bundled circuit geometry.',
            style: type.body(10.5, color: p.muted),
          ),
        ] else if (f.layoutResolved) ...[
          // Said only once the geometry has loaded, never while it loads.
          const SizedBox(height: 8),
          Text(
            AppLocalizations.of(context).circuitLayoutUnavailable,
            key: const ValueKey<String>('weekend-layout-unavailable'),
            style: type.body(10.5, color: p.muted),
          ),
        ],
      ],
    );
  }
}
