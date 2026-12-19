import 'package:flutter/material.dart';

import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../../l10n/app_localizations.dart';
import 'circuit_detail_facts.dart';
import 'track_art.dart';

/// The approved Layered stage height.
const double circuitStageHeight = 285;

/// The approved Layered Circuit Detail: the 285 dp stage, angular title
/// blade, circuit file, season calendar, recorded winners and Locate in
/// Season Atlas. Sections without supporting data are omitted.
class LayeredCircuit extends StatefulWidget {
  const LayeredCircuit({
    super.key,
    required this.facts,
    required this.openWeekend,
    required this.openDriver,
    this.openAtlas,
    this.noEventThisSeason = false,
    this.notices = const [],
  });

  final CircuitDetailFacts facts;
  final ValueChanged<CircuitSeasonEvent> openWeekend;
  final ValueChanged<CircuitWinner> openDriver;

  /// Null when the season's Atlas cannot select this circuit's round.
  final ValueChanged<CircuitSeasonEvent>? openAtlas;

  /// The season's calendar is saved and holds no event at this circuit.
  final bool noEventThisSeason;
  final List<Widget> notices;

  @override
  State<LayeredCircuit> createState() => _LayeredCircuitState();
}

class _LayeredCircuitState extends State<LayeredCircuit> {
  final _scroll = ScrollController();

