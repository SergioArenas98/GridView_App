part of 'standings_page.dart';

// The leader.

/// The leader on film: the name in italic, the points, the margin and a
/// rail with the second place on it.
class _LeaderSlab extends StatelessWidget {
  const _LeaderSlab({required this.link, required this.table});

  final StandingsLink link;
  final StandingsClassification table;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final leader = table.featured!;
    final second = table.classification.firstOrNull;
    final lead = second == null || second.rank == null
        ? null
        : leader.points - second.points;
    final secondMark = (second?.view.nameIsFallback ?? false)
        ? 'P${second!.rank}'
        : second?.mark;
    final type = context.type;
    final accent = p.filmAccent;
    final color = leader.view.accentColor;
    final kicker = leader.view.leaderLabel!;
    final leadText = lead == null || lead < 0
        ? null
        : lead == 0
        ? 'LEVEL WITH ${secondMark!.toUpperCase()}'
        : '+${link.format.points(lead)} TO ${secondMark!.toUpperCase()}';
    final spoken = [
      leader.view.semanticLabel,
      ?numberLabel(leader),
      ?leadText,
      link.opens,
    ].join(', ');
    return Semantics(
      key: ValueKey('standing-${leader.id}'),
      button: true,
      onTap: () => link.open(leader.id),
      label: spoken,
      excludeSemantics: true,
      child: Material(
        color: p.film,
        shape: const _SlabBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => link.open(leader.id),
          splashColor: coverWhite.withValues(alpha: .08),
          child: SizedBox(
            height: 168,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _SlabPainter(
                      team: color ?? accent,
                      film: p.film,
                      accent: accent,
                    ),
                  ),
                ),
                Positioned(
                  left: -6,
                  bottom: -38,
                  child: Text(
                    '1',
                    textScaler: TextScaler.noScaling,
                    style: type.carNumber(
                      210,
                      color: accent.withValues(alpha: .13),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 16, 0),
                  child: LayoutBuilder(
                    builder: (context, constraints) => Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                kicker.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: type.label(
                                  7.5,
                                  color: accent,
                                  tracking: 1.2,
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (leader.givenName != null &&
                                  leader.familyName != null)
                                Text(
                                  leader.givenName!.toUpperCase(),
                                  style: type.label(
                                    9,
                                    color: coverSoft,
                                    tracking: 1.4,
                                  ),
                                ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  leader.familyName ?? leader.name,
                                  maxLines: 1,
                                  style: type
                                      .carNumber(
                                        link.teams ? 30 : 36,
                                        color: coverWhite,
                                      )
                                      .copyWith(height: 1.05),
                                ),
                              ),
                              if (numberLabel(leader) != null ||
                                  leader.teamName != null ||
                                  (link.teams && color != null)) ...[
                                const SizedBox(height: 7),
                                Row(
                                  children: [
                                    if (numberLabel(leader) != null) ...[
                                      _TowerNumber(leader, size: 9.5),
                                      if (leader.teamName != null)
                                        const SizedBox(width: 8),
                                    ] else if (link.teams && color != null)
                                      TeamSlash(color, height: 14),
                                    if (leader.teamName case final team?)
                                      Flexible(
                                        child: Text(
                                          team,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: type.body(
                                            11,
                                            color: coverSoft,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                              if (leader.view.provisionalLabel
                                  case final label?)
                                Text(
                                  label,
                                  style: type.label(8, color: coverSoft),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: constraints.maxWidth * .50,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const SizedBox(height: 14),
                              FittedBox(
                                alignment: Alignment.centerRight,
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      leader.view.points,
                                      style: type.score(54, color: coverWhite),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      link.format.pointsUnit.toUpperCase(),
                                      style: type.label(
                                        8,
                                        color: accent,
                                        tracking: 1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              if (leadText != null)
                                Text(
                                  leadText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: type.timing(11, color: accent),
                                ),
                              if (link.format.wins(leader.wins)
                                  case final wins?) ...[
                                const SizedBox(height: 2),
                                Text(
                                  wins.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: type.label(
                                    7.5,
                                    color: coverSoft,
                                    tracking: 1,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (second != null &&
                    lead != null &&
                    lead > 0 &&
                    second.points >= 0)
                  Positioned(
                    left: 18,
                    right: 16,
                    bottom: 12,
                    height: 22,
                    child: CustomPaint(
                      painter: _LeadRail(
                        leader: leader.points,
                        second: second.points,
                        secondMark: secondMark!,
                        margin: '+${link.format.points(lead)}',
                        secondColor: second.view.accentColor ?? coverSoft,
                        leaderColor: color ?? accent,
                        accent: accent,
                        style: type.label(6.8, color: coverSoft, tracking: .6),
                        scaler: MediaQuery.textScalerOf(context),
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

/// The slab's outline: square, with the top-right corner cut on the lean.
class _SlabBorder extends ShapeBorder {
  const _SlabBorder();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  Path _path(Rect r) => Path()
    ..moveTo(r.left, r.top)
    ..lineTo(r.right - 26, r.top)
    ..lineTo(r.right, r.top + 18)
    ..lineTo(r.right, r.bottom)
    ..lineTo(r.left + 10, r.bottom)
    ..lineTo(r.left, r.bottom - 7)
    ..close();

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

/// Film, warmed by the team's colour, with speed strokes on the lean.
class _SlabPainter extends CustomPainter {
  const _SlabPainter({
    required this.team,
    required this.film,
    required this.accent,
  });

  final Color team, film, accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            film,
            Color.lerp(film, team, .16)!,
            Color.lerp(film, team, .34)!,
          ],
          stops: const [.2, .7, 1],
        ).createShader(rect),
    );
    // Strokes: parallelograms on the brand's lean, brightest at the right.
    for (var i = 0; i < 9; i++) {
      final x = size.width * (.46 + i * .075);
      final w = 3.0 + (i % 3) * 5;
      final path = Path()
        ..moveTo(x + size.height * .42, 0)
        ..lineTo(x + size.height * .42 + w, 0)
        ..lineTo(x + w, size.height)
        ..lineTo(x, size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = team.withValues(alpha: .05 + .018 * i),
      );
    }
    // A fine rim along the top, as on the Baseline glass.
    canvas.drawLine(
      Offset.zero,
      Offset(size.width - 26, 0),
      Paint()
        ..color = accent.withValues(alpha: .35)
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_SlabPainter old) =>
      old.team != team || old.film != film || old.accent != accent;
}

/// The leader's margin on a rail: zero to the leader's points, the second
/// place's mark on it and the margin between them in the accent.
class _LeadRail extends CustomPainter {
  const _LeadRail({
    required this.leader,
    required this.second,
    required this.secondMark,
    required this.margin,
    required this.secondColor,
    required this.leaderColor,
    required this.accent,
    required this.style,
    required this.scaler,
  });

  final num leader, second;
  final String secondMark, margin;
  final Color secondColor, leaderColor, accent;
  final TextStyle style;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height - 4;
    double x(num v) => leader <= 0 ? 0 : v / leader * size.width;
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width, y),
      Paint()
        ..color = coverWhite.withValues(alpha: .22)
        ..strokeWidth = 1,
    );
    canvas.drawLine(
      Offset(x(second), y),
      Offset(size.width, y),
      Paint()
        ..color = accent
        ..strokeWidth = 2.4,
    );
    for (final (v, color) in [(second, secondColor), (leader, leaderColor)]) {
      final path = BladePainter.path(
        const Size(4, 10),
        .3,
      ).shift(Offset(x(v) - 2, y - 5));
      canvas.drawPath(path, Paint()..color = color);
    }
    final label = layoutText(secondMark, style, scaler);
    label.paint(
      canvas,
      Offset(
        (x(second) - label.width / 2).clamp(
          0,
          math.max(0, size.width - label.width),
        ),
        y - 8 - label.height,
      ),
    );
    label.dispose();
    final marginText = layoutText(
      margin,
      style.copyWith(color: accent),
      scaler,
    );
    final mid = (x(second) + size.width) / 2;
    if (size.width - x(second) > marginText.width + 8) {
      marginText.paint(
        canvas,
        Offset(mid - marginText.width / 2, y - 8 - marginText.height),
      );
    }
    marginText.dispose();
  }

  @override
  bool shouldRepaint(_LeadRail old) =>
      old.leader != leader ||
      old.second != second ||
      old.accent != accent ||
      old.leaderColor != leaderColor ||
      old.secondColor != secondColor ||
      old.secondMark != secondMark ||
      old.margin != margin ||
      old.style != style ||
      old.scaler != scaler;
}
