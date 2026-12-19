import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../../../core/time/session_time.dart';
import '../../../../../l10n/app_localizations.dart';
import '../atlas_facts.dart';
import '../atlas_link.dart';
import '../geo/geo_data.dart' show CircuitLayout;
import '../grand_prix_names.dart';
import '../kit.dart';
import 'command_parts.dart';
import 'panel_kit.dart';

/// Race Command, as the Atlas's Grand Prix panel: on the Atlas's glass, cut
/// at two corners. The name set large and italic over a large circuit, which
/// is drawn on with isoline echoes over the round's numeral rolling behind
/// it; the weekend and local time in one slashed line; the countdown or the
/// winner; and a rail of round numbers to slide along.
///
/// The whole panel opens the Race Weekend. A swipe across it steps through
/// the season; the rail and its chevrons select directly.
class RaceCommandPanel extends StatefulWidget {
  const RaceCommandPanel({super.key, required this.link});

  final AtlasLink link;

  static const shape = CutBorder(cut: 22);

  @override
  State<RaceCommandPanel> createState() => _RaceCommandPanelState();
}

class _RaceCommandPanelState extends State<RaceCommandPanel> {
  static const shape = RaceCommandPanel.shape;

  /// How far the finger has travelled across the panel, and how fast it was
  /// going at the end: a flick or a deliberate drag steps one round, a touch
  /// that merely wanders does not.
  double _travel = 0;
  static const _flick = 250.0, _drag = 44.0;

  AtlasLink get link => widget.link;

