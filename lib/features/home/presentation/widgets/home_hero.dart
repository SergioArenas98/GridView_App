import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shared/domain/entities/circuit.dart';
import '../../../shared/domain/entities/enums.dart';
import '../../../shared/domain/entities/grand_prix.dart';
import '../../../shared/presentation/domain_status.dart';
import '../../../shared/presentation/visual_expression.dart';
import '../../../standings/presentation/widgets/standings_card_frame.dart'
    show StandingsLiverySurface;
import '../../application/home_state.dart';
import '../../domain/home_temporal_state.dart';
import '../home_formatting.dart';
import '../home_status_kinds.dart';
import 'home_card_style.dart';
import 'home_primer_parts.dart';

/// The event in focus, with calendar facts and the route to its full weekend.
class HomeHero extends StatelessWidget {
  const HomeHero({
    super.key,
    required this.module,
    required this.format,
    required this.onOpen,
    this.artwork,
  });

  final HomeEventModule module;
  final HomeFormatter format;
  final VoidCallback onOpen;

  /// The largest layout width (the request is sized for it).
  static const double diagramMaxWidth = 224;

  /// Optional, verified layout for this edition of the event.
  final MediaImageRequest? artwork;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GvPrimerRoles roles = context.gvPrimer;
    final GrandPrix event = module.focus.grandPrix;
    final Circuit? circuit = module.focus.circuit;
    final String? dates = format.compactDateRange(
      event.startDate,
      event.endDate,
    );
    final bool showStatus =
        event.status != EventStatus.upcoming &&
        event.status != EventStatus.scheduled;
    final Color accent = homeLinkColor(roles);
    final TextStyle meta = homeTextStyle(
      size: 13,
      height: 1.25,
      color: roles.text.secondary,
    );
    final Widget facts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (dates != null)
          HomeDisplayText(
            dates,
            size: 22,
            cap: 32,
            width: 92,
            height: 1.1,
            weight: 820,
            color: roles.text.primary,
          ),
        HomeCardAction(l10n.homeOpenGrandPrix),
      ],
    );
    final bool liveSession = module.sessionFocus?.isLive ?? false;
    final bool raceWeekend = module.phase == HomeTemporalPhase.raceWeekend;
    Widget? diagram(double width) => artwork != null && circuit != null
        ? SizedBox(
            width: width,
            child: _CircuitDiagram(
              request: artwork!,
              width: width,
              label: l10n.circuitLayoutImage(circuit.name),
            ),
          )
        : null;

    return HomeStretchedLink(
      key: const ValueKey<String>('home-hero-open'),
      onOpen: onOpen,
      ringGeometry: GvPrimerFocusGeometry.leaderRow,
      // The event and circuit language shared with Grand Prix and Circuit
      // Detail: a steel-blue livery surface with the glow behind the layout.
      child: StandingsLiverySurface(
        palette: expressionPalette(roles, circuitTone, GvExpression.editorial),
        focalPoint: artwork == null
            ? const Alignment(0.86, -0.4)
            : const Alignment(0.62, 0.55),
        focalGlowStrength: artwork == null ? 0.45 : 0.8,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 11, 12, 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 5,
                children: <Widget>[
                  Text(
                    format.heroTitle(module.phase),
                    style: meta.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: homePanelColor(roles),
                      border: Border.all(color: accent.withValues(alpha: 0.32)),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      child: HomeReadable(
                        child: Text(
                          l10n.roundLabel(event.round.toString()),
                          style: meta.copyWith(color: roles.text.primary),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Semantics(
                header: true,
                child: HomeDisplayText(
                  event.name,
                  size: 31,
                  cap: 43,
                  weight: 850,
                  width: 82,
                  height: 1.04,
                  tracking: -0.025,
                  color: roles.text.primary,
                ),
              ),
              if (circuit != null) ...<Widget>[
                const SizedBox(height: 3),
                HomeReadable(child: Text(circuit.name, style: meta)),
              ],
              if (raceWeekend || showStatus || liveSession)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      if (raceWeekend)
                        GvPrimerStatusChip(
                          label: l10n.homeRaceWeekend,
                          kind: GvPrimerChipKind.context,
                          size: GvPrimerChipSize.small,
                        ),
                      if (showStatus)
                        GvPrimerStatusChip(
                          label: requiredEventStatusLabel(l10n, event.status),
                          kind: homeEventStatusKind(event.status),
                          size: GvPrimerChipSize.small,
                        ),
                      if (liveSession)
                        Text(
                          l10n.homeLiveNow,
                          style: meta.copyWith(color: accent),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 5),
              LayoutBuilder(
                builder: (context, constraints) {
                  final double width = constraints.maxWidth;
                  final double map = width * 0.56 > diagramMaxWidth
                      ? diagramMaxWidth
                      : width * 0.56;
                  // The layout takes half the card beside the dates
                  // while they keep a readable column; otherwise it
                  // follows them, at the same size.
                  final bool wide =
                      width - map - 8 >=
                      MediaQuery.textScalerOf(context).scale(120);
                  final Widget? image = diagram(map);
                  if (image == null) return facts;
                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Expanded(child: facts),
                        const SizedBox(width: 8),
                        image,
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      facts,
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: image,
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircuitDiagram extends StatefulWidget {
  const _CircuitDiagram({
    required this.request,
    required this.width,
    required this.label,
  });

  final MediaImageRequest request;
  final double width;
  final String label;

  /// Width / height of the season layouts in the catalog (16:9).
  static const double fallbackRatio = 16 / 9;

  @override
  State<_CircuitDiagram> createState() => _CircuitDiagramState();
}

class _CircuitDiagramState extends State<_CircuitDiagram> {
  bool _visible = false;

  @override
  void didUpdateWidget(_CircuitDiagram oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.request.cacheKey != widget.request.cacheKey) {
      _visible = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final double ratio =
        widget.request.aspectRatio ?? _CircuitDiagram.fallbackRatio;
    return Semantics(
      container: _visible,
      label: _visible ? widget.label : null,
      image: _visible ? true : null,
      child: SizedBox(
        height: widget.width / ratio,
        child: GvRemoteImage(
          request: widget.request,
          aspectRatio: ratio,
          logicalWidth: widget.width,
          fit: BoxFit.contain,
          showPlaceholder: false,
          borderRadius: BorderRadius.zero,
          decorative: true,
          onImageAvailabilityChanged: (bool visible) {
            if (visible != _visible) setState(() => _visible = visible);
          },
        ),
      ),
    );
  }
}
