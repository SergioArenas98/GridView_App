import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../standings/presentation/widgets/standings_card_frame.dart'
    show StandingsCardPalette;
import '../../domain/home_leader.dart';
import '../home_formatting.dart';
import 'home_card_style.dart';
import 'home_primer_parts.dart';

/// The confirmed constructor leader, with the car between the title and stats.
class HomeFeaturedConstructor extends StatefulWidget {
  const HomeFeaturedConstructor({
    super.key,
    required this.leader,
    required this.format,
    required this.artwork,
    required this.onOpen,
  });

  final HomeSingleLeader leader;
  final HomeFormatter format;
  final MediaImageRequest? artwork;
  final VoidCallback onOpen;

  @override
  State<HomeFeaturedConstructor> createState() =>
      _HomeFeaturedConstructorState();
}

class _HomeFeaturedConstructorState extends State<HomeFeaturedConstructor> {
  bool _hasArt = false;

  @override
  void didUpdateWidget(HomeFeaturedConstructor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.artwork?.cacheKey != widget.artwork?.cacheKey) {
      _hasArt = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GvPrimerRoles roles = context.gvPrimer;
    final StandingsCardPalette palette = StandingsCardPalette(
      roles,
      GvTeamAccent.parse(widget.leader.teamColor),
    );
    final Color rankFill = Color.lerp(palette.base, palette.edge, 0.35)!;
    final String points = widget.format.pointsNumber(widget.leader.points);
    final Widget stats = Wrap(
      spacing: 10,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Semantics(
          label: l10n.standingsPositionSemantics('1'),
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: rankFill,
              shape: const GvLiveryCut(radius: 3),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              child: Text(
                'P1',
                style: homeTextStyle(
                  size: 13,
                  weight: 850,
                  height: 1.2,
                  color: GvTeamAccent.foregroundOn(rankFill),
                ),
              ),
            ),
          ),
        ),
        Semantics(
          label: l10n.standingsPointsSemantics(points),
          excludeSemantics: true,
          child: Text(
            widget.format.points(widget.leader.points),
            style: GvPrimerTypography.archivo(
              size: 20,
              weight: 820,
              height: 1.15,
              tabularFigures: true,
            ).copyWith(color: roles.text.primary),
          ),
        ),
      ],
    );
    final Widget action = HomeCardAction(
      l10n.standingsTitle,
      semanticLabel: l10n.teamViewStandings,
    );

    return HomeStretchedLink(
      onOpen: widget.onOpen,
      ringGeometry: GvPrimerFocusGeometry.leaderRow,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: palette.frame),
          borderRadius: homeCardRadius,
        ),
        child: ClipRRect(
          borderRadius: homeCardRadius,
          child: CustomPaint(
            painter: _ConstructorGlow(
              base: palette.base,
              glow: Color.lerp(
                palette.base,
                palette.blade,
                _hasArt ? 0.82 : 0.47,
              )!,
              edge: palette.edge.withValues(alpha: _hasArt ? 0.36 : 0.23),
              rtl: Directionality.of(context) == TextDirection.rtl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 13, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.homeTeamsLeaderTitle,
                        style: homeTextStyle(
                          size: 13,
                          weight: 680,
                          height: 1.2,
                          color: roles.text.secondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Semantics(
                        header: true,
                        child: HomeDisplayText(
                          widget.leader.name,
                          size: 43,
                          cap: 57,
                          weight: 870,
                          width: 86,
                          height: 1,
                          tracking: -0.03,
                          color: roles.text.primary,
                        ),
                      ),
                      if (widget.leader.provisional == true)
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: GvPrimerStatusChip(
                            label: l10n.standingsProvisionalBadge,
                            kind: GvPrimerChipKind.known,
                            size: GvPrimerChipSize.small,
                          ),
                        ),
                    ],
                  ),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final double width = math.min(
                      340,
                      math.max(0, constraints.maxWidth - 16),
                    );
                    return Center(
                      child: SizedBox(
                        width: width,
                        height: width / 2.55,
                        child: GvRemoteImage(
                          request: widget.artwork,
                          aspectRatio: 2.55,
                          logicalWidth: width,
                          fit: BoxFit.contain,
                          decorative: true,
                          showPlaceholder: false,
                          onImageAvailabilityChanged: (bool available) {
                            if (_hasArt != available) {
                              setState(() => _hasArt = available);
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: homePanelColor(roles).withValues(alpha: 0.74),
                    border: Border(top: BorderSide(color: palette.frame)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: LayoutBuilder(
                      builder: (context, constraints) =>
                          constraints.maxWidth < 244 ||
                              MediaQuery.textScalerOf(context).scale(16) > 21
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: stats,
                                ),
                                action,
                              ],
                            )
                          : Row(
                              children: <Widget>[
                                Expanded(child: stats),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: Align(
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: action,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConstructorGlow extends CustomPainter {
  const _ConstructorGlow({
    required this.base,
    required this.glow,
    required this.edge,
    required this.rtl,
  });

  final Color base;
  final Color glow;
  final Color edge;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final Rect bounds = Offset.zero & size;
    canvas.save();
    canvas.scale(size.width, size.height);
    const Rect unit = Rect.fromLTWH(0, 0, 1, 1);
    canvas.drawRect(
      unit,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.36, 0.22),
          radius: 0.68,
          colors: <Color>[glow, base],
        ).createShader(unit),
    );
    canvas.restore();

    final double x = size.width * 0.79;
    final double run = GvLiveryCut.runFor(size.height) / 2;
    canvas.drawLine(
      Offset(x + run, 0),
      Offset(x - run, size.height),
      Paint()
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            edge.withValues(alpha: 0),
            edge,
            edge.withValues(alpha: 0),
          ],
        ).createShader(bounds),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ConstructorGlow oldDelegate) =>
      base != oldDelegate.base ||
      glow != oldDelegate.glow ||
      edge != oldDelegate.edge ||
      rtl != oldDelegate.rtl;
}
