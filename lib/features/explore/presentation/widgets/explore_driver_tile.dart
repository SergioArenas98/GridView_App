import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../shared/presentation/visual_expression.dart';

/// The Explore drivers collection as a discovery grid: two columns of
/// photography-led tiles at ordinary widths. Where two columns no longer fit
/// (narrow screens, large text) each driver becomes one compact horizontal
/// tile — copy on the leading side, portrait on the trailing side — instead
/// of a full-width tile with a very tall photograph.
class ExploreDriverGrid extends StatelessWidget {
  const ExploreDriverGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  static const double _spacing = 12;

  /// One column below this width or from this text scale.
  static const double _minTwoColumnWidth = 340;
  static const double _singleColumnScale = 1.6;

  /// Whether the grid shows one horizontal tile per row at this size.
  static bool singleColumn(BuildContext context) {
    final double scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return MediaQuery.sizeOf(context).width < _minTwoColumnWidth ||
        scale >= _singleColumnScale;
  }

  @override
  Widget build(BuildContext context) {
    final bool single = singleColumn(context);
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: single ? 1 : 2,
        mainAxisSpacing: _spacing,
        crossAxisSpacing: _spacing,
        mainAxisExtent: ExploreDriverTile.extentFor(
          MediaQuery.textScalerOf(context),
          horizontal: single,
        ),
      ),
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int index) =>
            _TileLayout(horizontal: single, child: itemBuilder(context, index)),
        childCount: itemCount,
      ),
    );
  }
}

/// Hands the grid's layout decision to the tiles below it.
class _TileLayout extends InheritedWidget {
  const _TileLayout({required this.horizontal, required super.child});

  final bool horizontal;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TileLayout>()?.horizontal ??
      false;

  @override
  bool updateShouldNotify(_TileLayout oldWidget) =>
      oldWidget.horizontal != horizontal;
}

/// One driver in the discovery grid: a waist-up portrait on a moderated team
/// backdrop with a localized studio light, the race number as a light
/// numeral, and the surname leading the given name and team.
///
/// Without a portrait the race number becomes the tile's visual anchor (or
/// the initials, when the driver has no number), drawn large and quiet in the
/// team tone, so the tile reads as deliberate rather than empty.
class ExploreDriverTile extends StatefulWidget {
  const ExploreDriverTile({
    super.key,
    required this.name,
    required this.semanticLabel,
    required this.onOpen,
    this.team,
    this.teamColor,
    this.number,
    this.portrait,
  });

  final String name;
  final String semanticLabel;
  final VoidCallback onOpen;
  final String? team;
  final Color? teamColor;
  final String? number;
  final GvPortraitResolver? portrait;

  static const double _pad = 12;
  static const double _givenSize = 13;
  static const double _surnameSize = 21;
  static const double _teamSize = 12;
  static const double _numberSize = 26;

  /// The trailing portrait width of a horizontal tile.
  static double horizontalArtWidth(double tileWidth) =>
      (tileWidth * 0.42).clamp(112.0, 180.0);

  /// The tile height for the ambient text scale. Vertical tiles: a photo
  /// area plus a text block for one given-name line, two surname lines and
  /// two team lines. Horizontal tiles: the copy column (number, names, team)
  /// with a floor that still frames a waist-up portrait.
  static double extentFor(TextScaler scaler, {required bool horizontal}) {
    final double names =
        scaler.scale(_givenSize) * 1.12 +
        scaler.scale(_surnameSize) * 0.98 * 2 +
        6 +
        scaler.scale(_teamSize) * 1.22 * 2;
    if (horizontal) {
      final double copy =
          _pad * 2 + scaler.scale(_numberSize) * 0.9 + 8 + names;
      return copy < 148 ? 148 : copy;
    }
    return 150 + _pad * 2 + names;
  }

  @override
  State<ExploreDriverTile> createState() => _ExploreDriverTileState();
}

