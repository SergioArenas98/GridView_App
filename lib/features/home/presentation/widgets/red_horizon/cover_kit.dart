import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../../../core/media/media_image_loader.dart';
import '../../../../../core/theme/red_horizon/atmosphere.dart';
import '../../../../../core/theme/red_horizon/cover_wordmark.dart';
import '../../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../../../core/widgets/widgets.dart';

export '../../../../../core/theme/red_horizon/cover_wordmark.dart';
export 'cover_facts.dart';

/// The Lab's original Miami art, falling back to the shared atmosphere.
class CoverPhoto extends StatelessWidget {
  const CoverPhoto({
    super.key,
    required this.miami,
    required this.alignment,
    this.artwork,
  });

  final bool miami;
  final Alignment alignment;
  final MediaImageRequest? artwork;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (miami) {
      return Image.asset(
        'assets/branding/red-horizon-miami.webp',
        fit: BoxFit.cover,
        alignment: alignment,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
        excludeFromSemantics: true,
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        AtmosphereSurface(
          ground: p.film,
          mesh: p.atmosphere,
          program: Theme.of(context).extension<AtmosphereProgram>()?.program,
        ),
        CustomPaint(painter: _CoverPlanes(p.film, p.filmAccent)),
        if (artwork case final request?)
          Align(
            alignment: Alignment(.87, alignment.y),
            child: FractionallySizedBox(
              widthFactor: .55,
              child: GvRemoteImage(
                request: request,
                aspectRatio: 16 / 9,
                fit: BoxFit.contain,
              ),
            ),
          ),
      ],
    );
  }
}

class _CoverPlanes extends CustomPainter {
  const _CoverPlanes(this.film, this.accent);
  final Color film, accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(.78, -.30),
          radius: 1.2,
          colors: [
            Color.lerp(film, accent, .28)!.withValues(alpha: .64),
            film.withValues(alpha: .25),
          ],
        ).createShader(rect),
    );
    for (var i = 0; i < 4; i++) {
      final x = size.width * (.64 + i * .12);
      canvas.drawPath(
        Path()
          ..moveTo(x, 0)
          ..lineTo(x + size.width * .15, 0)
          ..lineTo(x - size.width * .43, size.height)
          ..lineTo(x - size.width * .58, size.height)
          ..close(),
        Paint()..color = accent.withValues(alpha: .032 + i * .011),
      );
    }
  }

  @override
  bool shouldRepaint(_CoverPlanes oldDelegate) =>
      film != oldDelegate.film || accent != oldDelegate.accent;
}

class AppearanceControl extends StatelessWidget {
  const AppearanceControl({super.key, required this.onTheme});

  final VoidCallback onTheme;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Stack(
      alignment: Alignment.center,
      children: [
        ClipRRect(
          borderRadius: SurfaceCorner.button.circular,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 13, sigmaY: 13),
            child: const SizedBox.square(dimension: 44),
          ),
        ),
        IconButton(
          tooltip: p.isDark
              ? 'Switch to light appearance'
              : 'Switch to dark appearance',
          onPressed: onTheme,
          icon: Icon(
            p.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            size: 20,
            color: coverWhite,
          ),
          style: IconButton.styleFrom(
            fixedSize: const Size(44, 44),
            shape: RoundedRectangleBorder(
              borderRadius: SurfaceCorner.button.circular,
            ),
            tapTargetSize: MaterialTapTargetSize.padded,
            backgroundColor: p.film.withValues(alpha: .26),
            side: BorderSide(color: coverWhite.withValues(alpha: .26)),
          ),
        ),
      ],
    );
  }
}

/// The route into the race weekend: words and an arrow set straight into the
/// cover, with no container, in a 48 dp touch target.
class WeekendLink extends StatelessWidget {
  const WeekendLink({super.key, required this.onOpen, this.size = 13});

  final VoidCallback onOpen;
  final double size;

  @override
  Widget build(BuildContext context) => TextButton(
    key: const ValueKey<String>('home-hero-open'),
    onPressed: onOpen,
    style: TextButton.styleFrom(
      foregroundColor: coverWhite,
      overlayColor: coverWhite,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.only(left: 10, right: 2),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Weekend', style: context.type.control(size, color: coverWhite)),
        const SizedBox(width: 8),
        Icon(
          Icons.arrow_forward_rounded,
          size: size + 5,
          color: context.palette.filmAccent,
        ),
      ],
    ),
  );
}

/// Measures single-line [text] in [style], scaled down to fit [maxWidth].
({double scale, Size size}) fitText(
  BuildContext context,
  String text,
  TextStyle style,
  double maxWidth,
) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final natural = painter.size;
  painter.dispose();
  final room = maxWidth < 1 ? 1.0 : maxWidth;
  final scale = natural.width > room ? room / natural.width : 1.0;
  return (scale: scale, size: natural * scale);
}

/// Keeps build identification on the wordmark line without adding a masthead.
class CoverBrand extends StatelessWidget {
  const CoverBrand({super.key, this.environment});

  final String? environment;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CoverWordmark(),
        if (environment case final label?) ...[
          const SizedBox(width: 8),
          Text(
            label,
            style: context.type.label(7, color: coverSoft, tracking: .7),
          ),
        ],
      ],
    ),
  );
}
