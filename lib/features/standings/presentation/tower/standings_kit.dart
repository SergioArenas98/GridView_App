import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/red_horizon/blade_border.dart';
import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../home/presentation/widgets/red_horizon/championship_kit.dart'
    show duration, phase;
import '../../application/standings_state.dart';
import '../standings_row_view.dart';

export '../../../home/presentation/widgets/red_horizon/championship_kit.dart'
    show MiniSwitch, PositionPlate, TeamSlash, duration, phase;
export '../../../home/presentation/widgets/red_horizon/last_race_kit.dart'
    show BladePainter, NumberBadge;
export 'standings_classification.dart';

/// The production data and actions supplied to the approved layout.
class StandingsLink {
  const StandingsLink({
    required this.season,
    required this.championship,
    required this.format,
    required this.onChampionship,
    required this.openProfile,
    required this.onTheme,
    required this.onRefresh,
    this.buildLabel,
  });

  final int? season;
  final StandingsChampionship championship;
  final StandingsFormatter format;
  final ValueChanged<StandingsChampionship> onChampionship;
  final ValueChanged<String> openProfile;
  final VoidCallback onTheme;
  final Future<void> Function() onRefresh;
  final String? buildLabel;

  bool get teams => championship == StandingsChampionship.constructors;

  void open(String id) {
    HapticFeedback.selectionClick();
    openProfile(id);
  }

  String get opens =>
      teams ? 'Opens the constructor profile' : 'Opens the driver profile';
}

String championshipLabel(
  AppLocalizations l10n,
  StandingsChampionship championship,
) => switch (championship) {
  StandingsChampionship.drivers => l10n.standingsDrivers,
  StandingsChampionship.constructors => l10n.standingsConstructors,
};

// The compact header.

/// The compact contextual header: *Standings*, what the tables follow, the
/// Drivers / Constructors toggle and the appearance tile. 64 dp, no
/// wordmark.
class StandingsHeader extends StatelessWidget {
  const StandingsHeader({super.key, required this.link, this.collapse = 0});

  final StandingsLink link;
  final double collapse;

  static const height = 64.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final line = [?link.season?.toString(), ?link.buildLabel].join(' · ');
    final condensed = phase(collapse, .28, .58);
    final isCondensed = condensed >= .5;
    final condensedLine = [
      championshipLabel(l10n, link.championship).toUpperCase(),
      ?link.season?.toString(),
    ].join(' · ');
    final subtitle = context.type.label(
      7.5,
      color: p.ink.withValues(alpha: .8),
      tracking: 1.1,
    );
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.standingsTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.type
                          .display(DisplayRole.section)
                          .copyWith(
                            fontSize: 18,
                            height: 1.1,
                            letterSpacing: -.3,
                          ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      ExcludeSemantics(
                        excluding: isCondensed,
                        child: Opacity(
                          opacity: 1 - condensed,
                          child: AnimatedSwitcher(
                            duration: duration(context, 200),
                            layoutBuilder: (current, previous) => Stack(
                              alignment: Alignment.centerLeft,
                              children: [...previous, ?current],
                            ),
                            child: Text(
                              line,
                              key: ValueKey(line),
                              style: subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.fade,
                              softWrap: false,
                            ),
                          ),
                        ),
                      ),
                      ExcludeSemantics(
                        excluding: !isCondensed,
                        child: Opacity(
                          opacity: condensed,
                          child: Text(
                            condensedLine,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: subtitle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth * .61),
              child: Transform.translate(
                offset: Offset(0, -29 * collapse),
                child: IgnorePointer(
                  ignoring: isCondensed,
                  child: ExcludeSemantics(
                    excluding: isCondensed,
                    child: Opacity(
                      opacity: 1 - condensed,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: ChampionshipToggle(
                                selected: link.championship,
                                onSelect: link.onChampionship,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          StandingsTile(onTheme: link.onTheme),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Drivers or constructors: the Atlas's leaning selector on frosted glass,
/// so the two headers read as one family.
class ChampionshipToggle extends StatelessWidget {
  const ChampionshipToggle({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final StandingsChampionship selected;
  final ValueChanged<StandingsChampionship> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    Widget option(StandingsChampionship value) {
      final on = selected == value;
      final label = championshipLabel(l10n, value);
      return Semantics(
        container: true,
        button: true,
        selected: on,
        onTap: on ? null : () => onSelect(value),
        label: '$label championship',
        excludeSemantics: true,
        child: InkWell(
          onTap: on
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onSelect(value);
                },
          customBorder: const HorizonBladeBorder(lean: .3),
          child: Container(
            height: 44,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: AnimatedContainer(
              duration: duration(context, 220),
              curve: Curves.easeOutCubic,
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: on ? p.ink : Colors.transparent,
                shape: const HorizonBladeBorder(lean: .3),
              ),
              child: AnimatedDefaultTextStyle(
                duration: duration(context, 220),
                style: context.type.label(
                  7.5,
                  color: on ? p.surface : p.ink,
                  tracking: 1,
                ),
                child: Text(label.toUpperCase(), maxLines: 1),
              ),
            ),
          ),
        ),
      );
    }

    final glass = HorizonBladeBorder(
      lean: .3,
      side: BorderSide(color: p.line.withValues(alpha: .7), width: .8),
    );
    return SizedBox(
      height: 48,
      child: Center(
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: glass),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 13, sigmaY: 13),
            child: Material(
              color: p.surface.withValues(alpha: p.isDark ? .42 : .55),
              shape: glass,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final value in StandingsChampionship.values)
                      option(value),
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

/// The appearance control: a 44 dp frosted tile in a 48 dp target.
class StandingsTile extends StatelessWidget {
  const StandingsTile({super.key, required this.onTheme});

  final VoidCallback onTheme;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: p.isDark
          ? 'Switch to light appearance'
          : 'Switch to dark appearance',
      button: true,
      excludeSemantics: true,
      onTap: onTheme,
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child: ClipRRect(
            borderRadius: SurfaceCorner.button.circular,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 13, sigmaY: 13),
              child: Material(
                color: p.surface.withValues(alpha: p.isDark ? .42 : .55),
                shape: RoundedRectangleBorder(
                  borderRadius: SurfaceCorner.button.circular,
                  side: BorderSide(color: p.line.withValues(alpha: .7)),
                ),
                child: InkWell(
                  onTap: onTheme,
                  child: SizedBox.square(
                    dimension: 44,
                    child: Icon(
                      p.isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      size: 20,
                      color: p.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lays out [text] for painting in the screen's type, at the text scale.
TextPainter layoutText(
  String text,
  TextStyle style,
  TextScaler scaler, {
  double maxWidth = double.infinity,
}) => TextPainter(
  text: TextSpan(text: text, style: style),
  textDirection: TextDirection.ltr,
  textScaler: scaler,
  maxLines: 1,
  ellipsis: '…',
)..layout(maxWidth: maxWidth);

/// A value that rolls up into place when it changes.
class RollingText extends StatelessWidget {
  const RollingText(
    this.text, {
    super.key,
    required this.style,
    this.alignment = Alignment.centerRight,
    this.length = 220,
  });

  final String text;
  final TextStyle style;
  final Alignment alignment;
  final int length;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: duration(context, length),
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: animation.drive(
          Tween(begin: const Offset(0, .45), end: Offset.zero),
        ),
        child: child,
      ),
    ),
    layoutBuilder: (current, previous) =>
        Stack(alignment: alignment, children: [...previous, ?current]),
    child: Text(
      text,
      key: ValueKey(text),
      style: style,
      maxLines: 1,
      softWrap: false,
    ),
  );
}
