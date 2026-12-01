import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../home/presentation/widgets/home_card_style.dart'
    show homePanelColor;
import '../../standings/presentation/widgets/standings_card_frame.dart'
    show StandingsCardPalette;

/// GridView's three levels of visual expression — one system, not three
/// themes. They share the navy and neutral surfaces, Archivo, the 12° cut and
/// team colour; they differ only in how much of the surface the colour and
/// the photography may take.
///
/// * [functional] — standings, results, sessions and statistics. Neutral
///   panels, hairline rows, tabular figures; team colour only as the 12° tick
///   and a small portrait tint.
/// * [discovery] — Explore collections and featured cards. Photography on a
///   moderated team backdrop, controlled gradients.
/// * [editorial] — entity heroes. The livery palette, a localized Focal Glow,
///   display type and the authentic portrait.
enum GvExpression {
  functional,
  discovery,
  editorial;

  /// How far a team colour is mixed into the neutral surface at this level.
  double teamMix(Brightness brightness) => switch (this) {
    GvExpression.functional => brightness == Brightness.dark ? 0.24 : 0.14,
    GvExpression.discovery => brightness == Brightness.dark ? 0.40 : 0.20,
    GvExpression.editorial => brightness == Brightness.dark ? 0.78 : 0.62,
  };
}

/// The steel-blue tone that circuits and events use where entities have a
/// team colour (Explore Circuits, Circuit Detail, Grand Prix, Home's event).
const Color circuitTone = Color(0xFF597D9F);

/// The neutral panel shared by functional surfaces (Home's secondary cards).
Color expressionSurface(GvPrimerRoles roles) => homePanelColor(roles);

/// A row separator that stays perceptible on [expressionSurface].
Color expressionDivider(GvPrimerRoles roles) => Color.lerp(
  expressionSurface(roles),
  roles.text.primary,
  roles.brightness == Brightness.dark ? 0.10 : 0.12,
)!;

/// [team] mixed into the neutral surface at [level]; neutral when unknown.
Color expressionTint(GvPrimerRoles roles, Color? team, GvExpression level) =>
    Color.lerp(
      expressionSurface(roles),
      team ?? roles.line.strong,
      level.teamMix(roles.brightness),
    )!;

/// The livery palette for [level]: the standings derivation from a team
/// colour diluted toward the neutral surface.
StandingsCardPalette expressionPalette(
  GvPrimerRoles roles,
  Color? team,
  GvExpression level,
) => StandingsCardPalette(
  roles,
  team == null
      ? null
      : Color.lerp(
          expressionSurface(roles),
          team,
          level.teamMix(roles.brightness),
        ),
);

/// Secondary ink tinted from the foreground, for text on coloured surfaces.
Color expressionMeta(GvPrimerRoles roles) =>
    Color.lerp(roles.text.primary, roles.text.secondary, 0.55)!;

/// The type ramp of the redesigned compositions: Archivo with lighter weight
/// steps (460 / 600–680 / 700) than the Primer V2 display weights.
abstract final class GvExpressionType {
  static TextStyle display(double size, {double width = 78}) =>
      GvPrimerTypography.archivo(
        size: size,
        weight: 700,
        width: width,
        height: 0.98,
      ).copyWith(letterSpacing: -0.4);

  static TextStyle given(double size) =>
      GvPrimerTypography.archivo(size: size, weight: 460, height: 1.12);

  static TextStyle name(double size) => GvPrimerTypography.archivo(
    size: size,
    weight: 620,
    width: 90,
    height: 1.14,
  );

  static TextStyle meta(double size) =>
      GvPrimerTypography.archivo(size: size, weight: 460, height: 1.22);

  static TextStyle label(double size) => GvPrimerTypography.archivo(
    size: size,
    weight: 560,
    height: 1.2,
  ).copyWith(letterSpacing: 0.2);

  static TextStyle figure(
    double size, {
    int weight = 660,
    double width = 100,
  }) => GvPrimerTypography.archivo(
    size: size,
    weight: weight,
    width: width,
    height: 1,
    tabularFigures: true,
  );
}

const Set<String> _surnameParticles = <String>{
  'da',
  'de',
  'del',
  'della',
  'der',
  'di',
  'do',
  'dos',
  'du',
  'la',
  'le',
  'van',
  'von',
  'y',
};

