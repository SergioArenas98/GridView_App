import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../shared/presentation/visual_expression.dart';
import '../../../standings/presentation/widgets/standings_card_frame.dart'
    show StandingsLiverySurface;

/// One localized fact for the event, with its label read alongside its value.
@immutable
class GrandPrixBandFact {
  const GrandPrixBandFact(this.label, this.value);

  final String label;
  final String value;
}

/// The event hero (editorial level): round and season, the Grand Prix name in
/// display type, its status and format, the dates and location, then the
/// edition's verified circuit layout at its own proportions (registration
/// marks, no cropping) directly above the circuit link it illustrates, on a
/// localized steel-blue glow. Text and actions occupy their own space at
/// every text size.
class GrandPrixBand extends StatelessWidget {
  const GrandPrixBand({
    super.key,
    required this.chips,
    required this.roundWord,
    required this.round,
    required this.roundSpoken,
    required this.season,
    required this.name,
    required this.circuitLink,
    this.nameUnavailable = false,
    this.officialName,
    this.facts = const <GrandPrixBandFact>[],
    this.trackMap,
  });

  final List<GvPrimerStatusLabel> chips;
  final String roundWord;
  final String round;
  final String roundSpoken;
  final String season;
  final String name;
  final bool nameUnavailable;
  final String? officialName;
  final List<GrandPrixBandFact> facts;
  final ({MediaImageRequest request, String label})? trackMap;
  final Widget circuitLink;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final bool dark = roles.brightness == Brightness.dark;
    final Color steel = dark
        ? const Color(0xFFACD3EF)
        : const Color(0xFF305C7A);
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final double titleSize = GvPrimerTypography.cappedSize(
      scaler,
      nameUnavailable ? 30 : 40,
      64,
    );
    final String? official = officialName;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        GvPrimerLayout.gutter,
        12,
        GvPrimerLayout.gutter,
        0,
      ),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: KeyedSubtree(
          key: const ValueKey<String>('gp-band'),
          child: StandingsLiverySurface(
            palette: expressionPalette(
              roles,
              circuitTone,
              GvExpression.editorial,
            ),
            focalPoint: trackMap == null
                ? const Alignment(0.86, -0.4)
                : const Alignment(0.1, 0.5),
            focalGlowStrength: trackMap == null ? 0.45 : 0.8,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 6,
                        children: <Widget>[
                          _roundBadge(steel),
                          _ordered(
                            _Order.season,
                            Text(
                              season,
                              key: const ValueKey<String>('gp-band-season'),
                              style: GvPrimerTypography.archivo(
                                size: 13,
                                weight: 650,
                              ).copyWith(color: roles.text.secondary),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Semantics(
                        container: true,
                        header: true,
                        sortKey: const OrdinalSortKey(_Order.name),
                        child: Text(
                          name,
                          key: const ValueKey<String>('gp-band-name'),
                          textScaler: TextScaler.noScaling,
                          style: GvExpressionType.display(titleSize).copyWith(
                            fontWeight: nameUnavailable
                                ? FontWeight.w600
                                : null,
                            color: nameUnavailable
                                ? roles.text.secondary
                                : roles.text.primary,
                          ),
                        ),
                      ),
                      if (official != null) ...<Widget>[
                        const SizedBox(height: 6),
                        _ordered(
                          _Order.official,
                          Text(
                            official,
                            key: const ValueKey<String>('gp-band-official'),
                            style: GvPrimerTypography.archivo(
                              size: 14,
                              weight: 400,
                              height: 1.3,
                            ).copyWith(color: roles.text.secondary),
                          ),
                        ),
                      ],
                      if (chips.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 12),
                        _ordered(
                          _Order.chips,
                          Wrap(
                            key: const ValueKey<String>('gp-band-chips'),
                            spacing: 6,
                            runSpacing: 6,
                            children: <Widget>[
                              for (final GvPrimerStatusLabel chip in chips)
                                GvPrimerStatusChip(
                                  label: chip.label,
                                  kind: chip.kind,
                                  size: GvPrimerChipSize.small,
                                ),
                            ],
                          ),
                        ),
                      ],
                      if (facts.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 16),
                        _ordered(
                          _Order.facts,
                          GvPrimerFactGrid(
                            key: const ValueKey<String>('gp-band-facts'),
                            minEm: 10,
                            rowGap: 10,
                            children: <Widget>[
                              for (final GrandPrixBandFact fact in facts)
                                GvPrimerFact(
                                  label: fact.label,
                                  value: fact.value,
                                  size: GvPrimerFactSize.compact,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trackMap case final map?)
                  _TrackMap(
                    key: ValueKey(map.request),
                    request: map.request,
                    label: map.label,
                    marks: steel.withValues(alpha: dark ? 0.42 : 0.5),
                  ),
                _ordered(_Order.circuit, circuitLink),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _roundBadge(Color steel) => Semantics(
    container: true,
    sortKey: const OrdinalSortKey(_Order.round),
    label: roundSpoken,
    child: ExcludeSemantics(
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: steel.withValues(alpha: 0.13),
          shape: const GvLiveryCut(radius: 4),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: <Widget>[
              Text(
                roundWord,
                style: GvPrimerTypography.archivo(
                  size: 13,
                  weight: 700,
                ).copyWith(color: steel),
              ),
              Text(
                round,
                key: const ValueKey<String>('gp-band-round'),
                style: GvPrimerTypography.archivo(
                  size: 17,
                  weight: 850,
                  width: 86,
                  height: 1.1,
                  tabularFigures: true,
                ).copyWith(color: steel),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _ordered(double order, Widget child) => Semantics(
  container: true,
  explicitChildNodes: true,
  sortKey: OrdinalSortKey(order),
  child: child,
);

abstract final class _Order {
  static const double chips = 0;
  static const double round = 1;
  static const double season = 2;
  static const double name = 3;
  static const double official = 4;
  static const double facts = 5;
  static const double diagram = 6;
  static const double circuit = 7;
}

class _TrackMap extends StatefulWidget {
  const _TrackMap({
    super.key,
    required this.request,
    required this.label,
    required this.marks,
  });

  final MediaImageRequest request;
  final String label;
  final Color marks;

  @override
  State<_TrackMap> createState() => _TrackMapState();
}

class _TrackMapState extends State<_TrackMap> {
  bool _visible = false;

  /// Width / height of the season layouts in the catalog (16:9).
  static const double _fallbackAspect = 16 / 9;

  @override
  Widget build(BuildContext context) {
    final double ratio = widget.request.aspectRatio ?? _fallbackAspect;
    return Semantics(
      container: _visible,
      sortKey: _visible ? const OrdinalSortKey(_Order.diagram) : null,
      image: _visible ? true : null,
      label: _visible ? widget.label : null,
      child: ClipRect(
        child: Align(
          heightFactor: _visible ? 1 : 0,
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  return AspectRatio(
                    aspectRatio: ratio,
                    child: CustomPaint(
                      foregroundPainter: _Marks(color: widget.marks),
                      child: GvRemoteImage(
                        request: widget.request,
                        aspectRatio: ratio,
                        logicalWidth: constraints.maxWidth,
                        fit: BoxFit.contain,
                        showPlaceholder: false,
                        borderRadius: BorderRadius.zero,
                        decorative: true,
                        onImageAvailabilityChanged: (bool visible) {
                          if (visible != _visible) {
                            setState(() => _visible = visible);
                          }
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Corner registration marks at the layout bounds (as on Circuit Detail).
class _Marks extends CustomPainter {
  const _Marks({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint mark = Paint()
      ..color = color
      ..strokeWidth = 1;
    const double arm = 9;
    final Rect r = Offset.zero & size;
    for (final Offset corner in <Offset>[
      r.topLeft,
      r.topRight,
      r.bottomLeft,
      r.bottomRight,
    ]) {
      final double dx = corner.dx < r.center.dx ? arm : -arm;
      final double dy = corner.dy < r.center.dy ? arm : -arm;
      canvas.drawLine(corner, corner.translate(dx, 0), mark);
      canvas.drawLine(corner, corner.translate(0, dy), mark);
    }
  }

  @override
  bool shouldRepaint(_Marks old) => old.color != color;
}
