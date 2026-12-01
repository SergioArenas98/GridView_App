import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shared/presentation/visual_expression.dart';
import '../../../standings/presentation/widgets/standings_card_frame.dart'
    show StandingsCardPalette, StandingsLiverySurface;
import '../../application/home_state.dart';
import '../../domain/home_leader.dart';
import '../home_formatting.dart';
import 'home_card_style.dart';
import 'home_primer_parts.dart';

class HomeChampionshipBand extends StatelessWidget {
  const HomeChampionshipBand({
    super.key,
    required this.driver,
    required this.team,
  });

  final HomeLeaderCard driver;
  final HomeLeaderCard team;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      GvPrimerSectionTitle(
        AppLocalizations.of(context).homeChampionshipLeaders,
      ),
      const SizedBox(height: 10),
      driver,
      const SizedBox(height: 12),
      team,
    ],
  );
}

enum HomeLeaderIllustration { portrait, car }

/// The profile action belongs to a unique leader. Standings remain reachable
/// even when the table is tied, unresolved, or unavailable.
class HomeLeaderCard extends StatelessWidget {
  const HomeLeaderCard({
    super.key,
    required this.cardKey,
    required this.championshipLabel,
    required this.standingsLabel,
    required this.module,
    required this.format,
    required this.illustration,
    required this.onOpenStandings,
    required this.onOpenEntity,
    required this.openEntitySemanticLabel,
    this.artwork,
    this.portrait,
  });

  final String cardKey;
  final String championshipLabel;
  final String standingsLabel;
  final HomeLeaderModule module;
  final HomeFormatter format;
  final HomeLeaderIllustration illustration;
  final VoidCallback onOpenStandings;
  final ValueChanged<String> onOpenEntity;
  final String Function(String name) openEntitySemanticLabel;
  final MediaImageRequest? artwork;

  /// The leader's portrait at the width its frame needs (portrait cards);
  /// takes precedence over [artwork] for the framed image.
  final GvPortraitResolver? portrait;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GvPrimerRoles roles = context.gvPrimer;
    final Widget heading = Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      child: Semantics(
        header: true,
        child: Text(
          championshipLabel,
          style: homeTextStyle(
            size: 13,
            weight: 680,
            height: 1.22,
            color: roles.text.secondary,
          ),
        ),
      ),
    );
    final Widget standings = HomeTextLink(
      key: ValueKey<String>('$cardKey-standings'),
      label: standingsLabel,
      accent: true,
      expand: true,
      onActivate: onOpenStandings,
    );

    final HomeLeader leader = module.leader;
    if (leader is HomeSingleLeader) {
      return _IllustratedLeader(
        key: ValueKey((leader.entityId, artwork?.cacheKey, portrait == null)),
        heading: heading,
        standings: standings,
        illustration: illustration,
        artwork: artwork,
        portrait: portrait,
        leader: leader,
        points: format.points(leader.points),
        buildProfileTarget: (child) => _target(
          label: <String>[
            leader.name,
            ?leader.teamName,
            l10n.standingsPositionSemantics('1'),
            l10n.standingsPointsSemantics(format.pointsNumber(leader.points)),
            if (leader.provisional == true) l10n.standingsProvisionalBadge,
            openEntitySemanticLabel(leader.name),
          ].join(', '),
          onActivate: () => onOpenEntity(leader.entityId),
          child: child,
        ),
      );
    }

    final Widget summary;
    if (leader is HomeTiedLeaders) {
      summary = _fallback(
        roles,
        l10n.homeTiedLeaders,
        names: leader.names,
        points: leader.points,
      );
    } else if (module.availability.isResolving) {
      summary = SizedBox(
        key: ValueKey<String>('$cardKey-resolving'),
        height: 36,
      );
    } else {
      summary = _fallback(
        roles,
        module.availability.isUnavailable
            ? l10n.homeLeaderUnavailable
            : l10n.homeNoLeaderYet,
      );
    }

    return DecoratedBox(
      decoration: homePanelDecoration(roles),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          heading,
          summary,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: standings,
          ),
        ],
      ),
    );
  }

  Widget _fallback(
    GvPrimerRoles roles,
    String title, {
    List<String> names = const <String>[],
    double? points,
  }) {
    final String? namesLabel = names.isEmpty ? null : names.join(' · ');
    final String? pointsLabel = points == null ? null : format.points(points);
    return _target(
      label: <String>[
        title,
        ?namesLabel,
        if (points != null)
          format.l10n.standingsPointsSemantics(format.pointsNumber(points)),
      ].join(', '),
      onActivate: onOpenStandings,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: homeTextStyle(
                      size: 17,
                      weight: 780,
                      height: 1.15,
                      color: roles.text.primary,
                    ),
                  ),
                  if (namesLabel != null)
                    Text(
                      namesLabel,
                      style: homeTextStyle(
                        size: 13,
                        color: roles.text.secondary,
                      ),
                    ),
                  if (pointsLabel != null)
                    Text(
                      pointsLabel,
                      style: homeTextStyle(
                        size: 13,
                        weight: 700,
                        color: roles.text.primary,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const HomeChevron(),
          ],
        ),
      ),
    );
  }

  Widget _target({
    required String label,
    required VoidCallback onActivate,
    required Widget child,
  }) => GvPrimerFocusTarget(
    key: ValueKey<String>(cardKey),
    onActivate: onActivate,
    role: GvPrimerTargetRole.link,
    semanticLabel: label,
    geometry: GvPrimerFocusGeometry.leaderRow,
    child: ExcludeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: GvPrimerLayout.minTarget),
        child: Align(alignment: AlignmentDirectional.centerStart, child: child),
      ),
    ),
  );
}

