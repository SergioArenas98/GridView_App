import 'package:flutter/widgets.dart';

import '../../../../core/theme/theme.dart';

/// One attribute of the lap record (holder or year).
@immutable
class CircuitRecordAttribute {
  const CircuitRecordAttribute({
    required this.label,
    required this.value,
    this.unavailable = false,
    this.tabular = false,
  });

  final String label;
  final String value;

  /// [value] is localized unavailable copy ("Driver unavailable"): set as a
  /// statement, not a name (PD-13a).
  final bool unavailable;

  /// A figure (the year): tabular.
  final bool tabular;
}

/// A compact timing readout with only the available record attributes.
class CircuitLapRecord extends StatelessWidget {
  const CircuitLapRecord({
    super.key,
    required this.timeLabel,
    this.time,
    this.attributes = const <CircuitRecordAttribute>[],
  });

  final String timeLabel;
  final String? time;
  final List<CircuitRecordAttribute> attributes;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextStyle term = GvPrimerTypography.archivo(
      size: 13,
      weight: 700,
      height: 1.25,
    ).copyWith(color: roles.text.secondary);
    final double timeSize = GvPrimerTypography.cappedSize(scaler, 28, 38);
    final double valueSize = GvPrimerTypography.cappedSize(scaler, 17, 28);
    return Padding(
      key: const ValueKey<String>('circuit-lap-record'),
      padding: const EdgeInsets.fromLTRB(
        GvPrimerLayout.gutter,
        12,
        GvPrimerLayout.gutter,
        0,
      ),
      child: Wrap(
        spacing: 22,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: <Widget>[
          if (time case final String shownTime)
            _field(
              label: timeLabel,
              term: term,
              value: Text(
                shownTime,
                key: const ValueKey<String>('circuit-lap-time'),
                textScaler: TextScaler.noScaling,
                style: GvPrimerTypography.archivo(
                  size: timeSize,
                  weight: 830,
                  width: 106,
                  height: 1,
                  tabularFigures: true,
                ).copyWith(color: roles.text.primary),
              ),
            ),
          for (final CircuitRecordAttribute attribute in attributes)
            _field(
              label: attribute.label,
              term: term,
              value: Text(
                attribute.value,
                key: attribute.unavailable
                    ? const ValueKey<String>('circuit-lap-unavailable')
                    : null,
                textScaler: TextScaler.noScaling,
                style:
                    GvPrimerTypography.archivo(
                      size: valueSize,
                      weight: attribute.unavailable ? 600 : 780,
                      width: 90,
                      height: 1.2,
                      tabularFigures: attribute.tabular,
                    ).copyWith(
                      color: attribute.unavailable
                          ? roles.text.secondary
                          : roles.text.primary,
                    ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _field({
    required String label,
    required TextStyle term,
    required Text value,
  }) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(label, style: term),
        const SizedBox(height: 4),
        value,
      ],
    ),
  );
}

/// The season line that leads the related section in both states
/// (`.rel__season`, PD-13b): `seasonLabel` with the ready state's season,
/// 4px under the title, 14px weight 600, line height 1.3, secondary.
class CircuitSeasonLine extends StatelessWidget {
  const CircuitSeasonLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        GvPrimerLayout.gutter,
        4,
        GvPrimerLayout.gutter,
        0,
      ),
      child: Text(
        text,
        key: const ValueKey<String>('circuit-related-season'),
        style: GvPrimerTypography.archivo(
          size: 14,
          weight: 600,
          height: 1.3,
        ).copyWith(color: roles.text.secondary),
      ),
    );
  }
}

/// The no-event statement (`.rel__none`): 14px below the season line, 16px
/// padding on the gutter between `line.subtle` hairlines, 16px weight 650,
/// line height 1.35. Not a card, not a link.
///
/// The copy is the existing `circuitNoRelatedGrandPrix`, shown exactly when
/// the current screen showed it (no related event in the read model). Its
/// correctness when the season's calendar is not materialized is CR-04 /
/// PD-14 / CIR-02, deferred to a separate functional step.
class CircuitNoEvent extends StatelessWidget {
  const CircuitNoEvent(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final BorderSide hairline = BorderSide(color: roles.line.subtle);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: DecoratedBox(
        key: const ValueKey<String>('circuit-related-none'),
        decoration: BoxDecoration(
          border: Border(top: hairline, bottom: hairline),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: GvPrimerLayout.gutter,
            vertical: 16,
          ),
          child: Text(
            text,
            style: GvPrimerTypography.archivo(
              size: 16,
              weight: 650,
              height: 1.35,
            ).copyWith(color: roles.text.primary),
          ),
        ),
      ),
    );
  }
}
