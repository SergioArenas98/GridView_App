import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../shared/presentation/visual_expression.dart';
import '../../../standings/presentation/widgets/standings_card_frame.dart';

/// The driver's editorial hero: given name over a display surname, the season,
/// the team and nationality, the race number as information and as a large
/// decorative numeral, and a waist-up portrait on a localized team glow.
///
/// The identity is complete without the portrait. Until a portrait has
/// decoded the hero keeps its compact composition (the large numeral is the
/// visual anchor); a decoded portrait expands it. Absent, pending and failed
/// images never move it.
class DriverHero extends StatelessWidget {
  const DriverHero({
    super.key,
    required this.name,
    required this.season,
    required this.portrait,
    this.team,
    this.teamColor,
    this.nationality,
    this.nationalityLabel,
    this.number,
    this.code,
  });

  final String name;
  final String season;
  final String? team;
  final Color? teamColor;
  final String? nationality;
  final String? nationalityLabel;
  final ({String label, String value})? number;
  final String? code;
  final MediaImageRequest? Function(BuildContext context, double width)
  portrait;

  /// The width the portrait is always requested at, so the request (and its
  /// cache key) is the same in the compact and the expanded composition.
  static const double _portraitRequestWidth = 280;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final StandingsCardPalette palette = expressionPalette(
      roles,
      teamColor,
      GvExpression.editorial,
    );
    final MediaImageRequest? request = portrait(context, _portraitRequestWidth);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        GvPrimerLayout.gutter,
        12,
        GvPrimerLayout.gutter,
        0,
      ),
      child: Semantics(
        key: const ValueKey<String>('driver-plate'),
        container: true,
        explicitChildNodes: true,
        child: _DriverHeroSurface(
          key: ValueKey<String?>(request?.cacheKey),
          hero: this,
          request: request,
          palette: palette,
        ),
      ),
    );
  }
}

class _DriverHeroSurface extends StatefulWidget {
  const _DriverHeroSurface({
    super.key,
    required this.hero,
    required this.request,
    required this.palette,
  });

  final DriverHero hero;
  final MediaImageRequest? request;
  final StandingsCardPalette palette;

  @override
  State<_DriverHeroSurface> createState() => _DriverHeroSurfaceState();
}

class _DriverHeroSurfaceState extends State<_DriverHeroSurface> {
  bool _hasPortrait = false;

  static const double _inset = 18;
  static const double _expandedHeight = 348;

