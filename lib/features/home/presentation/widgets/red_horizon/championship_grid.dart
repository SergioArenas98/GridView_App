import 'package:flutter/material.dart';

import '../../../../../core/theme/gv_team_accent.dart';
import '../../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../application/home_championship_summary.dart';
import '../../home_formatting.dart';
import 'championship_kit.dart';

/// Championship Grid: the two championships as twin timing towers, the
/// language of broadcast graphics. Leaning film plates carry the positions,
/// team slashes the identity, and one switch moves both towers between
/// points, the gap to the leader and the interval to the place ahead.
class GridChampionship extends StatefulWidget {
  const GridChampionship({
    super.key,
    required this.drivers,
    required this.constructors,
    required this.format,
    required this.openStandings,
    required this.season,
    required this.onDriver,
    required this.onConstructor,
    this.driverEmpty,
    this.constructorEmpty,
  });

  final HomeChampionshipSummary drivers, constructors;
  final int season;
  final HomeFormatter format;
  final ValueChanged<String> onDriver, onConstructor;
  final String? driverEmpty, constructorEmpty;

  /// Each tower opens its own table: true for the constructors.
  final ValueChanged<bool> openStandings;

  static const rows = 5;

  @override
  State<GridChampionship> createState() => _GridChampionshipState();
}

class _GridChampionshipState extends State<GridChampionship> {
  ChampionshipMetric mode = ChampionshipMetric.points;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final format = widget.format;
    final supportsDifferences =
        widget.drivers.supportsDifferences ||
        widget.constructors.supportsDifferences;
    final mode = supportsDifferences ? this.mode : ChampionshipMetric.points;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Championship',
          action: format.l10n.standingsTitle,
          actionKey: const ValueKey<String>('home-standings'),
          onTap: () => widget.openStandings(false),
        ),
        ViewEntrance(
          id: 'championship-grid',
          length: 900,
          builder: (context, t) {
            final largeText = MediaQuery.textScalerOf(context).scale(12) > 17;
            final caption = Text(
              format.l10n.seasonLabel('${widget.season}').toUpperCase(),
              style: context.type.label(8.5, tracking: .9),
            );
            final selector = MiniSwitch<ChampionshipMetric>(
              choices: [
                for (final m in ChampionshipMetric.values) (m, m.short),
              ],
              selected: mode,
              semanticsPrefix: 'Show ',
              onSelect: (value) => setState(() => this.mode = value),
            );
            return LayoutBuilder(
              builder: (context, constraints) {
                final stackValues = constraints.maxWidth < 300;
                return Panel(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 8, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (largeText) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: caption,
                          ),
                          if (supportsDifferences)
                            Align(
                              alignment: Alignment.centerRight,
                              child: selector,
                            ),
                        ] else
                          Row(
                            children: [
                              Expanded(child: caption),
                              const SizedBox(width: 6),
                              if (supportsDifferences) selector,
                            ],
                          ),
                        Divider(height: 1, color: p.line),
                        const SizedBox(height: 8),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: 9,
                                child: _Tower(
                                  summary: widget.drivers,
                                  format: format,
                                  title: format.l10n.standingsDrivers,
                                  empty: widget.driverEmpty,
                                  compactName: false,
                                  stackValues: stackValues,
                                  onEntity: widget.onDriver,
                                  mode: mode,
                                  t: t,
                                  onTap: () => widget.openStandings(false),
                                ),
                              ),
                              const SizedBox(width: 6),
                              CustomPaint(
                                size: const Size(8, double.infinity),
                                painter: _LeaningRule(p.line),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                flex: 11,
                                child: _Tower(
                                  summary: widget.constructors,
                                  format: format,
                                  title: format.l10n.standingsConstructors,
                                  empty: widget.constructorEmpty,
                                  compactName: true,
                                  stackValues: stackValues,
                                  onEntity: widget.onConstructor,
                                  mode: mode,
                                  t: phase(t, .1, 1, Curves.linear),
                                  onTap: () => widget.openStandings(true),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

/// A divider on the lean between the towers.
class _LeaningRule extends CustomPainter {
  const _LeaningRule(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawLine(
    Offset(size.width, 0),
    Offset(0, size.height),
    Paint()
      ..color = color
      ..strokeWidth = 1,
  );

  @override
  bool shouldRepaint(_LeaningRule old) => old.color != color;
}

class _Tower extends StatelessWidget {
  const _Tower({
    required this.summary,
    required this.format,
    required this.title,
    required this.empty,
    required this.compactName,
    required this.stackValues,
    required this.mode,
    required this.t,
    required this.onTap,
    required this.onEntity,
  });

  final HomeChampionshipSummary summary;
  final HomeFormatter format;
  final String title;
  final String? empty;
  final bool compactName, stackValues;
  final ChampionshipMetric mode;
  final double t;
  final VoidCallback onTap;
  final ValueChanged<String> onEntity;

  String value(int index, ChampionshipSummary entry) {
    if (mode != ChampionshipMetric.points &&
        summary.supportsDifferences &&
        entry.position == 1) {
      return 'LEADER';
    }
    final value = summary.value(index, mode);
    if (value == null) return '—';
    return '${mode == ChampionshipMetric.points || value == 0 ? '' : '−'}${format.pointsNumber(value)}';
  }

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final entries = summary.rows.take(GridChampionship.rows);
    final largeText = MediaQuery.textScalerOf(context).scale(12) > 17;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          key: ValueKey(
            compactName ? 'home-constructor-table' : 'home-driver-table',
          ),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(2, 0, 4, 5),
            child: Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      title.toUpperCase(),
                      style: type.label(8, tracking: 1),
                    ),
                  ),
                ),
                if (!largeText)
                  AnimatedSwitcher(
                    duration: duration(context, 160),
                    child: Text(
                      mode.short,
                      key: ValueKey(mode),
                      style: type.label(8, tracking: 1),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (empty case final String message when entries.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 8, 4, 8),
            child: Text(
              message,
              style: type.body(11, color: context.palette.muted),
            ),
          ),
        for (final (i, entry) in entries.indexed)
          _TowerRow(
            key: ValueKey('home-standing-${entry.id}'),
            position: entry.position,
            teamColor: GvTeamAccent.parse(entry.color),
            name: entry.name ?? '—',
            value: value(i, entry),
            leader: entry.position == 1,
            index: i,
            reveal: phase(t, i * .08, .45 + i * .08),
            compactName: compactName,
            stackValues: stackValues,
            onTap: () => onEntity(entry.id),
            spoken:
                '${entry.name ?? '—'}, ${mode.short} ${value(i, entry)}'
                '${entry.provisional == true ? ', provisional' : ''}',
          ),
      ],
    );
  }
}