class _ExploreDriverTileState extends State<ExploreDriverTile> {
  bool _art = false;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final bool horizontal = _TileLayout.of(context);
    final Color ink = roles.text.primary;
    final Color surface = expressionSurface(roles);
    final GvPortraitResolver? resolve = widget.portrait;
    final bool known = resolve != null && resolve(160) != null;
    final Widget photo = _PhotoArea(
      roles: roles,
      teamColor: widget.teamColor,
      lit: _art,
      horizontal: horizontal,
      portrait: known
          ? GvPortraitFrame(
              key: const ValueKey<String>('explore-row-media'),
              resolve: resolve,
              framing: GvPortraitFraming.waistUp,
              headroom: 0.04,
              alignX: horizontal ? 0.2 : 0,
              onImageAvailabilityChanged: (bool v) {
                if (v != _art) setState(() => _art = v);
              },
            )
          : null,
      fallback: _MissingPortrait(
        name: widget.name,
        number: widget.number,
        teamColor: widget.teamColor,
      ),
    );
    final Widget copy = _Copy(
      name: widget.name,
      team: widget.team,
      teamColor: widget.teamColor,
      surface: surface,
    );
    // The number is information: it stays in the copy corner whenever a
    // portrait is shown; without one the large anchor numeral carries it.
    final Widget? number = known && widget.number != null
        ? Text(
            widget.number!,
            key: const ValueKey<String>('explore-row-fig'),
            style: GvExpressionType.figure(
              ExploreDriverTile._numberSize,
              weight: 300,
              width: 108,
            ).copyWith(color: ink.withValues(alpha: 0.88), height: 0.9),
          )
        : null;
    return GvPrimerFocusTarget(
      semanticLabel: widget.semanticLabel,
      role: GvPrimerTargetRole.link,
      onActivate: widget.onOpen,
      geometry: GvPrimerFocusGeometry.leaderRow,
      ringColor: ink,
      pressedColor: roles.state.pressedRow,
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(GvPrimerLayout.radiusMd),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: surface,
              border: Border.all(color: roles.line.subtle),
              borderRadius: BorderRadius.circular(GvPrimerLayout.radiusMd),
            ),
            child: horizontal
                ? _horizontal(photo: photo, copy: copy, number: number)
                : _vertical(photo: photo, copy: copy, number: number),
          ),
        ),
      ),
    );
  }

  Widget _vertical({
    required Widget photo,
    required Widget copy,
    required Widget? number,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Expanded(
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            photo,
            if (number != null)
              PositionedDirectional(top: 10, start: 12, child: number),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          ExploreDriverTile._pad,
          0,
          ExploreDriverTile._pad,
          ExploreDriverTile._pad,
        ),
        child: copy,
      ),
    ],
  );

  Widget _horizontal({
    required Widget photo,
    required Widget copy,
    required Widget? number,
  }) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints c) {
      final double art = ExploreDriverTile.horizontalArtWidth(c.maxWidth);
      return Stack(
        fit: StackFit.expand,
        children: <Widget>[
          photo,
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              ExploreDriverTile._pad + 2,
              ExploreDriverTile._pad,
              art + 8,
              ExploreDriverTile._pad,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[?number, const Spacer(), copy],
            ),
          ),
        ],
      );
    },
  );
}

/// The photograph's backdrop, studio light and portrait (or its fallback),
/// with the image dissolving into the copy side.
class _PhotoArea extends StatelessWidget {
  const _PhotoArea({
    required this.roles,
    required this.teamColor,
    required this.lit,
    required this.horizontal,
    required this.portrait,
    required this.fallback,
  });

