import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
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
        key: ValueKey((leader.entityId, artwork?.cacheKey)),
        heading: heading,
        standings: standings,
        illustration: illustration,
        artwork: artwork,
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
    required this.leader,
    required this.points,
    required this.buildProfileTarget,
  });

  final Widget heading;
  final Widget standings;
  final HomeLeaderIllustration illustration;
  final MediaImageRequest? artwork;
  final HomeSingleLeader leader;
  final String points;
  final Widget Function(Widget) buildProfileTarget;

  @override
  State<_IllustratedLeader> createState() => _IllustratedLeaderState();
}

class _IllustratedLeaderState extends State<_IllustratedLeader> {
  static const double _bodyHeight = 86;
  static const double _carAspectRatio = 304 / 128;
  bool _hasArtwork = false;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = context.gvPrimer;
    final StandingsCardPalette palette = StandingsCardPalette(
      roles,
      GvTeamAccent.parse(widget.leader.teamColor),
    );
    final bool portrait =
        widget.illustration == HomeLeaderIllustration.portrait;
    return StandingsLiverySurface(
      palette: palette,
      focalPoint: Alignment(portrait ? 0.43 : 0.33, 0.10),
      focalGlowStrength: _hasArtwork ? 1 : 0.52,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          widget.heading,
          widget.buildProfileTarget(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final bool stacked =
                      constraints.maxWidth < 300 ||
                      MediaQuery.textScalerOf(context).scale(20) > 25;
                  final double width = math.min(
                    portrait ? 112 : 160,
                    constraints.maxWidth * (portrait ? 0.40 : 0.51),
                  );
                  final Widget copy = Padding(
                    padding: const EdgeInsets.only(top: 5, bottom: 9),
                    child: _copy(context, roles, palette),
                  );
                  final Widget art = _artwork(width, portrait);
                  const Widget chevron = SizedBox(
                    height: _bodyHeight,
                    child: Center(child: HomeChevron()),
                  );
                  if (stacked) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        copy,
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: <Widget>[
                            art,
                            const SizedBox(width: 8),
                            chevron,
                          ],
                        ),
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Expanded(child: copy),
                      const SizedBox(width: 7),
                      art,
                      const SizedBox(width: 8),
                      chevron,
                    ],
                  );
                },
              ),
            ),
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

  Widget _copy(
    BuildContext context,
    GvPrimerRoles roles,
    StandingsCardPalette palette,
  ) {
    final Color rankFill = Color.lerp(palette.base, palette.edge, 0.34)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        HomeDisplayText(
          widget.leader.name,
          size: 23,
          cap: 34,
          weight: 860,
          width: 84,
          height: 1.05,
          tracking: -0.015,
          color: roles.text.primary,
        ),
        if (widget.leader.teamName case final String name)
          Text(
            name,
            style: homeTextStyle(
              size: 13,
              height: 1.25,
              color: roles.text.secondary,
            ),
          ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 7,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            DecoratedBox(
              decoration: ShapeDecoration(
                color: rankFill,
                shape: const GvLiveryCut(radius: 3),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                // A unique Home leader is resolved only from confirmed P1.
                child: Text(
                  'P1',
                  style: homeTextStyle(
                    size: 12,
                    weight: 820,
                    height: 1.2,
                    color: GvTeamAccent.foregroundOn(rankFill),
                  ),
                ),
              ),
            ),
            Text(
              widget.points,
              style: GvPrimerTypography.archivo(
                size: 16,
                weight: 810,
                height: 1.1,
                tabularFigures: true,
              ).copyWith(color: roles.text.primary),
            ),
          ],
        ),
        if (widget.leader.provisional == true)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: GvPrimerStatusChip(
              label: AppLocalizations.of(context).standingsProvisionalBadge,
              kind: GvPrimerChipKind.known,
              size: GvPrimerChipSize.small,
            ),
          ),
      ],
    );
  }

  Widget _artwork(double width, bool portrait) {
    final Widget image = GvRemoteImage(
      request: widget.artwork,
      aspectRatio: portrait ? 1 : _carAspectRatio,
      logicalWidth: width,
      fit: BoxFit.contain,
      decorative: true,
      showPlaceholder: false,
      borderRadius: BorderRadius.zero,
      onImageAvailabilityChanged: (visible) {
        if (_hasArtwork != visible) setState(() => _hasArtwork = visible);
      },
    );
    return SizedBox(
      width: width,
      height: _bodyHeight,
      child: IgnorePointer(
        child: portrait
            ? ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  minHeight: width,
                  maxHeight: width,
                  child: image,
                ),
              )
            : Align(alignment: Alignment.bottomCenter, child: image),
      ),
    );
  }
}
