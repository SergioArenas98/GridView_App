import 'package:flutter/material.dart';

import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../shared/presentation/red_horizon/profile_parts.dart';
import 'constructor_facts.dart';

class TeamCover extends StatelessWidget {
  const TeamCover(this.facts, {super.key});
  final ConstructorProfileFacts facts;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final team = facts.color ?? p.sea;
    final display = context.type.display(
      DisplayRole.identity,
      color: const Color(0xfffaf3e6),
    );
    final caption = context.type.body(
      13,
      color: const Color(0xfff0eee7),
      bold: true,
    );
    final nation = facts.nationality;
    final breakAt = facts.name.lastIndexOf(' ');
    final title = facts.name.length > 10 && breakAt > 0
        ? facts.name.replaceRange(breakAt, breakAt + 1, '\n')
        : facts.name;
    return ClipRRect(
      borderRadius: SurfaceCorner.feature.circular,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _TeamArtwork(team, p))),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 19, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  [
                    if (nation != null) '${facts.flag}  $nation',
                    '${facts.year}',
                  ].join(' / '),
                  style: context.type.label(
                    10,
                    color: const Color(0xffb9d1da),
                    tracking: 1.35,
                  ),
                ),
                const SizedBox(height: 52),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 99),
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Semantics(
                      header: true,
                      child: Text(title, style: display),
                    ),
                  ),
                ),
                const SizedBox(height: 11),
                Row(
                  children: [
                    ProfileTeamRule(team),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        facts.fullName ?? '${facts.year} constructor',
                        style: caption,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TeamArtwork extends CustomPainter {
  const _TeamArtwork(this.team, this.palette);
  final Color team;
  final MeridianPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final w = size.width, h = size.height;
    Offset at(double x, double y) => Offset(x * w, y * h);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            palette.film,
            Color.lerp(palette.film, palette.raisedSurface, .22)!,
            Color.alphaBlend(team.withValues(alpha: .32), palette.film),
          ],
        ).createShader(rect),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = Color.lerp(team, palette.rim, .40)!.withValues(alpha: .27)
      ..strokeWidth = .75;
    // The driver cover's sweeping line rhythm flows past a broad apex.
    for (var i = 0; i < 10; i++) {
      final shift = i * .032;
      final curve = Path()
        ..moveTo(w * (.25 + shift), 0)
        ..cubicTo(
          w * (.32 + shift),
          h * .60,
          w * .84,
          h * (.30 + shift),
          w,
          h * (.78 + shift),
        );
      canvas.drawPath(curve, line);
    }
    final apex = Path()
      ..addPolygon([
        at(.74, .08),
        at(.97, .08),
        at(.85, .43),
        at(1.02, .68),
        at(.93, .85),
        at(.69, .46),
      ], true);
    canvas.drawPath(
      apex,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [team.withValues(alpha: .45), team.withValues(alpha: .07)],
        ).createShader(rect),
    );
    canvas.drawPath(apex, line);
  }

  @override
  bool shouldRepaint(_TeamArtwork oldDelegate) =>
      team != oldDelegate.team || palette != oldDelegate.palette;
}
