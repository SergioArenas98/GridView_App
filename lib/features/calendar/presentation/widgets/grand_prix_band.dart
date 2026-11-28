import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';

/// One localized fact for the event, with its label read alongside its value.
@immutable
class GrandPrixBandFact {
  const GrandPrixBandFact(this.label, this.value);

  final String label;
  final String value;
}

/// The event identity and its circuit link, with an optional edition-specific
/// circuit layout. Text and actions occupy their own space at every text size.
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

  static const BorderRadius _radius = BorderRadius.all(
    Radius.circular(GvPrimerLayout.radiusMd),
  );

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final bool dark = roles.brightness == Brightness.dark;
    final Color steel = dark
        ? const Color(0xFFACD3EF)
        : const Color(0xFF305C7A);
    final Color base = dark ? const Color(0xFF161F2D) : const Color(0xFFF7F9FC);
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final double titleSize = GvPrimerTypography.cappedSize(
      scaler,
      nameUnavailable ? 32 : 42,
      66,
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
        child: DecoratedBox(
          key: const ValueKey<String>('gp-band'),
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: _radius,
            border: Border.all(
              color: Color.lerp(roles.line.subtle, steel, 0.28)!,
            ),
          ),
          child: ClipRRect(
            borderRadius: _radius,
            child: ColoredBox(
              color: base,
              child: CustomPaint(
                painter: _HeroPlane(
                  fill: dark
                      ? const Color(0xFF1D3045)
                      : const Color(0xFFEBF2F8),
                  edge: steel.withValues(alpha: 0.19),
                  rtl: Directionality.of(context) == TextDirection.rtl,
                ),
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
                              style:
                                  GvPrimerTypography.archivo(
                                    size: titleSize,
                                    weight: nameUnavailable ? 650 : 850,
                                    width: 78,
                                    height: 1.01,
                                  ).copyWith(
                                    letterSpacing: -0.02 * titleSize,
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
                        glow: steel.withValues(alpha: dark ? 0.17 : 0.22),
                      ),
                    _ordered(_Order.circuit, circuitLink),
                  ],
                ),
              ),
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
    required this.glow,
  });

  final MediaImageRequest request;
  final String label;
  final Color glow;

  @override
  State<_TrackMap> createState() => _TrackMapState();
}

class _TrackMapState extends State<_TrackMap> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) => Semantics(
    container: _visible,
    sortKey: _visible ? const OrdinalSortKey(_Order.diagram) : null,
    image: _visible ? true : null,
    label: _visible ? widget.label : null,
    child: ClipRect(
      child: Align(
        heightFactor: _visible ? 1 : 0,
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                return DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      radius: 0.52,
                      colors: <Color>[
                        widget.glow,
                        widget.glow.withValues(alpha: 0),
                      ],
                    ),
                  ),
                  child: GvRemoteImage(
                    request: widget.request,
                    aspectRatio: 1.8,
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
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

/// One trailing, steel-blue plane with a 12-degree edge, as on the Home card.
class _HeroPlane extends CustomPainter {
  const _HeroPlane({required this.fill, required this.edge, required this.rtl});

  final Color fill;
  final Color edge;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final double top = size.width * 0.83;
    final double bottom = top - GvLiveryCut.runFor(size.height);
    canvas.drawPath(
      Path()
        ..moveTo(top, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(bottom, size.height)
        ..close(),
      Paint()..color = fill,
    );
    canvas.drawLine(
      Offset(top, 0),
      Offset(bottom, size.height),
      Paint()..color = edge,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HeroPlane oldDelegate) =>
      fill != oldDelegate.fill ||
      edge != oldDelegate.edge ||
      rtl != oldDelegate.rtl;
}
