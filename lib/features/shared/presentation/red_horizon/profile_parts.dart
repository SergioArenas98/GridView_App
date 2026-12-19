import 'package:flutter/material.dart';

import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../domain/entities/enums.dart';
import '../../domain/entities/race_result.dart';

String profileStandingsLabel(int season, bool hasStanding, bool? provisional) =>
    '$season · ${!hasStanding
        ? "Awaiting standings"
        : provisional == true
        ? "Provisional standings"
        : "Standings"}';

class ProfileChampionship extends StatelessWidget {
  const ProfileChampionship({
    super.key,
    required this.metrics,
    required this.contextLine,
    required this.openStandings,
    required this.standingsKey,
  });

  final List<(String, String)> metrics;
  final String contextLine;
  final VoidCallback openStandings;
  final Key standingsKey;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Panel(
      child: Column(
        children: [
          if (metrics.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final score = context.type.score(38, color: p.sea);
                  return Wrap(
                    runSpacing: 12,
                    children: [
                      for (final (value, label) in metrics)
                        SizedBox(
                          width:
                              (profileTextColumnWidth(context, [
                                        (value, score),
                                      ]) +
                                      10)
                                  .clamp(width / metrics.length, width),
                          child: _Metric(
                            value: value,
                            label: label,
                            score: score,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          if (metrics.isNotEmpty)
            Divider(height: 1, indent: 12, endIndent: 12, color: p.line),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    contextLine,
                    style: context.type.body(12, color: p.muted),
                  ),
                ),
                TextButton(
                  key: standingsKey,
                  onPressed: openStandings,
                  style: TextButton.styleFrom(
                    foregroundColor: p.sea,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Standings',
                        style: context.type.control(12, color: p.sea),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_forward_rounded, size: 15),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.value,
    required this.label,
    required this.score,
  });

  final String value, label;
  final TextStyle score;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: score),
          const SizedBox(height: 5),
          Text(label, style: context.type.body(12, color: p.muted)),
        ],
      ),
    );
  }
}

double profileTextColumnWidth(
  BuildContext context,
  Iterable<(String, TextStyle)> examples, {
  double minimum = 0,
}) {
  final painter = TextPainter(
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  );
  var width = minimum;
  for (final (text, style) in examples) {
    painter.text = TextSpan(text: text, style: style);
    painter.layout();
    if (painter.width > width) width = painter.width.ceilToDouble();
  }
  painter.dispose();
  return width;
}

class ProfileTeamRule extends StatelessWidget {
  const ProfileTeamRule(this.color, {super.key});
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 3,
    height: 23,
    decoration: BoxDecoration(
      color: color,
      borderRadius: SurfaceCorner.teamRule.circular,
    ),
  );
}

String profileCountryFlag(String? code) =>
    code != null && RegExp(r'^[A-Z]{2}$').hasMatch(code)
    ? String.fromCharCodes(code.codeUnits.map((unit) => unit + 0x1f1a5))
    : '';

String profileResultMark(RaceResultEntry row) {
  final status = switch (row.status) {
    FinishStatus.dnf => 'DNF',
    FinishStatus.dns => 'DNS',
    FinishStatus.dsq => 'DSQ',
    FinishStatus.dnq => 'DNQ',
    FinishStatus.lapped => 'LAPPED',
    _ => null,
  };
  return [
    if (row.position case final position?) 'P$position',
    ?status,
  ].join(' \u00b7 ');
}