/// (given names, surname) for the editorial name treatment. The surname is the
/// last word together with any lower-case particles before it ("de Vries").
/// A single-word name is all surname.
(String, String) splitDisplayName(String name) {
  final List<String> words = name.trim().split(RegExp(r'\s+'));
  if (words.length < 2) return ('', name.trim());
  int start = words.length - 1;
  while (start > 1 && _surnameParticles.contains(words[start - 1])) {
    start--;
  }
  return (words.sublist(0, start).join(' '), words.sublist(start).join(' '));
}

/// Up to two initials, for a portrait slot with no accepted image.
String displayInitials(String name) {
  final List<String> words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((String w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return '';
  final String first = words.first.characters.first;
  if (words.length == 1) return first.toUpperCase();
  return '$first${words.last.characters.first}'.toUpperCase();
}

/// The largest size in [min]..[max] at which [text] fits [maxWidth] on one
/// line at the ambient text scale; [min] when it never does (the caller then
/// lets the text wrap).
double fitDisplaySize(
  BuildContext context,
  String text,
  TextStyle Function(double size) style, {
  required double maxWidth,
  required double min,
  required double max,
}) {
  final TextScaler scaler = MediaQuery.textScalerOf(context);
  for (double size = max; size > min; size -= 1) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style(size)),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final bool fits = painter.width <= maxWidth;
    painter.dispose();
    if (fits) return size;
  }
  return min;
}

/// The width axis (`wdth`) at which [text] fits [maxWidth] on one line at the
/// chosen [size] and the ambient text scale: [width] when it already fits,
/// else the first condensed step down to [minWidth] that does, else
/// [minWidth] (the caller then lets the text wrap).
///
/// The companion of [fitDisplaySize] for very large text: once the size has
/// stepped down to its floor, a long single word is condensed rather than
/// broken mid-word, and the text scale is never reduced or capped.
double fitDisplayWidth(
  BuildContext context,
  String text,
  TextStyle Function(double size, {double width}) style, {
  required double size,
  required double maxWidth,
  double width = 78,
  double minWidth = 62,
}) {
  final TextScaler scaler = MediaQuery.textScalerOf(context);
  for (double w = width; w > minWidth; w -= 2) {
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: text,
        style: style(size, width: w),
      ),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final bool fits = painter.width <= maxWidth;
    painter.dispose();
    if (fits) return w;
  }
  return minWidth;
}

/// The single-line width of [text] in [style] at the ambient text scale, for
/// layout decisions that must hold with any font metrics.
double measureTextWidth(BuildContext context, String text, TextStyle style) {
  final TextPainter painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final double width = painter.width;
  painter.dispose();
  return width;
}

/// Secondary details as separate texts joined by middle dots, wrapping
/// between parts (the classification rows' pattern).
class GvMetaLine extends StatelessWidget {
  const GvMetaLine(this.parts, {super.key, required this.style});

  final List<String> parts;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    children: <Widget>[
      for (final (int i, String part) in parts.indexed) ...<Widget>[
        if (i > 0) Text('·', style: style),
        Text(part, style: style),
      ],
    ],
  );
}

/// Initials shown in a portrait slot that has no accepted image.
class PortraitInitials extends StatelessWidget {
  const PortraitInitials({super.key, required this.name, this.size = 16});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    return ExcludeSemantics(
      child: Center(
        child: Text(
          displayInitials(name),
          textScaler: TextScaler.noScaling,
          style: GvPrimerTypography.archivo(
            size: size,
            weight: 560,
            width: 90,
          ).copyWith(color: roles.text.secondary.withValues(alpha: 0.75)),
        ),
      ),
    );
  }
}

/// A driver's name in the editorial treatment: the given names on one line,
/// the surname in display type below.
///
/// It is one [Text] whose data is the full name, so the name stays a single
/// node for selection, finders and assistive technology; only its rendering is
/// split. A single-word name renders as the surname alone. [maxLines] and
/// [overflow] apply to the surname.
class EditorialName extends Text {
  const EditorialName(
    super.data, {
    super.key,
    required this.givenStyle,
    required this.surnameStyle,
    super.maxLines,
    super.overflow,
    this.givenMaxLines,
  });

  final TextStyle givenStyle;
  final TextStyle surnameStyle;
  final int? givenMaxLines;

  @override
  Widget build(BuildContext context) {
    final (String given, String surname) = splitDisplayName(data ?? '');
    return Semantics(
      label: data,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (given.isNotEmpty)
            Text(
              given,
              style: givenStyle,
              maxLines: givenMaxLines,
              overflow: givenMaxLines == null ? null : TextOverflow.ellipsis,
            ),
          Text(
            surname,
            style: surnameStyle,
            maxLines: maxLines,
            overflow: overflow,
          ),
        ],
      ),
    );
  }
}
