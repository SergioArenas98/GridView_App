import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/theme/red_horizon/red_horizon.dart';
import '../atlas_facts.dart';
import '../atlas_link.dart';
import '../kit.dart';
import '../panel/command_parts.dart' show CutBorder;
import '../panel/panel_kit.dart' show PanelGlass;
import 'calendar_kit.dart';
import 'calendar_layout.dart';
import 'precision_calendar.dart';

/// The Calendar view in the concept the review sheet chose. It fills the
/// room the Atlas gives the globe; a tap selects a round for the shared
/// panel beneath rather than opening it.
///
/// The selection animates from the round it was on to the new one, however
/// it changed: a tap here, the panel's steps or scale, or the Race Strip.
class SeasonCalendar extends StatefulWidget {
  const SeasonCalendar({
    super.key,
    required this.link,
    required this.area,
    required this.visible,
  });

  final AtlasLink link;

  /// Where the calendar sits: between the header and the round panel.
  final Rect area;

  /// Whether the Calendar view is showing; ambient motion runs only then.
  final bool visible;

  @override
  State<SeasonCalendar> createState() => _SeasonCalendarState();
}

class _SeasonCalendarState extends State<SeasonCalendar>
    with TickerProviderStateMixin {
  late final AnimationController select = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    value: 1,
  );
  late final AnimationController ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );
  late int from = widget.link.round.round;
  int? pressed;

  /// The lens as last drawn, and where it was when the current change began.
  final lens = LensTrack();
  Rect? fromLens;

  bool get still => MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAmbient();
  }

  @override
  void didUpdateWidget(SeasonCalendar old) {
    super.didUpdateWidget(old);
    final was = old.link.round.round, now = widget.link.round.round;
    if (was != now) {
      // A change that interrupts another carries on from where the lens is.
      fromLens = select.value < 1 ? lens.rect : null;
      from = was;
      if (still) {
        select.value = 1;
      } else {
        select.forward(from: 0);
      }
    }
    _syncAmbient();
  }

  void _syncAmbient() {
    final wanted =
        widget.visible &&
        !still &&
        widget.link.facts.rounds.any((round) => round.live);
    if (wanted && !ambient.isAnimating) {
      ambient.repeat();
    } else if (!wanted && ambient.isAnimating) {
      ambient.stop();
    }
  }

  @override
  void dispose() {
    select.dispose();
    ambient.dispose();
    super.dispose();
  }

  void _choose(AtlasRound? round) {
    setState(() => pressed = null);
    if (round == null || round.round == widget.link.round.round) return;
    HapticFeedback.selectionClick();
    widget.link.selectRound(round);
  }

  @override
  Widget build(BuildContext context) {
    final link = widget.link;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final undated = link.facts.rounds
            .where((round) => round.start == null)
            .toList();
        final hasDates = undated.length < link.facts.total;
        final rackHeight = 32 + (undated.length / 6).ceil() * 43.0;
        final rackSpace = undated.isEmpty
            ? 0.0
            : math.min(rackHeight, widget.area.height * (hasDates ? .58 : 1));
        final rackTop = hasDates
            ? widget.area.bottom - rackSpace
            : widget.area.top + (widget.area.height - rackSpace) / 2;
        final datedArea = Rect.fromLTRB(
          widget.area.left,
          widget.area.top,
          widget.area.right,
          undated.isEmpty ? widget.area.bottom : rackTop - 8,
        );
        final layout = hasDates
            ? PrecisionPainter.layoutFor(link.facts, width, datedArea)
            : null;
        final motion = CalendarMotion(
          from: from,
          to: link.round.round,
          select: select,
          ambient: ambient,
          pressed: pressed,
          fromLens: fromLens,
          track: lens,
        );
        final palette = context.palette;
        return Stack(
          fit: StackFit.expand,
          children: [
            if (layout != null) ...[
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTapDown: (d) => setState(
                    () => pressed = layout.hit(d.localPosition)?.round,
                  ),
                  onTapUp: (d) => _choose(layout.hit(d.localPosition)),
                  onTapCancel: () => setState(() => pressed = null),
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: PrecisionPainter(
                        layout: layout,
                        palette: palette,
                        motion: motion,
                      ),
                    ),
                  ),
                ),
              ),
              for (final round in link.facts.rounds)
                if (layout.main(round) case final segment?)
                  _target(layout, segment, round),
            ],
            if (undated.isNotEmpty)
              Positioned(
                left: 12,
                right: 12,
                top: rackTop,
                height: rackSpace,
                child: _UndatedRounds(
                  rounds: undated,
                  link: link,
                  onSelect: _choose,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _target(CalendarLayout layout, Segment s, AtlasRound round) =>
      Positioned.fromRect(
        key: ValueKey(('atlas-dated', round.round)),
        rect: layout.target(s),
        child: Semantics(
          container: true,
          button: true,
          selected: round.round == widget.link.round.round,
          label: '${spokenRound(widget.link.facts, round)}. Selects the round.',
          onTap: () => widget.link.selectRound(round),
          child: const SizedBox.expand(),
        ),
      );
}

/// A separate scale for rounds whose published dates are absent. All cells
/// select the same panel round without assigning a place on the day axis.
class _UndatedRounds extends StatelessWidget {
  const _UndatedRounds({
    required this.rounds,
    required this.link,
    required this.onSelect,
  });

  final List<AtlasRound> rounds;
  final AtlasLink link;
  final ValueChanged<AtlasRound> onSelect;

  @override
  Widget build(BuildContext context) => PanelGlass(
    shape: const CutBorder(cut: 7),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(9, 7, 9, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 0, 4),
            child: Text(
              'DATES UNAVAILABLE',
              style: context.type.label(8, tracking: 1.1),
            ),
          ),
          Expanded(
            child: GridView.builder(
              key: const PageStorageKey('atlas-undated'),
              padding: EdgeInsets.zero,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 6,
                mainAxisExtent: 42,
                crossAxisSpacing: 4,
              ),
              itemCount: rounds.length,
              itemBuilder: (context, index) {
                final round = rounds[index];
                final on = link.round.round == round.round;
                final palette = context.palette;
                final ink = on ? palette.accent : stateInk(palette, round);
                return Semantics(
                  key: ValueKey(('atlas-undated', round.round)),
                  selected: on,
                  button: true,
                  label:
                      '${spokenRound(link.facts, round)}. Dates unavailable.',
                  onTap: () => onSelect(round),
                  excludeSemantics: true,
                  child: Material(
                    color: on ? palette.tint : Colors.transparent,
                    shape: const CutBorder(cut: 5),
                    child: InkWell(
                      onTap: () => onSelect(round),
                      customBorder: const CutBorder(cut: 5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${round.number}${round.sprint ? ' S' : ''}',
                            style: context.type.timing(10, color: ink),
                          ),
                          Text(
                            round.code,
                            style: context.type.label(7, color: ink),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