  CircuitDetailFacts get f => widget.facts;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = f.event;
    return ListView(
      key: const ValueKey<String>('circuit-detail-list'),
      controller: _scroll,
      padding: EdgeInsets.only(
        bottom: 20 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        if (widget.notices.isNotEmpty)
          _pad(Column(children: widget.notices), top: 4),
        _layered(context),
        if (f.hasCircuitFile) _pad(_ledger(context)),
        if (f.events.isNotEmpty || widget.noEventThisSeason)
          _pad(_events(context)),
        if (f.winners.isNotEmpty) _pad(_history(context)),
        if (event != null && widget.openAtlas != null)
          _pad(_atlasAction(event), top: 8),
      ],
    );
  }

  Widget _pad(Widget child, {double top = 16}) =>
      Padding(padding: EdgeInsets.fromLTRB(16, top, 16, 0), child: child);

  Widget _eyebrow(BuildContext context, String text, {Color? color}) => Text(
    text.toUpperCase(),
    style: context.type.label(
      9,
      tracking: 1.75,
      color: color ?? context.palette.muted,
    ),
  );

  Widget _title(
    BuildContext context,
    String text,
    double size, {
    bool italic = false,
  }) => Text(
    text,
    style: context.type
        .display(DisplayRole.identity)
        .copyWith(
          fontSize: size,
          height: .99,
          letterSpacing: -size * .034,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        ),
  );

  Widget _rule(BuildContext context) =>
      Divider(height: 15, thickness: .7, color: context.palette.line);

  Widget _layered(BuildContext context) {
    final p = context.palette;
    final place = [
      if (f.flag.isNotEmpty) f.flag,
      if (f.location.isNotEmpty) f.location,
    ].join('   ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: circuitStageHeight,
          child: AnimatedBuilder(
            animation: _scroll,
            builder: (context, _) => CustomPaint(
              key: const ValueKey<String>('circuit-layered-stage'),
              painter: LayeredTrackArt(
                f.shape,
                p,
                travel: MediaQuery.disableAnimationsOf(context)
                    ? 0
                    : _scroll.hasClients
                    ? _scroll.offset
                    : 0,
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.topLeft,
                      child: _eyebrow(
                        context,
                        f.roundLabel,
                        color: layeredStageInk(p),
                      ),
                    ),
                    if (f.shape == null && f.layoutResolved) _noLayout(context),
                  ],
                ),
              ),
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -12),
          child: ClipPath(
            clipper: _BladeClip(),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.fromLTRB(18, 15, 39, 13),
              color: layeredBladeSurface(p),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (place.isNotEmpty) ...[
                    _eyebrow(context, place),
                    const SizedBox(height: 4),
                  ],
                  Semantics(
                    header: true,
                    child: _title(context, f.name, 35, italic: true),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The stage's placeholder when no verified outline exists for the venue
  /// (Madring, Sepang): said plainly instead of leaving the stage empty.
  Widget _noLayout(BuildContext context) {
    final ink = layeredStageInk(context.palette);
    return Align(
      alignment: const Alignment(0, .15),
      child: Column(
        key: const ValueKey<String>('circuit-layout-unavailable'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.route_outlined, size: 30, color: ink),
          const SizedBox(height: 8),
          Text(
            AppLocalizations.of(context).circuitLayoutUnavailable,
            textAlign: TextAlign.center,
            style: context.type.body(13, color: ink, bold: true),
          ),
        ],
      ),
    );
  }

  Widget _ledger(BuildContext context) => Column(
    key: const ValueKey<String>('circuit-file'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _eyebrow(context, 'Circuit file'),
      _rule(context),
      if (f.metrics.isNotEmpty)
        Wrap(
          spacing: 26,
          runSpacing: 8,
          children: [
            for (final (value, label) in f.metrics)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _title(context, value, 29),
                  _eyebrow(context, label),
                ],
              ),
          ],
        ),
      for (final (label, value) in f.lines) _line(context, label, value),
    ],
  );

  Widget _line(BuildContext context, String label, String value) => Container(
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(color: context.palette.line, width: .65),
      ),
    ),
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 118, child: _eyebrow(context, label)),
        Expanded(child: Text(value, style: context.type.body(13, bold: true))),
      ],
    ),
  );

  Widget _events(BuildContext context) => Column(
    key: const ValueKey<String>('circuit-season-calendar'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _eyebrow(context, 'Season calendar'),
      _rule(context),
      if (f.events.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            'No Grand Prix at this circuit in ${f.season}.',
            style: context.type.body(13, color: context.palette.muted),
          ),
        ),
      for (final event in f.events)
        InkWell(
          key: ValueKey<String>('circuit-event-${event.season}-${event.round}'),
          onTap: () => widget.openWeekend(event),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 42,
                  child: Text(
                    event.number,
                    style: context.type
                        .carNumber(27)
                        .copyWith(color: context.palette.accent),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.name,
                        style: context.type.body(16, bold: true),
                      ),
                      Text(
                        [?event.when, 'Race Weekend'].join(' \u00b7 '),
                        style: context.type.label(11),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward, size: 19),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _history(BuildContext context) => Column(
    key: const ValueKey<String>('circuit-recorded-winners'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _title(context, 'Recorded winners', 20),
      _rule(context),
      for (final winner in f.winners)
        InkWell(
          key: ValueKey<String>(
            'circuit-winner-${winner.season}-${winner.round}',
          ),
          onTap: () => widget.openDriver(winner),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                SizedBox(
                  width: 49,
                  child: _eyebrow(context, '${winner.season}'),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        winner.driverName,
                        style: context.type.body(16, bold: true),
                      ),
                      _eyebrow(
                        context,
                        [
                          winner.provisional
                              ? 'Provisional race result'
                              : 'Published race result',
                          if (winner.laps case final laps?) '$laps laps',
                        ].join(' \u00b7 '),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, size: 19),
              ],
            ),
          ),
        ),
      Text(
        'Race results saved on this device. Coverage may be partial.',
        style: context.type.label(10),
      ),
    ],
  );

  Widget _atlasAction(CircuitSeasonEvent event) => OutlinedButton.icon(
    key: const ValueKey<String>('circuit-locate-atlas'),
    onPressed: () => widget.openAtlas!(event),
    icon: const Icon(Icons.public, size: 17),
    label: const Text('Locate in Season Atlas'),
  );
}

class _BladeClip extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..moveTo(0, 0)
    ..lineTo(s.width, 0)
    ..lineTo(s.width - 27, s.height)
    ..lineTo(0, s.height)
    ..close();

  @override
  bool shouldReclip(_BladeClip old) => false;
}
