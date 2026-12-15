import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/gv_team_accent.dart';
import '../../../../core/theme/red_horizon/blade_border.dart';
import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../shared/domain/entities/calendar_entry.dart';
import '../../../shared/domain/entities/enums.dart';
import '../../../shared/domain/entities/race_result.dart';
import '../../../shared/presentation/domain_status.dart';
import '../../../shared/presentation/result_formatting.dart';
import '../../application/home_championship_summary.dart';
import '../../application/home_state.dart';
import '../home_formatting.dart';

class HorizonRaceStrip extends StatefulWidget {
  const HorizonRaceStrip({
    super.key,
    required this.state,
    required this.format,
    required this.onRound,
    required this.onCalendar,
  });

  final HomeReady state;
  final HomeFormatter format;
  final ValueChanged<int> onRound;
  final VoidCallback onCalendar;

  @override
  State<HorizonRaceStrip> createState() => _HorizonRaceStripState();
}

class _HorizonRaceStripState extends State<HorizonRaceStrip> {
  late final ScrollController _scroll;

  double _width(int index) =>
      widget.state.calendar[index].round == widget.state.event.round
      ? 128
      : 100;

  DateTime? _date(CalendarEntry entry) {
    final event = entry.grandPrix;
    return DateTime.tryParse(event.startDate ?? '') ??
        event.sessions
            .where((s) => s.type == SessionType.race)
            .firstOrNull
            ?.startTime;
  }

  double _gap(int index) {
    if (index == 0) return 0;
    final entries = widget.state.calendar;
    final before = _date(entries[index - 1]);
    final after = _date(entries[index]);
    if (before == null || after == null) return 4;
    return after.difference(before).inDays.clamp(2, 28).toDouble();
  }