extension on ChampionshipMetric {
  String get short => switch (this) {
    ChampionshipMetric.points => 'PTS',
    ChampionshipMetric.gap => 'GAP',
    ChampionshipMetric.interval => 'INT',
  };
}

class _TowerRow extends StatelessWidget {
  const _TowerRow({
    super.key,
    required this.position,
    required this.teamColor,
    required this.onTap,
    required this.spoken,
    required this.name,
    required this.value,
    required this.leader,
    required this.index,
    required this.reveal,
    required this.compactName,
    required this.stackValues,
  });

  final int? position;
  final Color? teamColor;
  final String name, value, spoken;
  final VoidCallback onTap;
  final bool leader, compactName, stackValues;
  final int index;
  final double reveal;

  static const height = 30.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final type = context.type;
    final stackValue =
        stackValues || MediaQuery.textScalerOf(context).scale(12) > 15;
    final valueText = AnimatedSwitcher(
      duration: duration(context, 170 + index * 30),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: animation.drive(
            Tween(begin: const Offset(0, .45), end: Offset.zero),
          ),
          child: child,
        ),
      ),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.centerRight,
        children: [...previous, ?current],
      ),
      child: Text(
        value,
        key: ValueKey(value),
        maxLines: 1,
        style: value == 'LEADER'
            ? type.label(7.5, color: p.accent, tracking: .8)
            : type.timing(11.5, color: leader ? p.accent : p.ink),
      ),
    );
    final nameStyle = compactName
        ? type.body(11.5, bold: true)
        : type.body(12.5, bold: true).copyWith(letterSpacing: .6);
    final row = Semantics(
      button: true,
      label: '${position ?? 'Unranked'}, $spoken',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: height),
          decoration: BoxDecoration(
            gradient: leader
                ? LinearGradient(
                    colors: [p.tint, p.tint.withValues(alpha: 0)],
                    stops: const [0, .9],
                  )
                : null,
            border: index == 0
                ? null
                : Border(top: BorderSide(color: p.line.withValues(alpha: .55))),
          ),
          padding: const EdgeInsets.fromLTRB(2, 4, 4, 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  PositionPlate(
                    position,
                    leader: leader,
                    width: 25,
                    height: 19,
                  ),
                  const SizedBox(width: 5),
                  TeamSlash(teamColor, height: 17, width: 6),
                  const SizedBox(width: 6),
                  if (!stackValue) ...[
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: nameStyle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    valueText,
                  ] else
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerEnd,
                        child: valueText,
                      ),
                    ),
                ],
              ),
              if (stackValue)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(name, style: nameStyle),
                ),
            ],
          ),
        ),
      ),
    );
    if (reveal >= 1) return row;
    // Broadcast reveal: each row wipes in on the lean, top to bottom.
    return ClipPath(
      clipper: _Wipe(reveal),
      child: Opacity(opacity: (reveal * 1.6).clamp(0.0, 1.0), child: row),
    );
  }
}

class _Wipe extends CustomClipper<Path> {
  const _Wipe(this.progress);

  final double progress;

  @override
  Path getClip(Size size) {
    final run = size.height * .3;
    final edge = (size.width + run) * progress;
    return Path()
      ..moveTo(0, 0)
      ..lineTo(edge, 0)
      ..lineTo(edge - run, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_Wipe old) => old.progress != progress;
}
