import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/gv_primer_app_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../home/presentation/widgets/home_header.dart'
    show HomeIconButton;

/// The pinned Calendar header. The title, season and actions stay visible
/// while the freshness caption, notices and event cards scroll.
class CalendarHeader extends StatelessWidget {
  const CalendarHeader({super.key, required this.onOpenSettings, this.season});

  final VoidCallback onOpenSettings;

  /// "2026 season", or `null` while no season is known.
  final String? season;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    // Reading order follows the prototype's markup (title, Settings, season),
    // not geometry: the 48dp button starts above the title's text box.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: GvPrimerAppBar(
        title: Semantics(
          sortKey: const OrdinalSortKey(0),
          child: CalendarTitle(l10n.calendarTitle),
        ),
        season: season == null
            ? null
            : Semantics(
                container: true,
                sortKey: const OrdinalSortKey(2),
                child: Text(
                  season!,
                  style: GvPrimerTypography.archivo(
                    size: 13,
                    weight: 500,
                    height: 1.3,
                  ).copyWith(color: roles.text.secondary),
                ),
              ),
        actions: <Widget>[
          Semantics(
            sortKey: const OrdinalSortKey(1),
            child: HomeIconButton(
              icon: Icons.settings_outlined,
              label: l10n.settingsOpen,
              onPressed: onOpenSettings,
            ),
          ),
        ],
      ),
    );
  }
}

/// The adaptive screen title (CT-01, shared title fit rule S-2): the wordmark
/// size `min(1.5rem, 34px)`, weight 800, narrowing Archivo's width axis
/// 118 → 100 → 84 → 72 until the one word fits its column, and only then
/// scaling it down. Never an ellipsis, never wrapped; announced as the `h1`.
class CalendarTitle extends StatelessWidget {
  const CalendarTitle(this.text, {super.key});

  final String text;

  /// The width-axis steps, widest first.
  static const List<double> widths = <double>[118, 100, 84, 72];

  /// The style that fits [text] in [maxWidth], and its width step.
  static TextStyle fit(
    String text,
    double maxWidth,
    TextScaler scaler,
    TextDirection direction,
  ) {
    final double size = GvPrimerTypography.cappedSize(scaler, 24, 34);
    TextStyle styleFor(double width, double px) => GvPrimerTypography.archivo(
      size: px,
      weight: 800,
      width: width,
      height: 1.1,
    ).copyWith(letterSpacing: -0.02 * px);
    double measure(TextStyle style) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: direction,
        maxLines: 1,
      )..layout();
      final double w = painter.width;
      painter.dispose();
      return w;
    }

    for (final double width in widths) {
      final TextStyle style = styleFor(width, size);
      if (measure(style) <= maxWidth + 1) return style;
    }
    final TextStyle narrowest = styleFor(widths.last, size);
    final double scaled =
        (size * maxWidth / measure(narrowest) * 100).floorToDouble() / 100;
    return styleFor(widths.last, scaled);
  }

  @override
  Widget build(BuildContext context) {
    final Color color = GvPrimerSurface.of(context).roles.text.primary;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final TextStyle style = fit(
          text,
          constraints.maxWidth,
          MediaQuery.textScalerOf(context),
          Directionality.of(context),
        );
        return Semantics(
          header: true,
          child: Text(
            text,
            maxLines: 1,
            softWrap: false,
            textScaler: TextScaler.noScaling,
            style: style.copyWith(color: color),
          ),
        );
      },
    );
  }
}
