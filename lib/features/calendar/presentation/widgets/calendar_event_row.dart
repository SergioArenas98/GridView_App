import 'package:flutter/material.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/time/session_time.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shared/domain/entities/calendar_entry.dart';
import '../../../shared/domain/entities/enums.dart';
import '../../../shared/presentation/domain_status.dart';
import '../../../shared/presentation/primer_status_kinds.dart';

/// Visual emphasis supplied by the Calendar's relevant-event rule.
enum CalendarRowEmphasis { none, next, current }

/// A season round and its single Grand Prix details link.
class CalendarEventRow extends StatelessWidget {
  const CalendarEventRow({
    super.key,
    required this.entry,
    required this.emphasis,
    required this.onOpen,
    this.artwork,
  });

  final CalendarEntry entry;
  final CalendarRowEmphasis emphasis;
  final VoidCallback onOpen;

  /// Verified layout for this exact event, when supplied by the screen.
  final MediaImageRequest? artwork;

  static const BorderRadius _corners = BorderRadius.all(Radius.circular(14));

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GvPrimerRoles roles = context.gvPrimer;
    final bool dark = roles.brightness == Brightness.dark;
    final bool featured = emphasis != CalendarRowEmphasis.none;
    final Color accent = dark
        ? const Color(0xFFAED0E9)
        : const Color(0xFF2C5878);
    final Color panel = dark
        ? (featured ? const Color(0xFF162536) : const Color(0xFF141E2B))
        : (featured
              ? const Color(0xFFF2F7FC)
              : roles.surface.card ?? roles.surface.band);
    final Color tint = dark ? const Color(0xFF21374D) : const Color(0xFFE3EDF6);
    final Color edge = featured
        ? (dark ? const Color(0xFF52728D) : const Color(0xFF829DB3))
        : roles.line.subtle;
    final String? nextLabel = emphasis == CalendarRowEmphasis.next
        ? l10n.calendarNextLabel
        : null;
    final EventStatus status = entry.grandPrix.status;
    final String statusLabel = requiredEventStatusLabel(l10n, status);
    final String? sprint = entry.grandPrix.format == WeekendFormat.sprint
        ? weekendFormatLabel(l10n, WeekendFormat.sprint)
        : null;
    final String? dateRange = SessionTimePresenter(
      locale: Localizations.localeOf(context).languageCode,
    ).formatDateRange(entry.grandPrix.startDate, entry.grandPrix.endDate);
    final String? location = _joined(<String>[
      ?entry.locality,
      ?entry.country,
    ], ', ');
    final String? venue = _joined(<String>[
      ?entry.circuitName,
      ?location,
    ], ' · ');
    final String round = '${entry.round}';
    final TextStyle meta = GvPrimerTypography.archivo(
      size: 12,
      weight: 540,
      height: 1.2,
    ).copyWith(color: roles.text.secondary);
    final Widget roundLabel = Text(
      l10n.roundLabel(round),
      style: meta.copyWith(
        color: featured ? accent : roles.text.secondary,
        fontWeight: FontWeight.w700,
      ),
    );
    final Widget? date = dateRange == null
        ? null
        : Text(
            dateRange,
            style: GvPrimerTypography.archivo(
              size: featured ? 17 : 13,
              weight: 760,
              height: 1.2,
              width: 94,
              tabularFigures: true,
            ).copyWith(color: roles.text.primary),
          );
    final Widget statuses = GvPrimerRowStatuses(
      statuses: <GvPrimerStatusLabel>[
        GvPrimerStatusLabel(statusLabel, primerEventStatusKind(status)),
        if (sprint != null)
          GvPrimerStatusLabel(sprint, GvPrimerChipKind.context),
      ],
      size: GvPrimerChipSize.small,
    );

