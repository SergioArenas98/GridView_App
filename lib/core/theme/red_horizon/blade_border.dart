import 'package:flutter/material.dart';

class HorizonBladeBorder extends ShapeBorder {
  const HorizonBladeBorder({required this.lean, this.side = BorderSide.none});

  final double lean;
  final BorderSide side;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  Path _path(Rect rect) {
    final run = (lean * rect.height).clamp(0.0, rect.width);
    return Path()
      ..moveTo(rect.left + run, rect.top)
      ..lineTo(rect.right, rect.top)
      ..lineTo(rect.right - run, rect.bottom)
      ..lineTo(rect.left, rect.bottom)
      ..close();
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.width));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(_path(rect.deflate(side.width / 2)), side.toPaint());
  }

  @override
  ShapeBorder scale(double t) =>
      HorizonBladeBorder(lean: lean, side: side.scale(t));
}
