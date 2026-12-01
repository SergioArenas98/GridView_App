import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/time/session_time.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../home/presentation/widgets/home_card_style.dart'
    show HomeChevron;
import '../../../shared/domain/entities/calendar_entry.dart';
import '../../../shared/domain/entities/enums.dart';
import '../../../shared/presentation/domain_status.dart';
import '../../../shared/presentation/primer_status_kinds.dart';
import '../../../shared/presentation/visual_expression.dart';
import '../../../standings/presentation/widgets/standings_card_frame.dart'
    show StandingsLiverySurface;

/// Visual emphasis supplied by the Calendar's relevant-event rule.
enum CalendarRowEmphasis { none, next, current }

/// A season round and its single Grand Prix details link (functional level).
///
/// Ordinary rounds are rows of one neutral panel: a tabular round column,
/// then the event name, the dates with the status beside them, and the venue,
/// separated by hairlines. [first] and [last] round the panel's corners; the
/// relevant (next or current) round breaks the panel as its own card, with the
/// event's verified circuit layout when one exists. Completed rounds are never
/// dimmed (XT-2).
class CalendarEventRow extends StatelessWidget {
  const CalendarEventRow({
    super.key,
    required this.entry,
    required this.emphasis,
    required this.onOpen,
    this.artwork,
    this.first = true,
    this.last = true,
  });

  final CalendarEntry entry;
  final CalendarRowEmphasis emphasis;
  final VoidCallback onOpen;

  /// Verified layout for this exact event, when supplied by the screen.
  final MediaImageRequest? artwork;

  /// Whether this ordinary row opens or closes its panel.
  final bool first;
  final bool last;

  /// The round column of ordinary rows.
  static const double roundColumn = 34;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool featured = emphasis != CalendarRowEmphasis.none;
    final _RowFacts facts = _RowFacts(context, l10n, entry, emphasis);
    final Widget link = GvPrimerFocusTarget(
      onActivate: onOpen,
      role: GvPrimerTargetRole.link,
      semanticLabel: facts.semanticLabel,
      geometry: GvPrimerFocusGeometry(offset: -3, radius: featured ? 14 : 4),
      hoverColor: context.gvPrimer.state.hover,
      pressedColor: context.gvPrimer.text.primary.withValues(alpha: 0.12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: GvPrimerLayout.minTarget),
        child: featured
            ? _Featured(facts: facts, artwork: artwork, entry: entry)
            : _Ordinary(facts: facts),
      ),
    );
    return featured ? _featuredFrame(context, link) : _panel(context, link);
  }

  Widget _panel(BuildContext context, Widget link) {
    final GvPrimerRoles roles = context.gvPrimer;
    final BorderRadius radius = BorderRadius.vertical(
      top: first ? const Radius.circular(14) : Radius.zero,
      bottom: last ? const Radius.circular(14) : Radius.zero,
    );
    return ClipRRect(
      borderRadius: radius,
      child: ColoredBox(
        color: expressionSurface(roles),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (!first)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 14, end: 14),
                child: SizedBox(
                  height: 1,
                  child: ColoredBox(color: expressionDivider(roles)),
                ),
              ),
            link,
          ],
        ),
      ),
    );
  }

  /// The relevant round shares the Home event card's and the Grand Prix hero's
  /// surface: the steel livery tone with a localized glow behind the layout.
  Widget _featuredFrame(BuildContext context, Widget link) {
    final GvPrimerRoles roles = context.gvPrimer;
    return StandingsLiverySurface(
      palette: expressionPalette(roles, circuitTone, GvExpression.editorial),
      focalPoint: artwork == null
          ? const Alignment(0.86, -0.4)
          : const Alignment(0.62, 0.55),
      focalGlowStrength: artwork == null ? 0.45 : 0.8,
      child: link,
    );
  }
}