    final Widget roundTag = featured
        ? DecoratedBox(
            decoration: ShapeDecoration(
              color: tint,
              shape: const GvLiveryCut(radius: 4),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: roundLabel,
            ),
          )
        : roundLabel;
    final Widget heading = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  roundTag,
                  if (nextLabel != null)
                    Text(
                      nextLabel,
                      style: GvPrimerRowType.kicker.copyWith(color: accent),
                    ),
                  if (!featured) ?date,
                ],
              ),
              const SizedBox(height: 3),
              Text(
                entry.grandPrix.name,
                style: GvPrimerTypography.archivo(
                  size: featured ? 28 : 20,
                  weight: 820,
                  width: 86,
                  height: 1.08,
                ).copyWith(color: roles.text.primary),
              ),
              if (venue != null) ...<Widget>[
                const SizedBox(height: 3),
                Text(venue, style: meta),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            color: tint,
            border: Border.all(color: accent.withValues(alpha: 0.30)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: SizedBox.square(
            dimension: 26,
            child: Center(child: GvPrimerRowChevron(size: 14, color: accent)),
          ),
        ),
      ],
    );
    final Widget link = GvPrimerFocusTarget(
      onActivate: onOpen,
      role: GvPrimerTargetRole.link,
      semanticLabel: l10n.calendarEventSemantics(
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
      ),
      geometry: const GvPrimerFocusGeometry(offset: -3, radius: 14),
      hoverColor: roles.state.hover,
      pressedColor: roles.text.primary.withValues(alpha: 0.12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: GvPrimerLayout.minTarget),
        child: Padding(
          padding: EdgeInsets.fromLTRB(14, featured ? 12 : 9, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ExcludeSemantics(child: heading),
              const SizedBox(height: 6),
              if (featured)
                _FeaturedFacts(
                  date: date,
                  statuses: statuses,
                  artwork: artwork,
                  circuitName: entry.circuitName,
                )
              else
                ExcludeSemantics(child: statuses),
            ],
          ),
        ),
      ),
    );
    return ClipRRect(
      borderRadius: _corners,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: edge),
          borderRadius: _corners,
        ),
        child: ColoredBox(
          color: panel,
          child: Stack(
            children: <Widget>[
              if (featured)
                PositionedDirectional(
                  end: 0,
                  top: 0,
                  bottom: 0,
                  width: 142,
                  child: ClipPath(
                    clipper: const ShapeBorderClipper(
                      shape: GvLiveryCut(edges: GvLiveryCutEdges.leading),
                    ),
                    child: ColoredBox(color: tint),
                  ),
                ),
              link,
            ],
          ),
        ),
      ),
    );
  }

  static String? _joined(List<String> parts, String separator) =>
      parts.isEmpty ? null : parts.join(separator);
}

/// Reserves the same footprint before image availability is known so
/// scrolling and the placement of neighboring rounds remain stable.
class _FeaturedFacts extends StatelessWidget {
  const _FeaturedFacts({
    required this.date,
    required this.statuses,
    required this.artwork,
    required this.circuitName,
  });

  final Widget? date;
  final Widget statuses;
  final MediaImageRequest? artwork;
  final String? circuitName;

  static const double _mapWidth = 136;
  static const double _mapRatio = 640 / 376;

  @override
  Widget build(BuildContext context) {
    final Widget facts = ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (date != null) ...<Widget>[date!, const SizedBox(height: 5)],
          statuses,
        ],
      ),
    );
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth < 304 ||
            MediaQuery.textScalerOf(context).scale(16) > 20) {
          return facts;
        }
        final AppLocalizations l10n = AppLocalizations.of(context);
        return Row(
          children: <Widget>[
            Expanded(child: facts),
            const SizedBox(width: 8),
            SizedBox(
              width: _mapWidth,
              height: _mapWidth / _mapRatio,
              child: artwork != null && circuitName != null
                  ? _CalendarTrackMap(
                      key: ValueKey<String>(artwork!.cacheKey),
                      request: artwork!,
                      label: l10n.circuitLayoutImage(circuitName!),
                    )
                  : null,
            ),
          ],
        );
      },
    );
  }
}

/// Exposes the informative image to assistive technology only once decoded.
class _CalendarTrackMap extends StatefulWidget {
  const _CalendarTrackMap({
    super.key,
    required this.request,
    required this.label,
  });

  final MediaImageRequest request;
  final String label;

  @override
  State<_CalendarTrackMap> createState() => _CalendarTrackMapState();
}

class _CalendarTrackMapState extends State<_CalendarTrackMap> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) => Semantics(
    container: _visible,
    image: _visible ? true : null,
    label: _visible ? widget.label : null,
    child: GvRemoteImage(
      request: widget.request,
      aspectRatio: _FeaturedFacts._mapRatio,
      logicalWidth: _FeaturedFacts._mapWidth,
      fit: BoxFit.contain,
      borderRadius: BorderRadius.zero,
      decorative: true,
      showPlaceholder: false,
      onImageAvailabilityChanged: (bool visible) {
        if (visible != _visible) setState(() => _visible = visible);
      },
    ),
  );
}
