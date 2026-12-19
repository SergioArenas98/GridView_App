part of 'standings_page.dart';

// The classification.

/// Widths of the value column's parts, measured once for the whole table so
/// the headings and every row share the same columns in every mode.
class _Columns {
  const _Columns({
    required this.winsWidth,
    required this.pointsWidth,
    required this.diffWidth,
    required this.hasAccent,
    required this.maxArea,
  });

  /// The victories column, the points column and the points-difference
  /// column (GAP and INT).
  final double winsWidth, pointsWidth, diffWidth;
  final bool hasAccent;
  final double maxArea;
  double get lead => hasAccent ? 56 : 49;

  /// The room between the victories and the points.
  double get separation => winsWidth == 0 ? 0 : 26;

  double get area => math.max(winsWidth + separation + pointsWidth, diffWidth);

  static _Columns measure(
    BuildContext context,
    StandingsClassification table,
    StandingsFormatter format,
    double width,
  ) {
    final type = context.type;
    final label = type.label(7.5, tracking: 1);
    final rows = table.classification;
    final hasWins = rows.any((entry) => entry.wins != null);
    return _Columns(
      maxArea: (width - 100) * .55,
      hasAccent: rows.any((entry) => entry.view.accentColor != null),
      winsWidth: hasWins
          ? textColumnWidth(context, [
              ('WINS', label),
              for (final e in rows)
                if (e.wins != null) (e.wins.toString(), _winsStyle(context)),
            ])
          : 0,
      // Room for four digits, and the widest points in the table.
      pointsWidth: textColumnWidth(context, [
        ('PTS', label),
        ('0000', type.score(20)),
        for (final e in table.entries) (e.view.points, type.score(20)),
      ]),
      diffWidth: textColumnWidth(context, [
        ('GAP', label),
        ('LEVEL', type.label(7.5, tracking: .8)),
        for (final e in rows)
          for (final mode in const [StandingsMode.gap, StandingsMode.interval])
            (standingsDifference(mode, table, e, format), type.timing(14.5)),
      ]),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _Columns &&
      other.winsWidth == winsWidth &&
      other.pointsWidth == pointsWidth &&
      other.diffWidth == diffWidth &&
      other.hasAccent == hasAccent &&
      other.maxArea == maxArea;

  @override
  int get hashCode =>
      Object.hash(winsWidth, pointsWidth, diffWidth, hasAccent, maxArea);
}

TextStyle _winsStyle(BuildContext context) =>
    context.type.timing(13, color: context.palette.ink.withValues(alpha: .66));

/// The points difference a mode shows for [entry]: behind the leader (GAP)
/// or the place ahead (INT); level is `LEVEL`.
String standingsDifference(
  StandingsMode mode,
  StandingsClassification table,
  TowerEntry entry,
  StandingsFormatter format,
) {
  final index = table.entries.indexOf(entry);
  final behind = mode == StandingsMode.interval
      ? table.interval(index)
      : table.gap(index);
  if (behind == null) return format.l10n.standingsUnrankedPosition;
  if (behind == 0) return 'LEVEL';
  final value = format.points(behind.abs());
  return behind > 0 ? '−$value' : '+$value';
}

/// The value area of a row or of the headings above it: victories beside the
/// points in PTS, a single points difference in GAP and INT.
class _Values extends StatelessWidget {
  const _Values({
    required this.mode,
    required this.columns,
    required this.wins,
    required this.points,
    required this.diff,
  });

  final StandingsMode mode;
  final _Columns columns;
  final Widget wins, points, diff;

  @override
  Widget build(BuildContext context) {
    Widget cell(double width, Widget child) => SizedBox(
      width: width,
      child: Align(alignment: Alignment.centerRight, child: child),
    );
    return SizedBox(
      width: math.min(columns.area, columns.maxArea),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: mode == StandingsMode.points
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (columns.winsWidth > 0) ...[
                    cell(columns.winsWidth, wins),
                    SizedBox(width: columns.separation),
                  ],
                  cell(columns.pointsWidth, points),
                ],
              )
            : cell(columns.diffWidth, diff),
      ),
    );
  }
}

/// Places 02 onwards: the leader is the panel above and not repeated here.
class _Classification extends StatelessWidget {
  const _Classification({
    required this.link,
    required this.mode,
    required this.table,
    required this.columns,
    required this.t,
  });