  final GvPrimerRoles roles;
  final Color? teamColor;
  final bool lit;
  final bool horizontal;
  final Widget? portrait;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final bool dark = roles.brightness == Brightness.dark;
    final Color surface = expressionSurface(roles);
    final Color backdrop = expressionTint(
      roles,
      teamColor,
      GvExpression.discovery,
    );
    final Color light = Color.lerp(
      backdrop,
      dark ? roles.text.primary : (roles.surface.card ?? roles.surface.band),
      dark ? 0.10 : 0.55,
    )!;
    return horizontal
        ? _horizontal(surface, backdrop, light)
        : _vertical(surface, backdrop, light);
  }

  /// The photo area above the copy: it fades downward into the text block.
  Widget _vertical(Color surface, Color backdrop, Color light) => Stack(
    fit: StackFit.expand,
    children: <Widget>[
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[backdrop, surface],
            stops: const <double>[0.2, 1],
          ),
        ),
      ),
      // The studio light: a Focal Glow behind the head.
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.45),
            radius: 0.62,
            colors: <Color>[
              light.withValues(alpha: lit ? 1 : 0.6),
              light.withValues(alpha: 0),
            ],
          ),
        ),
      ),
      if (portrait case final Widget image)
        Padding(padding: const EdgeInsets.only(top: 8), child: image)
      else
        fallback,
      IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                surface.withValues(alpha: 0),
                surface.withValues(alpha: 0),
                surface.withValues(alpha: 0.72),
                surface,
              ],
              stops: const <double>[0, 0.62, 0.86, 1],
            ),
          ),
        ),
      ),
    ],
  );

  /// The whole horizontal tile: the team backdrop rises from the copy side
  /// toward the trailing portrait, so there is no panel edge; the portrait
  /// itself fades out on its leading side.
  Widget _horizontal(Color surface, Color backdrop, Color light) =>
      LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          final double art = ExploreDriverTile.horizontalArtWidth(c.maxWidth);
          final double share = (art / c.maxWidth).clamp(0.0, 1.0);
          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerEnd,
                    end: AlignmentDirectional.centerStart,
                    colors: <Color>[backdrop, backdrop, surface],
                    stops: <double>[
                      0,
                      share * 0.45,
                      (share * 1.35).clamp(0, 1),
                    ],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: AlignmentDirectional(1 - share, -0.3),
                    radius: 0.85,
                    colors: <Color>[
                      light.withValues(alpha: lit ? 1 : 0.6),
                      light.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
              PositionedDirectional(
                top: 0,
                bottom: 0,
                end: 0,
                width: art,
                child: portrait == null
                    ? fallback
                    : ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (Rect bounds) =>
                            LinearGradient(
                              begin: AlignmentDirectional.centerStart,
                              end: AlignmentDirectional.centerEnd,
                              colors: const <Color>[
                                Color(0x00000000),
                                Color(0xFF000000),
                              ],
                              stops: const <double>[0, 0.3],
                            ).createShader(
                              bounds,
                              textDirection: Directionality.of(context),
                            ),
                        child: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: portrait,
                        ),
                      ),
              ),
            ],
          );
        },
      );
}

/// The surname leads; the given name and team follow in quieter type.
class _Copy extends StatelessWidget {
  const _Copy({
    required this.name,
    required this.team,
    required this.teamColor,
    required this.surface,
  });

  final String name;
  final String? team;
  final Color? teamColor;
  final Color surface;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final Color ink = roles.text.primary;
    final Color meta = expressionMeta(roles);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        EditorialName(
          name,
          key: const ValueKey<String>('explore-row-name'),
          givenMaxLines: 1,
          maxLines: 2,
          givenStyle: GvExpressionType.given(
            ExploreDriverTile._givenSize,
          ).copyWith(color: Color.lerp(ink, meta, 0.35)),
          surnameStyle: GvExpressionType.display(
            ExploreDriverTile._surnameSize,
            width: 80,
          ).copyWith(color: ink),
        ),
        if (team case final String value) ...<Widget>[
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: GvPrimerTeamMark(
                  shape: GvPrimerTeamShape.tick,
                  color: teamColor ?? roles.line.strong,
                  surface: surface,
                  length: 12,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value,
                  maxLines: 2,
                  style: GvExpressionType.meta(
                    ExploreDriverTile._teamSize,
                  ).copyWith(color: meta),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// A photo area with no accepted portrait: the race number (or initials)
/// as a large, light numeral in the team tone, set low like a livery number.
class _MissingPortrait extends StatelessWidget {
  const _MissingPortrait({
    required this.name,
    required this.number,
    required this.teamColor,
  });

  final String name;
  final String? number;
  final Color? teamColor;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final Color tone = Color.lerp(
      roles.text.primary,
      teamColor ?? roles.line.strong,
      roles.brightness == Brightness.dark ? 0.35 : 0.55,
    )!;
    final String mark = number ?? displayInitials(name);
    return ExcludeSemantics(
      key: const ValueKey<String>('explore-row-missing'),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) => Align(
          alignment: const Alignment(0.15, 0.1),
          child: Text(
            mark,
            // The race number is still the tile's number; initials are not.
            key: ValueKey<String>(
              number == null ? 'explore-row-initials' : 'explore-row-fig',
            ),
            textScaler: TextScaler.noScaling,
            maxLines: 1,
            style: GvExpressionType.figure(
              // About 0.62 em per glyph at this width: the mark fits the slot.
              math
                  .min(
                    c.maxHeight * 0.5,
                    c.maxWidth * 0.78 / (mark.length * 0.62),
                  )
                  .clamp(36.0, 92.0),
              weight: 200,
              width: 112,
            ).copyWith(color: tone.withValues(alpha: 0.36), height: 1),
          ),
        ),
      ),
    );
  }
}