  DriverHero get _hero => widget.hero;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final double width = c.maxWidth;
        final bool dark = roles.brightness == Brightness.dark;
        // Narrow phones give the portrait half the card instead of 58%, so
        // the side-by-side composition holds at 320dp.
        final double sideArt = width * (width < 330 ? 0.50 : 0.58);
        final double splitArt = width * 0.46;
        // Three compositions, chosen by the space the copy needs:
        // * side — identity and facts beside a full-height portrait;
        // * split — the identity across the top, then facts beside a shorter
        //   portrait (larger text);
        // * stacked — everything above a portrait band (very large text on a
        //   narrow screen).
        final _HeroLayout layout = width - sideArt >= scaler.scale(140)
            ? _HeroLayout.side
            : (width - splitArt - _inset >= scaler.scale(128)
                  ? _HeroLayout.split
                  : _HeroLayout.stacked);
        final double art = layout == _HeroLayout.side ? sideArt : splitArt;
        final bool expanded = _hasPortrait;
        final bool side = expanded && layout == _HeroLayout.side;
        final bool split = expanded && layout == _HeroLayout.split;
        final bool stacked = expanded && layout == _HeroLayout.stacked;
        final double portraitHeight = switch (layout) {
          _HeroLayout.side => (width < 330 ? 300 : _expandedHeight) - 24,
          _HeroLayout.split => 236,
          _HeroLayout.stacked => 236,
        };
        final double textEnd = side ? art - 22 : 0;
        // The lower edge dissolves into a tone of the card itself. In Light
        // the fade is shorter and slightly tinted, so the suit is not veiled
        // in a milky band.
        final Color fadeTone = dark
            ? widget.palette.base
            : Color.lerp(widget.palette.base, widget.palette.plane, 0.45)!;
        return StandingsLiverySurface(
          palette: widget.palette,
          focalPoint: expanded
              ? (stacked ? const Alignment(0, 0.7) : const Alignment(0.62, 0.2))
              : const Alignment(0.82, -0.2),
          focalGlowStrength: expanded ? 0.95 : 0.6,
          child: Stack(
            children: <Widget>[
              if (_hero.number case final number?)
                _DecorativeNumber(
                  value: number.value,
                  color: widget.palette.edge,
                  large: side,
                ),
              if (widget.request case final MediaImageRequest request)
                PositionedDirectional(
                  end: 0,
                  start: layout == _HeroLayout.stacked ? 0 : null,
                  bottom: 0,
                  width: layout == _HeroLayout.stacked ? null : art,
                  height: portraitHeight,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: expanded ? 1 : 0,
                      child: GvPortraitFrame(
                        resolve: (_) => request,
                        framing: GvPortraitFraming.waistUp,
                        alignX: layout == _HeroLayout.stacked ? 0 : 0.1,
                        imageKey: const ValueKey<String>(
                          'driver-plate-portrait',
                        ),
                        onImageAvailabilityChanged: (bool available) {
                          if (available != _hasPortrait) {
                            setState(() => _hasPortrait = available);
                          }
                        },
                      ),
                    ),
                  ),
                ),
              if (expanded)
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  bottom: 0,
                  height: dark ? 64 : 44,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            fadeTone.withValues(alpha: 0),
                            fadeTone.withValues(alpha: dark ? 0.5 : 0.34),
                            fadeTone.withValues(alpha: dark ? 0.9 : 0.78),
                          ],
                          stops: const <double>[0, 0.55, 1],
                        ),
                      ),
                    ),
                  ),
                ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: side ? portraitHeight + 24 : 0,
                ),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    _inset,
                    18,
                    _inset + textEnd,
                    stacked ? portraitHeight + 8 : (split ? 0 : 18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _identity(context, roles, width - 2 * _inset - textEnd),
                      SizedBox(height: side ? 0 : 22),
                      if (side)
                        SizedBox(height: width < 330 ? 96 : 128)
                      else if (split)
                        // Facts on the leading side of the portrait band.
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: portraitHeight - 22,
                          ),
                          child: Padding(
                            padding: EdgeInsetsDirectional.only(
                              end: art - _inset,
                              bottom: 18,
                            ),
                            child: Align(
                              alignment: AlignmentDirectional.bottomStart,
                              child: _facts(roles, compactRow: false),
                            ),
                          ),
                        ),
                      if (!split)
                        _facts(
                          roles,
                          // The board beside the affiliation only where the
                          // side composition's width allows it.
                          compactRow: !expanded && layout == _HeroLayout.side,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Given names, the display surname and the season, as one heading group.
  Widget _identity(BuildContext context, GvPrimerRoles roles, double width) {
    final Color ink = roles.text.primary;
    final (String _, String surname) = splitDisplayName(_hero.name);
    final double surnameSize = fitDisplaySize(
      context,
      surname,
      GvExpressionType.display,
      maxWidth: width,
      // A narrow column steps down rather than breaking a long surname.
      min: width < 150 ? 24 : 30,
      max: 44,
    );
    // At very large text the surname is condensed, never broken mid-word.
    final double surnameWidth = fitDisplayWidth(
      context,
      surname,
      GvExpressionType.display,
      size: surnameSize,
      maxWidth: width,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          container: true,
          sortKey: const OrdinalSortKey(0),
          header: true,
          label: _hero.name,
          excludeSemantics: true,
          child: EditorialName(
            _hero.name,
            key: const ValueKey<String>('driver-plate-name'),
            givenStyle: GvExpressionType.given(19).copyWith(color: ink),
            surnameStyle: GvExpressionType.display(
              surnameSize,
              width: surnameWidth,
            ).copyWith(color: ink),
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          container: true,
          sortKey: const OrdinalSortKey(1),
          child: Text(
            _hero.season,
            style: GvExpressionType.meta(
              13,
            ).copyWith(color: expressionMeta(roles)),
          ),
        ),
      ],
    );
  }

  /// Team, nationality and the number board. In the compact composition the
  /// board sits at the end of the row; otherwise it follows the affiliation.
  Widget _facts(GvPrimerRoles roles, {required bool compactRow}) {
    final Widget? affiliation = _affiliation(roles);
    final Widget? board = _board(roles);
    if (affiliation == null) return board ?? const SizedBox.shrink();
    if (board == null) return affiliation;
    if (compactRow) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(child: affiliation),
          const SizedBox(width: 16),
          board,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[affiliation, const SizedBox(height: 12), board],
    );
  }

  Widget? _affiliation(GvPrimerRoles roles) {
    if (_hero.team == null && _hero.nationality == null) return null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (_hero.team case final String value)
          Row(
            children: <Widget>[
              GvPrimerTeamMark(
                shape: GvPrimerTeamShape.tick,
                color: _hero.teamColor ?? roles.line.strong,
                surface: widget.palette.base,
                length: 18,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Semantics(
                  container: true,
                  sortKey: const OrdinalSortKey(2),
                  child: Text(
                    value,
                    key: const ValueKey<String>('driver-hero-team'),
                    style: GvExpressionType.name(
                      16,
                    ).copyWith(color: roles.text.primary),
                  ),
                ),
              ),
            ],
          ),
        if (_hero.nationality case final String value) ...<Widget>[
          if (_hero.team != null) const SizedBox(height: 4),
          Semantics(
            container: true,
            sortKey: const OrdinalSortKey(3),
            label: _hero.nationalityLabel == null
                ? value
                : '${_hero.nationalityLabel}: $value',
            excludeSemantics: true,
            child: Text(
              value,
              key: const ValueKey<String>('driver-plate-nationality'),
              style: GvExpressionType.meta(
                13.5,
              ).copyWith(color: expressionMeta(roles)),
            ),
          ),
        ],
      ],
    );
  }

  /// The number as information: its source label, the value on a livery-cut
  /// tag and the three-letter code. Read as one phrase.
  Widget? _board(GvPrimerRoles roles) {
    final ({String label, String value})? identifier = _hero.number;
    final String? code = _hero.code;
    if (identifier == null && code == null) return null;
    final Color ink = roles.text.primary;
    final Color meta = expressionMeta(roles);
    return Semantics(
      key: const ValueKey<String>('driver-plate-board'),
      container: true,
      sortKey: const OrdinalSortKey(4),
      label: <String>[
        if (identifier != null) '${identifier.label} ${identifier.value}',
        ?code,
      ].join(' · '),
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (identifier != null)
            Text(
              identifier.label,
              style: GvExpressionType.label(11.5).copyWith(color: meta),
            ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (identifier != null)
                DecoratedBox(
                  decoration: ShapeDecoration(
                    color: Color.lerp(
                      widget.palette.base,
                      widget.palette.edge,
                      0.28,
                    ),
                    shape: const GvLiveryCut(radius: 3),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    child: Text(
                      identifier.value,
                      key: const ValueKey<String>('driver-plate-figure'),
                      style: GvExpressionType.figure(
                        20,
                        weight: 680,
                      ).copyWith(color: ink),
                    ),
                  ),
                ),
              if (code case final String value) ...<Widget>[
                if (identifier != null) const SizedBox(width: 10),
                Text(
                  value,
                  key: const ValueKey<String>('driver-plate-code'),
                  style: GvExpressionType.label(
                    13,
                  ).copyWith(color: meta, letterSpacing: 1.1),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

enum _HeroLayout { side, split, stacked }

/// The large race number behind the composition. Decorative: the number is
/// stated as information on the board.
class _DecorativeNumber extends StatelessWidget {
  const _DecorativeNumber({
    required this.value,
    required this.color,
    required this.large,
  });

  final String value;
  final Color color;
  final bool large;

  @override
  Widget build(BuildContext context) => PositionedDirectional(
    top: large ? -8 : -6,
    end: large ? 10 : 14,
    child: ExcludeSemantics(
      child: Text(
        value,
        textScaler: TextScaler.noScaling,
        style: GvExpressionType.figure(
          large ? 176 : 118,
          weight: 200,
          width: 112,
        ).copyWith(color: color.withValues(alpha: large ? 0.30 : 0.36)),
      ),
    ),
  );
}
