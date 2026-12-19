import 'package:flutter/material.dart';

enum DisplayRole { hero, grandPrix, page, section, identity, feature, wordmark }

class PerformanceTypography extends ThemeExtension<PerformanceTypography> {
  const PerformanceTypography({required this.ink, required this.muted});

  static const family = 'Exo2';

  final Color ink, muted;

  @override
  PerformanceTypography copyWith() => this;

  @override
  PerformanceTypography lerp(
    covariant PerformanceTypography? other,
    double t,
  ) => t < .5 ? this : other ?? this;

  TextStyle body(double size, {Color? color, bool bold = false}) =>
      _style(size, weight: bold ? 700 : 400, color: color ?? ink, height: 1.24);

  TextStyle control(double size, {Color? color, bool selected = true}) =>
      _style(
        size + .5,
        weight: selected ? 700 : 600,
        color: color ?? ink,
        height: 1.16,
        tracking: .24,
      );

  TextStyle label(double size, {Color? color, double tracking = 0}) => _style(
    size + .65,
    weight: 500,
    color: color ?? muted,
    height: 1.2,
    tracking: .12 + tracking * .73,
    figures: true,
  );

  TextStyle timing(double size, {Color? color}) => _style(
    size + .65,
    weight: 600,
    color: color ?? muted,
    height: 1.2,
    figures: true,
  );

  TextStyle score(double size, {Color? color}) =>
      _style(size, weight: 700, color: color ?? ink, height: 1, figures: true);

  TextStyle display(DisplayRole role, {Color? color}) {
    final (size, weight, height) = switch (role) {
      DisplayRole.hero => (68.0, 800.0, .99),
      DisplayRole.grandPrix || DisplayRole.section => (30.0, 650.0, 1.06),
      DisplayRole.page => (43.0, 750.0, 1.01),
      DisplayRole.identity => (47.0, 750.0, .99),
      DisplayRole.feature => (30.0, 750.0, 1.06),
      DisplayRole.wordmark => (26.0, 750.0, 1.06),
    };
    return _style(
      size,
      weight: weight,
      color: color ?? ink,
      height: height,
      tracking: -size * .025,
      italic: role == DisplayRole.hero,
    );
  }

  TextStyle carNumber(double size, {Color? color}) => _style(
    size,
    weight: 800,
    color: color,
    height: .88,
    tracking: -size * .025,
    italic: true,
  );

  TextStyle _style(
    double size, {
    required double weight,
    required Color? color,
    required double height,
    double tracking = 0,
    bool figures = false,
    bool italic = false,
  }) => TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: FontWeight.w400,
    fontStyle: italic ? FontStyle.italic : FontStyle.normal,
    fontVariations: [FontVariation.weight(weight)],
    fontFeatures: figures ? const [FontFeature.tabularFigures()] : null,
    letterSpacing: tracking,
    height: height,
    color: color,
  );
}

double textColumnWidth(
  BuildContext context,
  Iterable<(String, TextStyle)> examples, {
  double minimum = 0,
}) {
  final painter = TextPainter(
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  );
  var width = minimum;
  for (final (text, style) in examples) {
    painter.text = TextSpan(text: text, style: style);
    painter.layout();
    if (painter.width > width) width = painter.width.ceilToDouble();
  }
  painter.dispose();
  return width;
}
