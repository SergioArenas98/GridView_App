import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';

import '../../../shared/domain/entities/detail_views.dart';
import '../../../shared/domain/entities/race_result.dart';
import '../../../shared/presentation/result_formatting.dart';
import 'results_kit.dart';
import 'weekend_kit.dart';

enum TimingMode { gap, interval }

/// Whether Timing Sheet shows the GAP / INT timing column.
///
/// Off for v1 (ADR 0033 D7): the API publishes no gap to the leader (ADR 0023
/// C-8), so the column would only ever hold the laps-behind text. The winner's
/// race time stays in the sheet's masthead. Turn this back on once the
/// backend publishes `gapToLeaderMillis`; every gap and interval rule below is
/// kept intact for that day.
const bool showResultTimingColumn = false;

/// The published order is the only order used by Timing Sheet.
class TimingSheet {
  TimingSheet(
    this.result,
    String locale, {
    this.roster = const [],
    this.showTiming = showResultTimingColumn,
  }) : format = ResultFormatter(locale);

  /// Whether the GAP / INT timing column is shown ([showResultTimingColumn]).
  final bool showTiming;

  final List<SeasonDriver> roster;

  SeasonDriver? identity(RaceResultEntry row) => roster
      .where(
        (driver) =>
            driver.driver.id == row.driverId &&
            driver.entry.season == result.season &&
            driver.entry.constructorId == row.constructorId &&
            (driver.entry.startRound ?? result.round) <= result.round &&
            (driver.entry.endRound ?? result.round) >= result.round,
      )
      .singleOrNull;

  bool get hasNumbers =>
      entries.any((row) => identity(row)?.entry.raceNumber != null);

  final RaceResult result;
  final ResultFormatter format;
  List<RaceResultEntry> get entries => result.entries;

  RaceResultEntry? get leader => entries
      .where((row) => row.position == 1 && row.status != FinishStatus.dsq)
      .singleOrNull;
  bool get hasGaps =>
      showTiming && entries.indexed.any((row) => gap(row.$1) != null);
  bool get hasIntervals =>
      showTiming && entries.indexed.any((row) => interval(row.$1) != null);
  bool get hasTime {
    if (!showTiming) return false;
    final summaryLeader = leader;
    return hasGaps ||
        entries.any(
          (row) => row.elapsedTime != null && !identical(row, summaryLeader),
        );
  }

  bool get hasPoints => entries.any((row) => row.points != null);
  bool get hasLaps => entries.any((row) => row.laps != null);
  bool get hasStatus => entries.any((row) => finishLabel(row) != null);

  String? gap(int index) {
    final row = entries[index];
    if (row.position == 1) return null;
    final laps = row.lapsBehind;
    if (laps != null && laps > 0) return '+$laps ${laps == 1 ? 'lap' : 'laps'}';
    return format.gap(_comparableGap(row)) ?? nonBlank(row.gapText);
  }

  Duration? _comparableGap(RaceResultEntry row) {
    final gap = row.gapToLeader;
    if (row.position == null ||
        row.status != FinishStatus.finished ||
        (row.lapsBehind ?? 0) > 0 ||
        gap == null ||
        gap.isNegative) {
      return null;
    }
    return gap;
  }

  String? interval(int index) {
    if (index <= 0) return null;
    final row = entries[index];
    final previous = entries[index - 1];
    final gap = _comparableGap(row);
    if (gap == null ||
        previous.position == null ||
        (previous.laps != null &&
            row.laps != null &&
            previous.laps != row.laps)) {
      return null;
    }
    if (identical(previous, leader) &&
        previous.status == FinishStatus.finished) {
      return format.gap(gap);
    }
    final previousGap = _comparableGap(previous);
    if (previousGap == null || gap < previousGap) return null;
    return format.gap(gap - previousGap);
  }

  String? value(int index, TimingMode mode) {
    final row = entries[index];
    if (row.position == 1) return format.elapsed(row.elapsedTime);
    if (mode == TimingMode.interval) return interval(index);
    return gap(index) ?? format.elapsed(row.elapsedTime);
  }

  bool fastest(RaceResultEntry row) =>
      result.fastestLap?.driverId == row.driverId || row.fastestLap == true;
}

String? finishLabel(RaceResultEntry row) => switch (row.status) {
  FinishStatus.dnf => 'DNF',
  FinishStatus.dns => 'DNS',
  FinishStatus.dsq => 'DSQ',
  FinishStatus.dnq => 'DNQ',
  FinishStatus.lapped when (row.lapsBehind ?? 0) <= 0 => 'LAPPED',
  _ => null,
};

/// How much Timing Sheet's fixed columns grow with the reader's text size.
///
/// The columns keep their approved widths at the default size and widen with
/// larger text, capped so the driver column keeps room. Every cell also
/// scales its text down to fit rather than wrapping, so a two-digit position
/// never breaks and adjacent figures (laps, points) never run together.
double timingColumnScale(BuildContext context) =>
    (MediaQuery.textScalerOf(context).scale(10) / 10).clamp(1.0, 1.6);

