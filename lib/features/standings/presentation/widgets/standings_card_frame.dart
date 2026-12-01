import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../standings_row_view.dart';

enum StandingsCardBackground { softDiagonal, focalGlow }

/// The review harness can render either treatment with the same standings.
final standingsCardBackgroundProvider = Provider<StandingsCardBackground>(
  (Ref ref) => StandingsCardBackground.focalGlow,
);

/// The surface and whole-card link shared by the illustrated standings cards.
class StandingsCardFrame extends ConsumerStatefulWidget {
  const StandingsCardFrame({
    super.key,
    required this.row,
    required this.palette,
    required this.onOpen,
    required this.buildContent,
    this.focalPoint = const Alignment(0.35, 0.40),
    this.compact = false,
  });

  final StandingsRowView row;
  final StandingsCardPalette palette;
  final VoidCallback onOpen;
  final Widget Function(ValueChanged<bool> onArtworkAvailabilityChanged)
  buildContent;

  /// The center of the illustration area, in leading-to-trailing coordinates.
  final Alignment focalPoint;
  final bool compact;

  @override
  ConsumerState<StandingsCardFrame> createState() => _StandingsCardFrameState();
}

class _StandingsCardFrameState extends ConsumerState<StandingsCardFrame> {
  bool _artworkAvailable = false;

  void _onArtworkAvailabilityChanged(bool available) {
    if (_artworkAvailable != available) {
      setState(() => _artworkAvailable = available);
    }
  }

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    return GvPrimerFocusTarget(
      semanticLabel: widget.row.semanticLabel,
      role: GvPrimerTargetRole.link,
      onActivate: widget.onOpen,
      geometry: GvPrimerFocusGeometry.leaderRow,
      ringColor: roles.text.primary,
      child: ExcludeSemantics(
        child: StandingsLiverySurface(
          palette: widget.palette,
          background: ref.watch(standingsCardBackgroundProvider),
          focalPoint: widget.focalPoint,
          focalGlowStrength: _artworkAvailable ? 1 : 0.8,
          child: Stack(
            children: <Widget>[
              widget.buildContent(_onArtworkAvailabilityChanged),
              PositionedDirectional(
                top: widget.compact ? 0 : 13,
                bottom: widget.compact ? 0 : null,
                end: widget.compact ? 8 : 13,
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: _detailsArrow(roles, Directionality.of(context)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailsArrow(GvPrimerRoles roles, TextDirection direction) {
    final bool dark = roles.brightness == Brightness.dark;
    final Color rim = Color.lerp(
      widget.palette.edge,
      dark ? const Color(0xFF8EA7C4) : roles.text.secondary,
      0.7,
    )!;
    return Container(
      width: widget.compact ? 25 : 33,
      height: widget.compact ? 25 : 33,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            dark ? const Color(0xE8213146) : const Color(0xEDFFFFFF),
            dark ? const Color(0xF2101927) : roles.surface.band,
          ],
        ),
        border: Border.all(color: rim.withValues(alpha: dark ? 0.44 : 0.38)),
        borderRadius: BorderRadius.circular(widget.compact ? 8 : 10),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.30 : 0.11),
            blurRadius: 7,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Transform.flip(
        flipX: direction == TextDirection.rtl,
        child: GvPrimerIcon(
          GvPrimerGlyph.chevronRight,
          size: widget.compact ? 14 : 17,
          color: dark ? const Color(0xFFD5E8F9) : roles.text.primary,
        ),
      ),
    );
  }
}

/// The illustrated livery surface, independent of card content and actions.
class StandingsLiverySurface extends StatelessWidget {
  const StandingsLiverySurface({
    super.key,
    required this.palette,
    required this.focalPoint,
    required this.focalGlowStrength,
    required this.child,
    this.background = StandingsCardBackground.focalGlow,
  });

  final StandingsCardPalette palette;
  final Alignment focalPoint;
  final double focalGlowStrength;
  final Widget child;
  final StandingsCardBackground background;

  static const BorderRadius _radius = BorderRadius.all(
    Radius.circular(GvPrimerLayout.radiusMd),
  );

  @override
  Widget build(BuildContext context) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      border: Border.all(color: palette.frame),
      borderRadius: _radius,
    ),
    child: ClipRRect(
      borderRadius: _radius,
      child: CustomPaint(
        painter: _LiveryPainter(
          palette: palette,
          background: background,
          focalPoint: focalPoint,
          direction: Directionality.of(context),
          focalGlowStrength: focalGlowStrength,
        ),
        child: child,
      ),
    ),
  );
}

class StandingsCardPalette {
  StandingsCardPalette(GvPrimerRoles roles, Color? team) {
    final bool dark = roles.brightness == Brightness.dark;
    final Color surface = dark ? const Color(0xFF151B28) : roles.surface.band;
    final Color tone =
        team ?? (dark ? const Color(0xFF526581) : roles.surface.raised);
    base = Color.lerp(surface, tone, dark ? 0.12 : 0.07)!;
    final double bladeStrength = dark ? _bladeStrength(surface, tone) : 0.28;
    plane = Color.lerp(surface, tone, bladeStrength * 0.69)!;
    blade = Color.lerp(surface, tone, bladeStrength)!;
    edge = Color.lerp(surface, tone, dark ? 0.86 : 0.52)!;
    frame = Color.lerp(surface, tone, dark ? 0.40 : 0.30)!;
  }

  late final Color base;
  late final Color plane;
  late final Color blade;
  late final Color edge;
  late final Color frame;

  static double _bladeStrength(Color base, Color tone) {
    double lower = 0;
    double upper = 0.62;
    if (Color.lerp(base, tone, upper)!.computeLuminance() <= 0.14) {
      return upper;
    }
    // Cap unusually light team colours while keeping distinct gradient stops.
    for (int i = 0; i < 7; i++) {
      final double strength = (lower + upper) / 2;
      if (Color.lerp(base, tone, strength)!.computeLuminance() <= 0.14) {
        lower = strength;
      } else {
        upper = strength;
      }
    }
    return lower;
  }
}

class _LiveryPainter extends CustomPainter {
  const _LiveryPainter({
    required this.palette,
    required this.background,
    required this.focalPoint,
    required this.direction,
    required this.focalGlowStrength,
  });

  final StandingsCardPalette palette;
  final StandingsCardBackground background;
  final Alignment focalPoint;
  final TextDirection direction;
  final double focalGlowStrength;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Rect bounds = Offset.zero & size;
    canvas.save();
    if (direction == TextDirection.rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    switch (background) {
      case StandingsCardBackground.softDiagonal:
        _paintSoftDiagonal(canvas, bounds);
      case StandingsCardBackground.focalGlow:
        _paintFocalGlow(canvas, bounds);
    }

    final bool diagonal = background == StandingsCardBackground.softDiagonal;
    final double run = GvLiveryCut.runFor(size.height) / 2;
    final double x = size.width * (diagonal ? 0.84 : 0.89);
    final Color cue = palette.edge.withValues(alpha: diagonal ? 0.52 : 0.40);
    canvas.drawLine(
      Offset(x + run, 0),
      Offset(x - run, size.height),
      Paint()
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            cue.withValues(alpha: 0),
            cue,
            cue.withValues(alpha: 0),
          ],
          stops: const <double>[0, 0.46, 1],
        ).createShader(bounds),
    );
    canvas.restore();
  }