/// The formatted facts of one round, shared by both compositions.
class _RowFacts {
  _RowFacts(
    BuildContext context,
    AppLocalizations l10n,
    this.entry,
    CalendarRowEmphasis emphasis,
  ) : roles = context.gvPrimer {
    nextLabel = emphasis == CalendarRowEmphasis.next
        ? l10n.calendarNextLabel
        : null;
    final EventStatus status = entry.grandPrix.status;
    statusLabel = requiredEventStatusLabel(l10n, status);
    statusKind = primerEventStatusKind(status);
    sprint = entry.grandPrix.format == WeekendFormat.sprint
        ? weekendFormatLabel(l10n, WeekendFormat.sprint)
        : null;
    dateRange = SessionTimePresenter(
      locale: Localizations.localeOf(context).languageCode,
    ).formatDateRange(entry.grandPrix.startDate, entry.grandPrix.endDate);
    location = _joined(<String>[?entry.locality, ?entry.country], ', ');
    venue = _joined(<String>[?entry.circuitName, ?location], ' · ');
    round = '${entry.round}';
    roundLabel = l10n.roundLabel(round);
    semanticLabel = l10n.calendarEventSemantics(
      entry.grandPrix.name,
      round,
      <String>[
        ?nextLabel,
        statusLabel,
        ?sprint,
        ?entry.circuitName,
        ?location,
        ?dateRange,
      ].join(', '),
    );
  }

  final CalendarEntry entry;
  final GvPrimerRoles roles;
  late final String? nextLabel;
  late final String statusLabel;
  late final GvPrimerChipKind statusKind;
  late final String? sprint;
  late final String? dateRange;
  late final String? location;
  late final String? venue;
  late final String round;
  late final String roundLabel;
  late final String semanticLabel;

  bool get dark => roles.brightness == Brightness.dark;

  Color get accent => dark ? const Color(0xFFAED0E9) : const Color(0xFF2C5878);

  static Color tint(GvPrimerRoles roles) => roles.brightness == Brightness.dark
      ? const Color(0xFF21374D)
      : const Color(0xFFE3EDF6);

  TextStyle get meta =>
      GvExpressionType.meta(12.5).copyWith(color: expressionMeta(roles));

  Widget statuses() => GvPrimerRowStatuses(
    statuses: <GvPrimerStatusLabel>[
      GvPrimerStatusLabel(statusLabel, statusKind),
      if (sprint != null)
        GvPrimerStatusLabel(sprint!, GvPrimerChipKind.context),
    ],
    size: GvPrimerChipSize.small,
  );

  static String? _joined(List<String> parts, String separator) =>
      parts.isEmpty ? null : parts.join(separator);
}

/// An ordinary round: round column | name, dates and status, venue | chevron.
class _Ordinary extends StatelessWidget {
  const _Ordinary({required this.facts});

  final _RowFacts facts;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = facts.roles;
    final double column = math.max(
      CalendarEventRow.roundColumn,
      measureTextWidth(context, '00', _roundStyle(roles)) + 4,
    );
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(6, 10, 12, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: column,
              child: Text(
                facts.round,
                key: const ValueKey<String>('calendar-row-round'),
                textAlign: TextAlign.end,
                style: _roundStyle(roles),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    facts.entry.grandPrix.name,
                    style: GvExpressionType.name(
                      17,
                    ).copyWith(color: roles.text.primary),
                  ),
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      if (facts.dateRange case final String date)
                        Text(
                          date,
                          style: GvExpressionType.figure(
                            13.5,
                            weight: 620,
                          ).copyWith(color: roles.text.primary, height: 1.2),
                        ),
                      facts.statuses(),
                    ],
                  ),
                  if (facts.venue case final String venue) ...<Widget>[
                    const SizedBox(height: 3),
                    Text(venue, style: facts.meta),
                  ],
                ],
              ),
            ),
            // Fixed: the stronger round numeral already grows with the text.
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: GvPrimerRowChevron(size: 14, color: roles.text.secondary),
            ),
          ],
        ),
      ),
    );
  }

  static TextStyle _roundStyle(GvPrimerRoles roles) => GvExpressionType.figure(
    22,
    weight: 580,
    width: 104,
  ).copyWith(color: roles.text.primary, height: 1.05);
}