/// One line of [text] that scales down to fit its column instead of wrapping.
class FitLine extends StatelessWidget {
  const FitLine(
    this.text, {
    super.key,
    required this.style,
    this.alignment = Alignment.centerRight,
  });

  final String text;
  final TextStyle style;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: alignment,
    child: Text(text, maxLines: 1, softWrap: false, style: style),
  );
}

class TimingHeading extends StatelessWidget {
  const TimingHeading({
    super.key,
    required this.sheet,
    required this.mode,
    required this.onMode,
  });

  final TimingSheet sheet;
  final TimingMode mode;
  final ValueChanged<TimingMode> onMode;

  /// The pinned height: the approved 24 (72 with the GAP / INT switch) at
  /// the default text size, growing with larger text.
  double heightFor(TextScaler scaler) =>
      (sheet.hasIntervals ? 48 : 0) + math.max(24.0, scaler.scale(7) * 1.6 + 6);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final k = timingColumnScale(context);
    Widget title(String text, double width) => SizedBox(
      width: width * k,
      child: FitLine(text, style: headLabel(context)),
    );
    return ColoredBox(
      color: p.resultHeader,
      child: Column(
        children: [
          if (sheet.hasIntervals)
            SizedBox(
              height: 48,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  MiniSwitch<TimingMode>(
                    choices: const [
                      (TimingMode.gap, 'GAP'),
                      (TimingMode.interval, 'INT'),
                    ],
                    selected: mode,
                    onSelect: onMode,
                    semanticsPrefix: 'Timing',
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: p.line)),
              ),
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 30 * k,
                      child: FitLine(
                        'POS',
                        alignment: Alignment.center,
                        style: headLabel(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (sheet.hasNumbers) SizedBox(width: 25 * k),
                    Expanded(
                      child: FitLine(
                        'DRIVER',
                        alignment: Alignment.centerLeft,
                        style: headLabel(context),
                      ),
                    ),
                    if (sheet.hasStatus) title('STATUS', 42),
                    if (sheet.hasLaps) title('LAPS', 30),
                    if (sheet.hasTime)
                      title(
                        mode == TimingMode.interval
                            ? 'INT'
                            : sheet.hasGaps
                            ? 'GAP'
                            : 'TIME',
                        76,
                      ),
                    if (sheet.hasPoints) title('PTS', 33),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TimingRow extends StatelessWidget {
  const TimingRow({
    super.key,
    required this.sheet,
    required this.index,
    required this.mode,
    required this.open,
    required this.onTap,
    required this.link,
  });

  final TimingSheet sheet;
  final int index;
  final TimingMode mode;
  final bool open;
  final VoidCallback onTap;
  final WeekendLink link;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final type = context.type;
    final entry = sheet.entries[index];
    final marker = teamColor(entry);
    final identity = sheet.identity(entry);
    final driver = sheet.roster
        .where((item) => item.driver.id == entry.driverId)
        .firstOrNull
        ?.driver;
    final code =
        nonBlank(identity?.entry.shortCode) ?? nonBlank(driver?.shortCode);
    final name =
        nonBlank(entry.driverName) ??
        nonBlank(driver?.fullName) ??
        AppLocalizations.of(context).driverNameUnavailable;
    final timing = sheet.value(index, mode);
    final points = sheet.format.points(entry.points);
    final k = timingColumnScale(context);
    final rowHeight = math.max(
      40.0,
      MediaQuery.textScalerOf(context).scale(14.5) * 1.5,
    );
    Widget cell(
      String? value,
      double width, {
      bool roll = false,
      bool bold = false,
    }) {
      final style = bold ? type.score(12.5) : type.timing(10.5, color: p.ink);
      return SizedBox(
        width: width * k,
        child: roll
            ? Align(
                alignment: Alignment.centerRight,
                child: ValueRoll(value ?? '', style: style),
              )
            : FitLine(value ?? '', style: style),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.line.withValues(alpha: .5))),
      ),
      child: Material(
        color: open
            ? p.tint.withValues(alpha: .7)
            : index.isOdd
            ? p.ink.withValues(alpha: p.isDark ? .035 : .028)
            : Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              expanded: open,
              label: [
                if (entry.position case final position?) 'Position $position',
                driverName(entry),
                teamName(entry),
                if (points != null)
                  AppLocalizations.of(context).standingsPointsSemantics(points),
                ?finishLabel(entry),
              ].join(', '),
              child: InkWell(
                key: ValueKey('timing-row-${entry.driverId}'),
                onTap: onTap,
                child: ExcludeSemantics(
                  child: SizedBox(
                    height: rowHeight,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 30 * k,
                          height: rowHeight,
                          child: ColoredBox(
                            color: p.isDark ? p.film : p.ink,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              child: FitLine(
                                entry.position?.toString() ?? '—',
                                alignment: Alignment.center,
                                style: type.score(
                                  14.5,
                                  color: entry.position == 1
                                      ? p.filmAccent
                                      : coverWhite,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (marker != null)
                          Container(width: 3, color: marker)
                        else
                          const SizedBox(width: 3),
                        const SizedBox(width: 7),
                        if (sheet.hasNumbers)
                          SizedBox(
                            width: 25 * k,
                            child: Text(
                              identity?.entry.raceNumber?.toString() ?? '',
                              style: type.timing(10.5, color: p.muted),
                            ),
                          ),
                        Expanded(
                          child: Row(
                            children: [
                              if (code != null) ...[
                                Text(code, style: type.body(12.5, bold: true)),
                                const SizedBox(width: 5),
                              ],
                              Flexible(
                                child: Text(
                                  code == null
                                      ? name
                                      : nonBlank(driver?.familyName) ?? name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: code == null
                                      ? type.body(12.5, bold: true)
                                      : type.body(10.5, color: p.muted),
                                ),
                              ),
                              if (sheet.fastest(entry)) ...[
                                const SizedBox(width: 5),
                                const MarkTag('FL'),
                              ],
                            ],
                          ),
                        ),
                        if (sheet.hasStatus) cell(finishLabel(entry), 42),
                        if (sheet.hasLaps) cell(entry.laps?.toString(), 30),
                        if (sheet.hasTime) cell(timing, 76, roll: true),
                        if (sheet.hasPoints) cell(points, 33, bold: true),
                        const SizedBox(width: 12),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _RowDetails(
              child: open
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(40, 4, 12, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (entry.gridPosition case final grid?)
                            Text(
                              sheet.result.startedFromPitLane(entry)
                                  ? 'Pit lane'
                                  : 'Grid $grid',
                              style: type.body(11),
                            ),
                          if (nonBlank(entry.dnfReason) case final reason?)
                            Text(reason, style: type.body(11)),
                          Wrap(
                            spacing: 8,
                            children: [
                              TextButton(
                                onPressed: () =>
                                    link.openDriver(entry.driverId),
                                child: const Text('Driver profile'),
                              ),
                              TextButton(
                                onPressed: link.openTeam == null
                                    ? null
                                    : () => link.openTeam!(entry.constructorId),
                                child: Text(teamName(entry)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

class SheetMasthead extends StatelessWidget {
  const SheetMasthead({super.key, required this.link, required this.sheet});
  final WeekendLink link;
  final TimingSheet sheet;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final type = context.type;
    final r = sheet.result;
    final f = link.facts;
    final leader = sheet.leader;
    final status = switch (r.status) {
      ResultStatus.finalResult => 'FINAL',
      ResultStatus.provisional => 'PROVISIONAL',
      _ => null,
    };
    final session = r.sessionType == SessionType.race ? 'GRAND PRIX' : 'SPRINT';
    final title =
        '$session · ${status == null ? '' : '$status '}CLASSIFICATION';
    final fastest = r.entries.where(sheet.fastest).firstOrNull;
    final cells = <(String, String, String?)>[
      if (leader?.laps case final laps?) ('DISTANCE', '$laps', 'LAPS'),
      if (sheet.format.elapsed(leader?.elapsedTime) case final time?)
        (
          r.sessionType == SessionType.race ? 'RACE TIME' : 'SPRINT TIME',
          time,
          null,
        ),
      (
        'CLASSIFIED',
        '${r.entries.where((e) => e.position != null).length}/${r.entries.length}',
        null,
      ),
      if (fastest != null || r.fastestLap?.time != null)
        (
          'FASTEST LAP',
          sheet.format.elapsed(r.fastestLap?.time) ?? driverName(fastest!),
          r.fastestLap?.time != null && fastest != null
              ? driverName(fastest)
              : null,
        ),
    ];
    return Panel(
      corner: SurfaceCorner.compact,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'R${f.number.padLeft(2, '0')} · ${f.place.toUpperCase()} · '
                    '${f.circuitLabel?.toUpperCase() ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.label(6.8, tracking: 1),
                  ),
                ),
                const SizedBox(width: 8),
                if (status != null) MarkTag(status, color: p.sea),
              ],
            ),
            const SizedBox(height: 4),
            Text(title, style: type.label(9.5, color: p.ink, tracking: 1.6)),
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, (label, value, sub)) in cells.indexed) ...[
                    if (i > 0)
                      Container(
                        width: .8,
                        margin: const EdgeInsets.symmetric(horizontal: 9),
                        color: p.line.withValues(alpha: .8),
                      ),
                    Expanded(
                      flex: value.length > 6 ? 5 : 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LargeTextFit(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.fade,
                              softWrap: false,
                              style: type.label(6.3, tracking: .9),
                            ),
                          ),
                          const SizedBox(height: 3),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              value,
                              maxLines: 1,
                              style: type.timing(14, color: p.ink),
                            ),
                          ),
                          if (sub != null)
                            LargeTextFit(
                              child: Text(
                                sub,
                                maxLines: 1,
                                overflow: TextOverflow.fade,
                                softWrap: false,
                                style: type.label(
                                  6.3,
                                  color: p.accent,
                                  tracking: .8,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// The heading.

class _RowDetails extends StatelessWidget {
  const _RowDetails({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? child
      : AnimatedSize(
          duration: duration(context, 240),
          alignment: Alignment.topCenter,
          child: child,
        );
}