  void _paintSoftDiagonal(Canvas canvas, Rect bounds) {
    // The axis is perpendicular to the existing 12° livery cut.
    final double tilt = GvLiveryCut.runFor(bounds.width) / bounds.height;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(-1, -tilt),
          end: Alignment(1, tilt),
          colors: <Color>[
            palette.base,
            palette.base,
            palette.plane,
            palette.blade,
          ],
          stops: const <double>[0, 0.31, 0.75, 1],
        ).createShader(bounds),
    );
  }

  void _paintFocalGlow(Canvas canvas, Rect bounds) {
    // Normalized coordinates give the atmosphere an ellipse at either card
    // height, with its brightest area behind the illustration slot.
    canvas.save();
    canvas.scale(bounds.width, bounds.height);
    const Rect unit = Rect.fromLTWH(0, 0, 1, 1);
    canvas.drawRect(
      unit,
      Paint()
        ..shader = RadialGradient(
          center: focalPoint,
          radius: 0.65,
          colors: <Color>[
            Color.lerp(palette.base, palette.blade, focalGlowStrength)!,
            Color.lerp(palette.base, palette.plane, focalGlowStrength)!,
            palette.base,
          ],
          stops: const <double>[0, 0.38, 1],
        ).createShader(unit),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LiveryPainter oldDelegate) =>
      oldDelegate.background != background ||
      oldDelegate.focalPoint != focalPoint ||
      oldDelegate.direction != direction ||
      oldDelegate.focalGlowStrength != focalGlowStrength ||
      oldDelegate.palette.base != palette.base ||
      oldDelegate.palette.plane != palette.plane ||
      oldDelegate.palette.blade != palette.blade ||
      oldDelegate.palette.edge != palette.edge;
}
