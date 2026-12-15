import 'package:flutter/material.dart';

import 'red_horizon.dart';

const coverWhite = Color(0xfffaf3e6);
const coverSoft = Color(0xffd5e0dc);

class BrandMark extends CustomPainter {
  const BrandMark(this.ink, this.accent);
  final Color ink, accent;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 21);
    for (var i = 0; i < 3; i++) {
      final x = i * 6.0;
      final path = Path()
        ..moveTo(x, 16)
        ..lineTo(x + 7, 5)
        ..lineTo(x + 11, 5)
        ..lineTo(x + 4, 16)
        ..close();
      canvas.drawPath(path, Paint()..color = i == 2 ? accent : ink);
    }
  }

  @override
  bool shouldRepaint(BrandMark oldDelegate) =>
      ink != oldDelegate.ink || accent != oldDelegate.accent;
}

/// The GridView mark and wordmark, set into the cover.
class CoverWordmark extends StatelessWidget {
  const CoverWordmark({super.key, this.size = 19});

  final double size;

  @override
  Widget build(BuildContext context) {
    final style = context.type.display(DisplayRole.wordmark, color: coverWhite);
    return Semantics(
      label: 'GridView',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: size * .92,
              height: size * .81,
              child: CustomPaint(
                painter: BrandMark(coverWhite, context.palette.filmAccent),
              ),
            ),
            SizedBox(width: size * .3),
            Text(
              'GridView',
              style: style.copyWith(
                fontSize: size,
                letterSpacing: -size * .025,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