/// The relevant round: the round tag and kicker, the name in display type,
/// the dates and statuses, and the verified layout on the trailing panel.
class _Featured extends StatelessWidget {
  const _Featured({
    required this.facts,
    required this.artwork,
    required this.entry,
  });

  final _RowFacts facts;
  final MediaImageRequest? artwork;
  final CalendarEntry entry;

  /// The width of the tinted livery-cut panel behind the layout.
  static const double trailingPanel = 172;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = facts.roles;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Widget roundTag = DecoratedBox(
      decoration: ShapeDecoration(
        color: _RowFacts.tint(roles),
        shape: const GvLiveryCut(radius: 4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          facts.roundLabel,
          style: GvExpressionType.label(
            12,
          ).copyWith(color: facts.accent, fontWeight: FontWeight.w700),
        ),
      ),
    );
    // The identity takes the full width beside the chevron; the layout
    // shares only the dates-and-status row, so the name never wraps early.
    final Widget identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 12,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            roundTag,
            if (facts.nextLabel case final String next)
              Text(
                next,
                style: GvPrimerRowType.kicker.copyWith(color: facts.accent),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          entry.grandPrix.name,
          style: GvExpressionType.display(
            27,
          ).copyWith(color: roles.text.primary),
        ),
        if (facts.venue case final String venue) ...<Widget>[
          const SizedBox(height: 4),
          Text(venue, style: facts.meta),
        ],
      ],
    );
    final Widget when = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (facts.dateRange case final String date) ...<Widget>[
          Text(
            date,
            style: GvExpressionType.figure(
              17,
              weight: 680,
            ).copyWith(color: roles.text.primary, height: 1.2),
          ),
          const SizedBox(height: 6),
        ],
        facts.statuses(),
      ],
    );
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          final TextScaler scaler = MediaQuery.textScalerOf(context);
          final double map = math.min(trailingPanel - 12, c.maxWidth * 0.44);
          // The layout keeps its own column while the dates have room;
          // otherwise it is left out rather than shrunk past legibility.
          final bool showMap =
              artwork != null &&
              entry.circuitName != null &&
              c.maxWidth - map - 32 >= scaler.scale(112);
          return Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 10, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: identity),
                    const SizedBox(width: 8),
                    const HomeChevron(),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Expanded(child: when),
                    if (showMap) ...<Widget>[
                      const SizedBox(width: 8),
                      _CalendarTrackMap(
                        key: ValueKey<String>(artwork!.cacheKey),
                        request: artwork!,
                        width: map,
                        label: l10n.circuitLayoutImage(entry.circuitName!),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Exposes the informative image to assistive technology only once decoded,
/// in its own proportions (labels and annotations are never cropped).
class _CalendarTrackMap extends StatefulWidget {
  const _CalendarTrackMap({
    super.key,
    required this.request,
    required this.width,
    required this.label,
  });

  final MediaImageRequest request;
  final double width;
  final String label;

  @override
  State<_CalendarTrackMap> createState() => _CalendarTrackMapState();
}

class _CalendarTrackMapState extends State<_CalendarTrackMap> {
  bool _visible = false;

  static const double _fallbackRatio = 16 / 9;

  @override
  Widget build(BuildContext context) {
    final double ratio = widget.request.aspectRatio ?? _fallbackRatio;
    return Semantics(
      container: _visible,
      image: _visible ? true : null,
      label: _visible ? widget.label : null,
      child: SizedBox(
        width: widget.width,
        height: widget.width / ratio,
        child: GvRemoteImage(
          request: widget.request,
          aspectRatio: ratio,
          logicalWidth: widget.width,
          fit: BoxFit.contain,
          borderRadius: BorderRadius.zero,
          decorative: true,
          showPlaceholder: false,
          onImageAvailabilityChanged: (bool visible) {
            if (visible != _visible) setState(() => _visible = visible);
          },
        ),
      ),
    );
  }
}