  void _swipe(DragEndDetails details) {
    final v = details.primaryVelocity ?? 0;
    final travelled = _travel;
    _travel = 0;
    final by = v.abs() >= _flick
        ? (v < 0 ? 1 : -1)
        : travelled.abs() >= _drag
        ? (travelled < 0 ? 1 : -1)
        : 0;
    if (by == 0) return;
    final facts = link.facts;
    final index = link.round.index + by;
    if (index < 0 || index >= facts.total) return;
    HapticFeedback.selectionClick();
    link.selectRound(facts.rounds[index]);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final facts = link.facts;
    final round = link.round;
    final language =
        Localizations.maybeLocaleOf(context)?.languageCode ?? atlasLanguage();
    void open() => link.open(round);
    return Semantics(
      container: true,
      button: true,
      label: 'Race weekend, ${round.race.name}',
      hint: 'Opens the race weekend',
      onTap: open,
      child: PanelGlass(
        shape: shape,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: open,
            customBorder: shape,
            splashColor: p.accent.withValues(alpha: .08),
            highlightColor: p.accent.withValues(alpha: .05),
            child: RoundMotion(
              round: round.index + 1,
              duration: const Duration(milliseconds: 860),
              builder: (context, change) {
                final from =
                    facts.rounds[(change.from - 1).clamp(0, facts.total - 1)];
                return LayoutBuilder(
                  builder: (context, box) {
                    final clear = _CircuitClearance(round.layout, box.biggest);
                    return Stack(
                      children: [
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(painter: _CutAccent(p.accent)),
                          ),
                        ),
                        Positioned(
                          right: -4,
                          top: -18,
                          width: 250,
                          height: 196,
                          child: IgnorePointer(
                            child: GhostNumeral(
                              from: from.number,
                              to: round.number,
                              t: change.phase(0, .7, Curves.easeOutQuart),
                              direction: change.direction,
                              color: p.ink.withValues(
                                alpha: p.isDark ? .1 : .085,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: _CircuitClearance.left,
                          right: 0,
                          top: _CircuitClearance.top,
                          height: _CircuitClearance.height,
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: CommandCircuitPainter(
                                layout: round.layout,
                                previous: from.round == round.round
                                    ? null
                                    : from.layout,
                                draw: change.phase(
                                  .05,
                                  .8,
                                  Curves.easeInOutCubic,
                                ),
                                echo: change.phase(.5, 1),
                                ghost: change.phase(0, .35),
                                palette: p,
                                tone: stateColor(round, p),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 16,
                          top: 12,
                          child: Icon(
                            Icons.arrow_outward_rounded,
                            size: 20,
                            color: p.accent,
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 0,
                          height: 214,
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onHorizontalDragStart: (_) => _travel = 0,
                            onHorizontalDragUpdate: (d) =>
                                _travel += d.delta.dx,
                            onHorizontalDragEnd: _swipe,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(18, 14, 14, 0),
                              child: _Identity(
                                round: round,
                                facts: facts,
                                change: change,
                                clear: clear,
                                language: language,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 4,
                          right: 4,
                          bottom: 4,
                          height: 44,
                          child: RoundRail(link: link, change: change),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// An accent edge along the top-left cut, the panel's one flash of colour.
class _CutAccent extends CustomPainter {
  const _CutAccent(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const cut = 22.0;
    canvas.drawLine(
      const Offset(0, cut),
      const Offset(cut, 0),
      Paint()
        ..color = color
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.square,
    );
  }

  @override
  bool shouldRepaint(_CutAccent old) => old.color != color;
}

/// Where the circuit's line runs in the panel, so the words beside it can
/// take the room it leaves. The circuit is fitted into a box on the panel's
/// right; its line, not the box, sets how far left each band of text may run.
class _CircuitClearance {
  _CircuitClearance(this.layout, this.panel);

  final CircuitLayout? layout;
  final Size panel;

  /// The circuit's box in the panel: from [left] to the right edge, [top] down
  /// by [height].
  static const left = 166.0, top = 6.0, height = 206.0;

  /// The room kept between the words and a circuit's ribbon.
  static const _gap = 12.0;

  static final _cache = <(CircuitLayout, double), List<Offset>>{};

  /// Points along the line, in the panel's coordinates.
  List<Offset> get _points {
    final data = layout;
    if (data == null) return const [];
    return _cache.putIfAbsent((data, panel.width), () {
      final box = (Offset.zero & Size(panel.width - left, height)).deflate(14);
      final points = <Offset>[];
      for (final metric in circuitPath(data, box).computeMetrics()) {
        for (var d = 0.0; d <= metric.length; d += 3) {
          final at = metric.getTangentForOffset(d)?.position;
          if (at != null) points.add(at + const Offset(left, top));
        }
      }
      return points;
    });
  }

  /// The width a line of text starting at [from] may take within the vertical
  /// band [bandTop]–[bandBottom], between [least] and [most].
  double width(
    double bandTop,
    double bandBottom, {
    required double from,
    required double least,
    required double most,
  }) {
    var edge = double.infinity;
    for (final at in _points) {
      if (at.dy >= bandTop - 4 && at.dy <= bandBottom + 4 && at.dx < edge) {
        edge = at.dx;
      }
    }
    return (edge - _gap - from).clamp(least, most);
  }
}

class _Identity extends StatelessWidget {
  const _Identity({
    required this.round,
    required this.facts,
    required this.change,
    required this.clear,
    required this.language,
  });
  final AtlasRound round;
  final AtlasFacts facts;
  final RoundChange change;
  final _CircuitClearance clear;
  final String language;

  /// The text column's left edge in the panel, and the vertical bands the
  /// name and the circuit's name occupy.
  static const _inset = 18.0;
  static const _nameBand = (48.0, 77.0), _venueBand = (96.0, 124.0);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final pairs = <(String, String)>[
      if (round.weekdays != null || round.format != null)
        (
          round.weekdays ?? round.format!,
          round.weekdays == null
              ? ''
              : [
                  if (round.raceDateOnly) 'Race date',
                  ?round.format,
                ].join(' · '),
        ),
      if (round.time case final time?)
        (
          [
            '${time.primary.weekday} ${time.primary.time} ${time.primary.zoneLabel}',
            if (time.secondary case final second?)
              '${second.weekday} ${second.time} ${second.zoneLabel}',
          ].join(' ? '),
          time.trackTimeUnavailable
              ? AppLocalizations.of(context).timeTrackUnavailableLabel
              : time.primary.mode == SessionTimeZoneMode.event
              ? 'TRACK TIME'
              : 'DEVICE TIME',
        ),
    ];
    // Each round sets its own widths, inside the switched child, so a name
    // leaving keeps the room it had while the next arrives.
    final nameWidth = clear.width(
      _nameBand.$1,
      _nameBand.$2,
      from: _inset,
      least: 120,
      most: 300,
    );
    final venueWidth = clear.width(
      _venueBand.$1,
      _venueBand.$2,
      from: _inset,
      least: 140,
      most: 262,
    );
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StateTag(round: round),
        const SizedBox(height: 7),
        SizedBox(
          height: 46,
          child: ShiftSwitcher(
            value: round.round,
            direction: change.direction,
            distance: const Offset(.2, 0),
            skew: .26,
            duration: const Duration(milliseconds: 420),
            child: SizedBox(
              width: nameWidth,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  round.placeIn(language).toUpperCase(),
                  style: context.type
                      .display(DisplayRole.hero)
                      .copyWith(fontSize: 40, letterSpacing: -.6, height: 1.05),
                  maxLines: 1,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        ShiftSwitcher(
          value: round.round,
          direction: change.direction,
          distance: const Offset(.08, 0),
          duration: const Duration(milliseconds: 480),
          child: SizedBox(
            width: venueWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (round.entry.circuitName != null)
                  Text(
                    round.entry.circuitName!,
                    style: context.type.body(10, color: p.ink, bold: true),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (round.locale.isNotEmpty)
                  Text(
                    round.locale,
                    style: context.type.body(9.5, color: p.muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: 170,
          child: ShiftSwitcher(
            value: round.round,
            direction: change.direction,
            distance: const Offset(.05, 0),
            duration: const Duration(milliseconds: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (value, label) in pairs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        CustomPaint(
                          size: const Size(5, 20),
                          painter: SlashPainter(
                            p.accent.withValues(alpha: .75),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                value,
                                style: context.type
                                    .timing(10, color: p.ink)
                                    .copyWith(fontStyle: FontStyle.italic),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (label.isNotEmpty)
                                Text(
                                  label.toUpperCase(),
                                  style: context.type.label(
                                    5.8,
                                    color: p.muted,
                                    tracking: 1.1,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: 230,
          child: ShiftSwitcher(
            value: round.round,
            direction: change.direction,
            skew: .2,
            child: _Status(round: round, facts: facts),
          ),
        ),
      ],
    );
    // At default text the identity fits the panel as approved. Enlarged
    // text can need more than the panel's fixed height; the column is then
    // scaled down into that height instead of being cut off.
    if (MediaQuery.textScalerOf(context).scale(10) <= 10) return identity;
    return LayoutBuilder(
      builder: (context, box) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.topStart,
        child: SizedBox(width: box.maxWidth, child: identity),
      ),
    );
  }
}

// The countdown, or the winner with a team-colour slash.
class _Status extends StatelessWidget {
  const _Status({required this.round, required this.facts});
  final AtlasRound round;
  final AtlasFacts facts;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final winner = round.done ? round.winner : null;
    final text = facts.countdown(round).toUpperCase();
    if (text.isEmpty) return const SizedBox.shrink();
    final style = context.type
        .control(14, color: round.isFocus ? p.accent : p.ink)
        .copyWith(fontStyle: FontStyle.italic, letterSpacing: .4);
    return Row(
      children: [
        if (winner?.color case final color?) ...[
          CustomPaint(
            size: const Size(9, 16),
            painter: SlashPainter(color, width: 4),
          ),
          const SizedBox(width: 7),
        ],
        Flexible(
          child: Text(
            text,
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
