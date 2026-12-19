typedef ChampionshipSummary = ({
  String id,
  int? position,
  double points,
  String? name,
  String? color,
  bool? provisional,
});

enum ChampionshipMetric { points, gap, interval }

/// Difference modes require a confirmed lead and comparable adjacent rows
/// in the published order. A tie is comparable only at equal points.
class HomeChampionshipSummary {
  HomeChampionshipSummary(this.rows)
    : supportsDifferences =
          rows.length > 1 &&
          rows.first.position == 1 &&
          Iterable<int>.generate(rows.length - 1).every((index) {
            final before = rows[index];
            final after = rows[index + 1];
            return before.position != null &&
                after.position != null &&
                before.points >= after.points &&
                (after.position == before.position! + 1 ||
                    (after.position == before.position &&
                        after.points == before.points));
          });

  final List<ChampionshipSummary> rows;
  final bool supportsDifferences;

  double? value(int index, ChampionshipMetric metric) {
    final points = rows[index].points;
    if (metric == ChampionshipMetric.points) return points;
    if (!supportsDifferences || index == 0) return null;
    final reference = metric == ChampionshipMetric.gap
        ? rows.first
        : rows[index - 1];
    return reference.points - points;
  }
}