  @override
  void initState() {
    super.initState();
    final index = widget.state.calendar.indexWhere(
      (e) => e.round == widget.state.event.round,
    );
    final leading = math.max(0, index - 1);
    _scroll = ScrollController(
      initialScrollOffset: Iterable<int>.generate(
        leading,
      ).fold(0.0, (total, i) => total + _width(i) + _gap(i)),
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.state.calendar;
    final l10n = widget.format.l10n;
    final scaler = MediaQuery.textScalerOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          l10n.calendarTitle,
          action: l10n.homeViewCalendar,
          onTap: widget.onCalendar,
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 54 + scaler.scale(39),
          child: ListView.builder(
            key: PageStorageKey<String>(
              'home-race-strip-${widget.state.seasonYear}',
            ),
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              final event = entry.grandPrix;
              final selected = event.round == widget.state.event.round;
              final complete =
                  event.hasResults == true ||
                  event.status == EventStatus.completed;
              final p = context.palette;
              final cancelled = event.status == EventStatus.cancelled;
              final winner = event.round == widget.state.latestResult?.round
                  ? widget.state.latestResult?.winner?.name
                  : null;
              return Padding(
                padding: EdgeInsetsDirectional.only(start: _gap(index)),
                child: SizedBox(
                  width: _width(index),
                  child: Semantics(
                    selected: selected,
                    child: _Blade(
                      selected: selected,
                      onTap: () => widget.onRound(event.round),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      event.round.toString().padLeft(2, '0'),
                                      semanticsLabel: l10n.roundLabel(
                                        '${event.round}',
                                      ),
                                      style: context.type.score(
                                        23,
                                        color: selected ? p.accent : p.ink,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                if (complete)
                                  Icon(
                                    Icons.check,
                                    size: 15,
                                    color: p.sea,
                                    semanticLabel: requiredEventStatusLabel(
                                      l10n,
                                      EventStatus.completed,
                                    ),
                                  ),
                                if (event.format == WeekendFormat.sprint)
                                  Icon(
                                    Icons.bolt,
                                    size: 16,
                                    color: p.accent,
                                    semanticLabel: l10n.weekendFormatSprint,
                                  ),
                              ],
                            ),
                            Expanded(
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  event.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.type.body(12, bold: true),
                                ),
                              ),
                            ),
                            if (winner != null || cancelled)
                              Text(
                                winner ??
                                    requiredEventStatusLabel(
                                      l10n,
                                      event.status,
                                    ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.type.label(9, color: p.muted),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class HorizonRaceTicker extends StatelessWidget {
  const HorizonRaceTicker({
    super.key,
    required this.result,
    required this.format,
    required this.onOpen,
    this.winnerId,
  });

  final RaceResult result;
  final HomeFormatter format;
  final VoidCallback onOpen;
  final String? winnerId;

  @override
  Widget build(BuildContext context) {
    final l10n = format.l10n;
    final scaler = MediaQuery.textScalerOf(context);
    final numbers = ResultFormatter(
      Localizations.localeOf(context).toLanguageTag(),
    );
    return SizedBox(
      height: 26 + scaler.scale(112),
      child: ListView.separated(
        key: PageStorageKey<String>('home-race-ticker-${result.id}'),
        scrollDirection: Axis.horizontal,
        itemCount: result.entries.length,
        separatorBuilder: (_, _) => const SizedBox(width: 3),
        itemBuilder: (context, index) {
          final row = result.entries[index];
          final timing =
              numbers.elapsed(row.elapsedTime) ??
              numbers.gap(row.gapToLeader) ??
              (row.lapsBehind == null
                  ? null
                  : l10n.resultLapsBehind(row.lapsBehind!)) ??
              row.gapText;
          final team = GvTeamAccent.parse(row.constructorColor);
          final winner = row.driverId == winnerId;
          return SizedBox(
            width: math.max(150, scaler.scale(110)),
            child: _Blade(
              team: team,
              selected: winner,
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 9,
                  horizontal: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.position == null
                          ? l10n.standingsUnrankedPosition
                          : '${row.position}',
                      semanticsLabel: row.position == null
                          ? null
                          : [
                              l10n.standingsPositionSemantics(
                                '${row.position}',
                              ),
                              if (winner) l10n.homeWinnerLabel,
                            ].join(', '),
                      style: context.type.carNumber(36),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      row.driverName ?? l10n.standingsNameUnavailable,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.type.body(13, bold: true),
                    ),
                    if (row.constructorName case final name?)
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.type.label(9),
                      ),
                    const Spacer(),
                    if (timing != null)
                      Text(
                        timing,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.type.timing(10),
                      ),
                    if (row.points case final points?)
                      Text(
                        format.points(points),
                        style: context.type.timing(10),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Blade extends StatelessWidget {
  const _Blade({
    required this.child,
    required this.onTap,
    this.team,
    this.selected = false,
  });

  final Widget child;
  final VoidCallback onTap;
  final Color? team;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final surface = selected ? p.tint : p.surface;
    return Material(
      color: surface,
      shape: HorizonBladeBorder(
        lean: .16,
        side: BorderSide(color: selected ? p.accent : p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: team == null
            ? null
            : BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color.alphaBlend(team!.withValues(alpha: .28), surface),
                    surface,
                  ],
                ),
              ),
        child: InkWell(onTap: onTap, child: child),
      ),
    );
  }
}

class HorizonChampionshipGrid extends StatefulWidget {
  const HorizonChampionshipGrid({
    super.key,
    required this.format,
    required this.drivers,
    required this.constructors,
    required this.driverFallback,
    required this.constructorFallback,
    required this.onDrivers,
    required this.onConstructors,
    required this.onDriver,
    required this.onConstructor,
  });

  final HomeFormatter format;
  final HomeChampionshipSummary drivers, constructors;
  final Widget driverFallback, constructorFallback;
  final VoidCallback onDrivers, onConstructors;
  final ValueChanged<String> onDriver, onConstructor;

  @override
  State<HorizonChampionshipGrid> createState() =>
      _HorizonChampionshipGridState();
}

class _HorizonChampionshipGridState extends State<HorizonChampionshipGrid> {
  var _mode = ChampionshipMetric.points;

  @override
  Widget build(BuildContext context) {
    final l10n = widget.format.l10n;
    final driversComparable = widget.drivers.supportsDifferences;
    final constructorsComparable = widget.constructors.supportsDifferences;
    final differencesSupported = driversComparable || constructorsComparable;
    final mode = differencesSupported ? _mode : ChampionshipMetric.points;
    final drivers = _Tower(
      title: l10n.standingsDrivers,
      summary: widget.drivers,
      fallback: widget.driverFallback,
      onStandings: widget.onDrivers,
      onEntity: widget.onDriver,
      mode: mode,
      format: widget.format,
    );
    final constructors = _Tower(
      title: l10n.standingsConstructors,
      summary: widget.constructors,
      fallback: widget.constructorFallback,
      onStandings: widget.onConstructors,
      onEntity: widget.onConstructor,
      mode: mode,
      format: widget.format,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l10n.standingsChampionshipSelector),
        if (differencesSupported) ...[
          const SizedBox(height: 6),
          ChoiceStrip(
            choices: [
              (
                ChampionshipMetric.points,
                l10n.standingsColumnPoints.toUpperCase(),
              ),
              (ChampionshipMetric.gap, l10n.horizonChampionshipGap),
              (ChampionshipMetric.interval, l10n.horizonChampionshipInterval),
            ],
            selected: mode,
            onSelect: (value) => setState(() => _mode = value),
          ),
        ],
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 310 ||
                MediaQuery.textScalerOf(context).scale(14) > 18) {
              return Column(
                children: [drivers, const SizedBox(height: 10), constructors],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: drivers),
                const SizedBox(width: 8),
                Expanded(child: constructors),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Tower extends StatelessWidget {
  const _Tower({
    required this.title,
    required this.summary,
    required this.fallback,
    required this.onStandings,
    required this.onEntity,
    required this.mode,
    required this.format,
  });

  final String title;
  final HomeChampionshipSummary summary;
  final Widget fallback;
  final VoidCallback onStandings;
  final ValueChanged<String> onEntity;
  final ChampionshipMetric mode;
  final HomeFormatter format;

  @override
  Widget build(BuildContext context) {
    final rows = summary.rows;
    if (rows.isEmpty) return fallback;
    final p = context.palette;
    final l10n = format.l10n;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextButton(
            onPressed: onStandings,
            style: TextButton.styleFrom(foregroundColor: p.sea),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: context.type.control(13, color: p.sea),
                  ),
                ),
                const Icon(Icons.arrow_forward_rounded, size: 15),
              ],
            ),
          ),
          if (rows.any((row) => row.provisional == true))
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 10),
              child: Text(
                l10n.standingsProvisionalBadge,
                style: context.type.label(10),
              ),
            ),
          for (final (index, row) in rows.take(5).indexed) ...[
            Divider(height: 1, color: p.line.withValues(alpha: .65)),
            InkWell(
              onTap: () => onEntity(row.id),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 7,
                  ),
                  child: Row(
                    children: [
                      Text(
                        row.position == null
                            ? l10n.standingsUnrankedPosition
                            : '${row.position}',
                        style: context.type.timing(11),
                      ),
                      const SizedBox(width: 5),
                      if (GvTeamAccent.parse(row.color) case final color?)
                        Transform.rotate(
                          angle: .20,
                          child: Container(width: 2, height: 17, color: color),
                        ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          row.name ?? l10n.standingsNameUnavailable,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.type.body(12, bold: index == 0),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(_value(index), style: context.type.score(12)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _value(int index) {
    final value = summary.value(index, mode);
    if (value == null) return format.l10n.standingsUnrankedPosition;
    final number = format.pointsNumber(value);
    return mode == ChampionshipMetric.points ? number : '+$number';
  }
}