class _IllustratedLeader extends StatefulWidget {
  const _IllustratedLeader({
    super.key,
    required this.heading,
    required this.standings,
    required this.illustration,
    required this.artwork,
    required this.portrait,
    required this.leader,
    required this.points,
    required this.buildProfileTarget,
  });

  final Widget heading;
  final Widget standings;
  final HomeLeaderIllustration illustration;
  final MediaImageRequest? artwork;
  final GvPortraitResolver? portrait;
  final HomeSingleLeader leader;
  final String points;
  final Widget Function(Widget) buildProfileTarget;

  @override
  State<_IllustratedLeader> createState() => _IllustratedLeaderState();
}

/// A unique leader (discovery level): name, team, P1 and points beside a
/// waist-up portrait or the season car, on a calmer team glow. The body is
/// the entity link (with its chevron); the strip below is the standings link.
class _IllustratedLeaderState extends State<_IllustratedLeader> {
  static const double _portraitBody = 104;
  static const double _carAspectRatio = 4.5;
  bool _hasArtwork = false;

  bool get _portrait => widget.illustration == HomeLeaderIllustration.portrait;

  void _available(bool visible) {
    if (_hasArtwork != visible) setState(() => _hasArtwork = visible);
  }

  /// The widest line of the copy column at the ambient text scale, so the
  /// image takes every remaining pixel instead of a fixed fraction.
  double _copyWidth(BuildContext context) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextDirection direction = Directionality.of(context);
    double measure(String text, TextStyle style) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final double width = painter.width;
      painter.dispose();
      return width;
    }

    final (String given, String surname) = _portrait
        ? splitDisplayName(widget.leader.name)
        : ('', widget.leader.name);
    final double points =
        18 +
        8 +
        measure('P1', GvExpressionType.figure(14, weight: 640)) +
        8 +
        measure(widget.points, GvExpressionType.figure(18, weight: 660));
    return <double>[
      measure(surname, GvExpressionType.display(_portrait ? 26 : 24)),
      if (given.isNotEmpty) measure(given, GvExpressionType.given(14.5)),
      if (_portrait && widget.leader.teamName != null)
        measure(widget.leader.teamName!, GvExpressionType.meta(12.5)),
      points,
    ].reduce(math.max);
  }

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = context.gvPrimer;
    final StandingsCardPalette palette = expressionPalette(
      roles,
      GvTeamAccent.parse(widget.leader.teamColor),
      GvExpression.discovery,
    );
    final double copyWidth = _copyWidth(context);
    return StandingsLiverySurface(
      palette: palette,
      focalPoint: Alignment(_portrait ? 0.74 : 0.62, _portrait ? -0.2 : 0.35),
      focalGlowStrength: _hasArtwork ? 0.95 : 0.55,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double width = constraints.maxWidth;
              return _portrait
                  ? _portraitBodyFor(context, roles, palette, width, copyWidth)
                  : _carBodyFor(context, roles, palette, width, copyWidth);
            },
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: homePanelColor(roles).withValues(alpha: 0.72),
              border: Border(top: BorderSide(color: palette.frame)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: widget.standings,
            ),
          ),
        ],
      ),
    );
  }

  /// The portrait spans the heading and the body on the trailing side; the
  /// copy keeps the leading column. When even the measured copy cannot fit
  /// beside a minimum portrait, the portrait sits under the copy at the end.
  Widget _portraitBodyFor(
    BuildContext context,
    GvPrimerRoles roles,
    StandingsCardPalette palette,
    double width,
    double copyWidth,
  ) {
    const double chevron = 25 + 10 + 8;
    final double art = (width * (width < 320 ? 0.38 : 0.40)).clamp(
      104.0,
      168.0,
    );
    final bool side = width - art - 14 - 6 >= copyWidth + chevron * 0.5;
    final Widget copy = _copy(context, roles, palette);
    final Widget image = _artwork(art);
    if (!side) {
      // The copy takes the full width; the portrait follows at the end.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          widget.heading,
          widget.buildProfileTarget(
            SizedBox(
              width: width,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 10, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(child: copy),
                        const HomeChevron(),
                      ],
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: SizedBox(width: art, height: 112, child: image),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }
    return Stack(
      children: <Widget>[
        PositionedDirectional(
          end: 10,
          top: 6,
          bottom: 0,
          width: art,
          child: image,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // The figure stands in the middle of its slot, so the heading may
            // run over the slot's empty leading part.
            Padding(
              padding: EdgeInsetsDirectional.only(end: art * 0.62),
              child: widget.heading,
            ),
            widget.buildProfileTarget(
              ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: width,
                  minHeight: _portraitBody,
                ),
                child: Stack(
                  children: <Widget>[
                    const PositionedDirectional(
                      top: 2,
                      end: 10,
                      child: HomeChevron(),
                    ),
                    Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        14,
                        4,
                        art + 16,
                        14,
                      ),
                      child: copy,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// The car takes the width the measured copy leaves (up to a generous cap)
  /// and sits low on the trailing side, level with the points. When too
  /// little remains, the car gets its own full-width band under the copy.
  Widget _carBodyFor(
    BuildContext context,
    GvPrimerRoles roles,
    StandingsCardPalette palette,
    double width,
    double copyWidth,
  ) {
    final double aspect = widget.artwork?.aspectRatio ?? _carAspectRatio;
    final double room = width - 14 - copyWidth - 16 - 10;
    final bool side = room >= 150;
    final double car = side
        ? math.min(room, math.min(250, width * 0.64))
        : math.min(width - 28, 300);
    final double carHeight = car / aspect;
    final Widget copy = _copy(context, roles, palette);
    final Widget image = SizedBox(
      width: car,
      height: carHeight,
      child: _artwork(car),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        widget.heading,
        widget.buildProfileTarget(
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: width),
            child: Stack(
              children: <Widget>[
                const PositionedDirectional(
                  top: 2,
                  end: 10,
                  child: HomeChevron(),
                ),
                if (side)
                  PositionedDirectional(end: 10, bottom: 12, child: image),
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    14,
                    4,
                    10,
                    side ? 14 : 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Padding(
                        padding: EdgeInsetsDirectional.only(
                          end: side ? car + 10 : 42,
                        ),
                        child: copy,
                      ),
                      if (side)
                        // Keeps the body tall enough for the car beside the
                        // points line.
                        SizedBox(height: math.max(0, carHeight - 34))
                      else ...<Widget>[
                        const SizedBox(height: 6),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: image,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _copy(
    BuildContext context,
    GvPrimerRoles roles,
    StandingsCardPalette palette,
  ) {
    final Color ink = roles.text.primary;
    final Color meta = expressionMeta(roles);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (_portrait)
          EditorialName(
            widget.leader.name,
            givenStyle: GvExpressionType.given(14.5).copyWith(color: ink),
            surnameStyle: GvExpressionType.display(26).copyWith(color: ink),
          )
        else
          Text(
            widget.leader.name,
            style: GvExpressionType.display(24).copyWith(color: ink),
          ),
        if (_portrait && widget.leader.teamName != null)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              widget.leader.teamName!,
              style: GvExpressionType.meta(12.5).copyWith(color: meta),
            ),
          ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            GvPrimerTeamMark(
              shape: GvPrimerTeamShape.tick,
              color:
                  GvTeamAccent.parse(widget.leader.teamColor) ??
                  roles.line.strong,
              surface: palette.base,
              length: 18,
            ),
            // A unique Home leader is resolved only from confirmed P1.
            Text(
              'P1',
              style: GvExpressionType.figure(
                14,
                weight: 640,
              ).copyWith(color: ink),
            ),
            Text(
              widget.points,
              style: GvExpressionType.figure(
                18,
                weight: 660,
              ).copyWith(color: ink),
            ),
          ],
        ),
        if (widget.leader.provisional == true)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: GvPrimerStatusChip(
              label: AppLocalizations.of(context).standingsProvisionalBadge,
              kind: GvPrimerChipKind.known,
              size: GvPrimerChipSize.small,
            ),
          ),
      ],
    );
  }

  Widget _artwork(double width) {
    if (_portrait) {
      final MediaImageRequest? request = widget.artwork;
      final GvPortraitResolver? resolve =
          widget.portrait ?? (request == null ? null : (double _) => request);
      if (resolve == null) return const SizedBox.shrink();
      return IgnorePointer(
        child: GvPortraitFrame(
          resolve: resolve,
          framing: GvPortraitFraming.chest,
          headroom: 0.03,
          onImageAvailabilityChanged: _available,
        ),
      );
    }
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: GvRemoteImage(
          request: widget.artwork,
          aspectRatio: widget.artwork?.aspectRatio ?? _carAspectRatio,
          logicalWidth: width,
          fit: BoxFit.contain,
          decorative: true,
          showPlaceholder: false,
          borderRadius: BorderRadius.zero,
          onImageAvailabilityChanged: _available,
        ),
      ),
    );
  }
}
