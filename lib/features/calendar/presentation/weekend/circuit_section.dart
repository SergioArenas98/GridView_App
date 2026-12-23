import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../circuits/application/circuit_detail_providers.dart';
import '../../../shared/application/entity_detail_scope.dart';
import '../../../shared/domain/entities/circuit.dart';
import '../../../shared/domain/entities/grand_prix.dart';
import '../../../shared/presentation/entity_formatting.dart';
import '../atlas/geo/geo_data.dart';
import 'weekend_kit.dart';

/// The venue of a Race Weekend, at the foot of the page.
///
/// It owns the circuit's data: mounting it asks for the one on-demand refresh
/// of `circuit:<id>:<season>`, and what it shows is read from the local
/// database, so it works offline. A refresh that fails changes nothing here or
/// on the rest of the page: the values already known stay, and a value nobody
/// supplied is left out.
class CircuitSection extends ConsumerWidget {
  const CircuitSection({super.key, required this.race, this.summary});

  final GrandPrix race;

  /// The venue as the event itself describes it, until the circuit is stored.
  final Circuit? summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Circuit? stored;
    String? holder;
    if (race.circuitId.isNotEmpty) {
      final scope = EntityDetailScope(
        entityId: race.circuitId,
        originSeason: race.season,
      );
      ref.watch(circuitDetailControllerProvider(scope));
      final profile = ref.watch(circuitProfileProvider(scope)).value;
      stored = profile?.circuit;
      holder = profile?.lapRecordDriverName;
    }
    final circuit = stored ?? summary;
    final strings = AppLocalizations.of(context);
    final format = EntityFormatter(
      Localizations.localeOf(context).toLanguageTag(),
      strings,
    );
    final record = circuit?.lapRecord;
    final time = format.lapTime(record?.time);
    final facts = <(String, String)>[
      if (nonBlank(circuit?.locality) case final value?)
        (strings.fieldLocation, value),
      if (nonBlank(circuit?.country) ?? GeoData.venueCountries[race.circuitId]
          case final value?)
        (strings.fieldCountry, value),
      if (format.kilometres(circuit?.lengthMeters) case final value?)
        (strings.fieldLapLength, value),
      if (format.year(circuit?.firstGrandPrixYear) case final value?)
        (strings.fieldFirstGrandPrix, value),
      if (time != null)
        (
          strings.circuitLapRecordSection,
          EntityFormatter.joinDetails([
            time,
            holder,
            format.year(record?.year),
          ])!,
        ),
    ];
    final name = nonBlank(circuit?.name);
    if (name == null && facts.isEmpty) return const SizedBox.shrink();
    final type = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            strings.circuitTitle,
            style: type.display(DisplayRole.section).copyWith(fontSize: 22),
          ),
        ),
        const SizedBox(height: 10),
        Panel(
          corner: SurfaceCorner.compact,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (name != null) Text(name, style: type.body(16, bold: true)),
                if (facts.isNotEmpty) _Facts(facts),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Labelled values in two columns, or one when large text needs the width.
class _Facts extends StatelessWidget {
  const _Facts(this.facts);
  final List<(String, String)> facts;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = MediaQuery.textScalerOf(context).scale(10) > 13 ? 1 : 2;
        final width = (constraints.maxWidth - 14 * (columns - 1)) / columns;
        return Wrap(
          spacing: 14,
          children: [
            for (final (i, (label, value)) in facts.indexed)
              SizedBox(
                // A last value on its own row takes the full width.
                width: i.isEven && i == facts.length - 1
                    ? constraints.maxWidth
                    : width,
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label.toUpperCase(),
                          semanticsLabel: label,
                          style: type.label(7, tracking: 1),
                        ),
                        const SizedBox(height: 1),
                        Text(value, style: type.body(12)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
