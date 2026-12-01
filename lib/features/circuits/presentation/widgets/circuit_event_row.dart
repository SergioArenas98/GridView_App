import 'package:flutter/widgets.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../home/presentation/widgets/home_card_style.dart';
import '../../../home/presentation/widgets/home_primer_parts.dart'
    show homeLinkColor;

/// One compact event link with the round, date and applicable status chips.
///
/// Under narrow constraints the round and chevron move to the first line,
/// leaving the event text and chips the full card width.
/// The entire card is one focusable button named "Open {name}".
class CircuitEventRow extends StatelessWidget {
  const CircuitEventRow({
    super.key,
    required this.roundWord,
    required this.round,
    required this.name,
    required this.linkLabel,
    required this.onOpen,
    this.nameUnavailable = false,
    this.date,
    this.statuses = const <GvPrimerStatusLabel>[],
  });

  /// The word of `roundLabel` without the number ("Round").
  final String roundWord;

  /// The round figure ("13").
  final String round;
  final String name;
  final bool nameUnavailable;
  final String? date;
  final List<GvPrimerStatusLabel> statuses;
  final String linkLabel;
  final VoidCallback onOpen;

  /// `min-height: 96px` including the padding.
  static const double minHeight = 96;
  static const double columnGap = 14;

  /// Whether a section [width] wide uses the narrow layout under [scaler]
  /// (`@container rel (max-width: 20em)`).
  static bool isNarrow(double width, TextScaler scaler) =>
      width <= GvPrimerLayout.containerEm(scaler, 20);

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        GvPrimerLayout.gutter,
        10,
        GvPrimerLayout.gutter,
        0,
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final TextScaler scaler = MediaQuery.textScalerOf(context);
          final bool narrow = isNarrow(constraints.maxWidth, scaler);
          return DecoratedBox(
            decoration: homePanelDecoration(roles),
            child: GvPrimerFocusTarget(
              key: const ValueKey<String>('circuit-related-link'),
              onActivate: onOpen,
              semanticLabel: linkLabel,
              geometry: GvPrimerFocusGeometry.leaderRow,
              fillRadius: homeCardRadius,
              pressedColor: roles.state.pressedRow,
              hoverColor: roles.state.hover,
              child: ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: GvPrimerLayout.gutter,
                    vertical: 16,
                  ),
                  child: narrow ? _narrow(roles, scaler) : _wide(roles, scaler),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _wide(GvPrimerRoles roles, TextScaler scaler) {
    final Widget right = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: _text(roles, scaler)),
            const SizedBox(width: columnGap),
            const HomeChevron(),
          ],
        ),
        if (statuses.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          _chips(),
        ],
      ],
    );
    return IntrinsicHeight(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: minHeight - 32),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Align(alignment: Alignment.topLeft, child: _round(roles, scaler)),
            const SizedBox(width: columnGap),
            const _Seam(minHeight: 48),
            const SizedBox(width: columnGap),
            Expanded(child: right),
          ],
        ),
      ),
    );
  }

  Widget _narrow(GvPrimerRoles roles, TextScaler scaler) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Align(alignment: Alignment.topLeft, child: _round(roles, scaler)),
              const SizedBox(width: columnGap),
              const _Seam(minHeight: 40),
              const Spacer(),
              const Center(child: HomeChevron()),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _text(roles, scaler),
        if (statuses.isNotEmpty) ...<Widget>[
          const SizedBox(height: 14),
          _chips(),
        ],
      ],
    );
  }

  Widget _round(GvPrimerRoles roles, TextScaler scaler) {
    final double size = GvPrimerTypography.cappedSize(scaler, 34, 44);
    return Column(
      key: const ValueKey<String>('circuit-related-round'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          roundWord,
          style: GvPrimerTypography.archivo(
            size: 13,
            weight: 700,
            height: 1.2,
          ).copyWith(color: roles.text.secondary),
        ),
        const SizedBox(height: 6),
        Transform.translate(
          offset: const Offset(-2, 0),
          child: Text(
            round,
            textScaler: TextScaler.noScaling,
            style: GvPrimerTypography.archivo(
              size: size,
              weight: 850,
              width: 125,
              height: 0.94,
              tabularFigures: true,
            ).copyWith(letterSpacing: -0.05 * size, color: roles.text.primary),
          ),
        ),
      ],
    );
  }

  Widget _text(GvPrimerRoles roles, TextScaler scaler) {
    final double size = GvPrimerTypography.cappedSize(scaler, 19, 30);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          name,
          key: const ValueKey<String>('circuit-related-name'),
          textScaler: TextScaler.noScaling,
          style: nameUnavailable
              ? GvPrimerTypography.archivo(
                  size: size,
                  weight: 650,
                  width: 96,
                  height: 1.15,
                ).copyWith(color: roles.text.secondary)
              : GvPrimerTypography.archivo(
                  size: size,
                  weight: 800,
                  width: 84,
                  height: 1.15,
                ).copyWith(color: roles.text.primary),
        ),
        if (date case final String day) ...<Widget>[
          const SizedBox(height: 3),
          Text(
            day,
            key: const ValueKey<String>('circuit-related-date'),
            style: GvPrimerTypography.archivo(
              size: 14,
              weight: 400,
              height: 1.3,
            ).copyWith(color: roles.text.secondary),
          ),
        ],
      ],
    );
  }

  Widget _chips() => Wrap(
    key: const ValueKey<String>('circuit-related-chips'),
    spacing: 6,
    runSpacing: 6,
    children: <Widget>[
      for (final GvPrimerStatusLabel s in statuses)
        GvPrimerStatusChip(label: s.label, kind: s.kind),
    ],
  );
}

/// A steel-blue livery cut between the round and the event name.
class _Seam extends StatelessWidget {
  const _Seam({required this.minHeight});

  final double minHeight;

  static const double width = 4;
  static const double maxHeight = 76;

  @override
  Widget build(BuildContext context) {
    final Color color = homeLinkColor(context.gvPrimer).withValues(alpha: 0.56);
    return SizedBox(
      width: width,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: minHeight,
            maxHeight: maxHeight,
          ),
          child: SizedBox(
            key: const ValueKey<String>('circuit-related-seam'),
            width: width,
            height: double.infinity,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: color,
                shape: const GvLiveryCut(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