  final StandingsLink link;
  final StandingsMode mode;
  final StandingsClassification table;
  final _Columns columns;
  final double t;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final rows = table.classification;
    return Panel(
      corner: SurfaceCorner.compact,
      child: Column(
        children: [
          for (final (i, entry) in rows.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 12,
                endIndent: 12,
                color: p.line.withValues(alpha: .55),
              ),
            _Wipe(
              t: phase(t, .1 + i * .024, .5 + i * .024),
              child: _Row(
                link: link,
                entry: entry,
                table: table,
                mode: mode,
                columns: columns,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.link,
    required this.entry,
    required this.table,
    required this.mode,
    required this.columns,
  });

  final StandingsLink link;
  final TowerEntry entry;
  final StandingsClassification table;
  final StandingsMode mode;
  final _Columns columns;

  /// The row's horizontal rhythm, shared with the column headings: the left
  /// padding, the width from there to the name (position plate, movement,
  /// team slash and the space after it), the space before the value area and
  /// the right padding.
  static const inset = 10.0, beforeValue = 8.0, trailing = 12.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final type = context.type;
    final sub = [
      if (entry.code != null) entry.familyName ?? entry.name,
      ?entry.teamName,
      ?entry.view.provisionalLabel,
    ].join('  ·  ');
    final spoken = [
      entry.view.semanticLabel,
      ?numberLabel(entry),
      if (mode != StandingsMode.points)
        '${mode.spoken}: ${standingsDifference(mode, table, entry, link.format)}',
    ].join(', ');
    final diffText = standingsDifference(mode, table, entry, link.format);
    final level = diffText == 'LEVEL';
    return Semantics(
      key: ValueKey('standing-${entry.id}'),
      button: true,
      onTap: () => link.open(entry.id),
      label: '$spoken. ${link.opens}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => link.open(entry.id),
        child: SizedBox(
          height: math.max(
            link.teams ? 58 : 54,
            MediaQuery.textScalerOf(context).scale(28) + 14,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(inset, 0, trailing, 0),
            child: Row(
              children: [
                SizedBox(
                  width: 32,
                  child: PositionPlate(entry.rank, width: 29, height: 21),
                ),
                const SizedBox(width: 8),
                if (columns.hasAccent)
                  TeamSlash(entry.view.accentColor, height: 30, width: 7),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              entry.code ?? entry.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: link.teams
                                  ? type.body(15, bold: true)
                                  : type
                                        .body(16, bold: true)
                                        .copyWith(letterSpacing: .9),
                            ),
                          ),
                          if (numberLabel(entry) != null) ...[
                            const SizedBox(width: 7),
                            _TowerNumber(entry, size: 8.5),
                          ],
                        ],
                      ),
                      if (sub.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: type.label(8, tracking: .3),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: beforeValue),
                _Swap(
                  id: mode,
                  child: _Values(
                    mode: mode,
                    columns: columns,
                    wins: entry.wins == null
                        ? const SizedBox.shrink()
                        : Text(
                            entry.wins.toString(),
                            maxLines: 1,
                            style: _winsStyle(context),
                          ),
                    points: Text(
                      entry.view.points,
                      maxLines: 1,
                      style: type.score(20),
                    ),
                    diff: Text(
                      diffText,
                      maxLines: 1,
                      style: level
                          ? type.label(7.5, color: p.muted, tracking: .8)
                          : type.timing(14.5, color: p.ink),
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
}

/// Where the numbers come from: the published table and what the movement
/// marks compare it with.
String? numberLabel(TowerEntry entry) {
  if (entry.raceNumber case final number?) return 'Car $number';
  if (entry.permanentNumber case final number?) {
    return 'Permanent number $number';
  }
  return null;
}

class _TowerNumber extends StatelessWidget {
  const _TowerNumber(this.entry, {required this.size});

  final TowerEntry entry;
  final double size;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: numberLabel(entry)!,
    child: ExcludeSemantics(
      child: NumberBadge(
        number: '${entry.raceNumber ?? entry.permanentNumber}',
        teamColor: entry.view.accentColor,
        size: size,
      ),
    ),
  );
}
