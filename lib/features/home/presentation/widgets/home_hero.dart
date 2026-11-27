import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shared/domain/entities/circuit.dart';
import '../../../shared/domain/entities/enums.dart';
import '../../../shared/domain/entities/grand_prix.dart';
import '../../../shared/presentation/domain_status.dart';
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

  static const double _diagramWidth = 162;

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
    final bool dark = roles.brightness == Brightness.dark;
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
    final Widget? diagram = artwork != null && circuit != null
        ? SizedBox(
            width: _diagramWidth,
            child: _CircuitDiagram(
              request: artwork!,
              label: l10n.circuitLayoutImage(circuit.name),
            ),
          )
        : null;

    return HomeStretchedLink(
      key: const ValueKey<String>('home-hero-open'),
      onOpen: onOpen,
      ringGeometry: GvPrimerFocusGeometry.leaderRow,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(
            color: Color.lerp(roles.line.subtle, accent, 0.25)!,
          ),
          borderRadius: homeCardRadius,
        ),
        child: ClipRRect(
          borderRadius: homeCardRadius,
          child: ColoredBox(
            color: homePanelColor(roles),
            child: CustomPaint(
              painter: _EventPlane(
                fill: dark ? const Color(0xFF1C3249) : const Color(0xFFEAF2F9),
                edge: accent.withValues(alpha: 0.24),
                rtl: Directionality.of(context) == TextDirection.rtl,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 11, 16, 7),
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
                            border: Border.all(
                              color: accent.withValues(alpha: 0.32),
                            ),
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
                                label: requiredEventStatusLabel(
                                  l10n,
                                  event.status,
                                ),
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
                        final bool wide =
                            constraints.maxWidth >= 303 &&
                            MediaQuery.textScalerOf(context).scale(16) <= 19;
                        if (wide) {
                          return Row(
                            children: <Widget>[
                              Expanded(child: facts),
                              const SizedBox(width: 8),
                              diagram ??
                                  const SizedBox(
                                    width: _diagramWidth,
                                    height:
                                        _diagramWidth / _CircuitDiagram.ratio,
                                  ),
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            facts,
                            if (diagram != null)
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: diagram,
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CircuitDiagram extends StatefulWidget {
  const _CircuitDiagram({required this.request, required this.label});

  final MediaImageRequest request;
  final String label;

  static const double ratio = 640 / 376;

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
  Widget build(BuildContext context) => Semantics(
    container: _visible,
    label: _visible ? widget.label : null,
    image: _visible ? true : null,
    child: GvRemoteImage(
      request: widget.request,
      aspectRatio: _CircuitDiagram.ratio,
      logicalWidth: HomeHero._diagramWidth,
      fit: BoxFit.contain,
      showPlaceholder: false,
      borderRadius: BorderRadius.zero,
      decorative: true,
      onImageAvailabilityChanged: (bool visible) {
        if (visible != _visible) setState(() => _visible = visible);
      },
    ),
  );
}

/// A steel-blue plane with a 12-degree edge. It carries no venue geometry.
class _EventPlane extends CustomPainter {
  const _EventPlane({
    required this.fill,
    required this.edge,
    required this.rtl,
  });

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
    final double top = size.width * 0.68;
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
  bool shouldRepaint(_EventPlane oldDelegate) =>
      fill != oldDelegate.fill ||
      edge != oldDelegate.edge ||
      rtl != oldDelegate.rtl;
}
