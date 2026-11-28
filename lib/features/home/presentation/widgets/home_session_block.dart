import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/time/session_time.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../calendar/application/grand_prix_detail_providers.dart'
    show grandPrixCacheProvider;
import '../../../shared/application/providers.dart';
import '../../../shared/domain/entities/grand_prix.dart';
import '../../../shared/domain/entities/grand_prix_view.dart';
import '../../../shared/domain/entities/session.dart';
import '../../../shared/presentation/domain_status.dart';
import '../../application/home_state.dart';
import '../../domain/home_session_focus.dart';
import '../home_formatting.dart';
import '../home_status_kinds.dart';
import 'home_card_style.dart';
import 'home_primer_parts.dart';

/// An ordered window onto the weekend schedule. The focused row opens the
/// full Grand Prix and all clock values follow the app's time preference.
class HomeSessionBlock extends ConsumerWidget {
  const HomeSessionBlock({
    super.key,
    required this.module,
    required this.format,
    required this.onOpen,
  });

  final HomeEventModule module;
  final HomeFormatter format;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GvPrimerRoles roles = context.gvPrimer;
    final HomeSessionFocus? selection = module.sessionFocus;
    final Session? focus = selection?.session;
    String? focusLabel = selection == null
        ? null
        : format.sessionFocusLabel(selection);
    if (selection != null &&
        selection.isNext &&
        module.focus.sessions.length == 1 &&
        !_hasMatchingDetail(ref, selection.session)) {
      focusLabel = l10n.homeNextSessionUnconfirmed;
    }
    final List<Session> window = module.scheduleWindow.isNotEmpty
        ? module.scheduleWindow
        : <Session>[?focus];
    final String deviceZone = ref.watch(deviceTimeZoneLabelProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: <Widget>[
            GvPrimerSectionTitle(l10n.homeSessions),
            HomeReadable(
              child: Text(
                '${l10n.fieldDeviceTimeZone}: $deviceZone',
                style: homeTextStyle(
                  size: 12,
                  height: 1.2,
                  color: roles.text.secondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (window.isEmpty)
          HomeReadable(
            child: Text(
              l10n.homeSessionUnavailable,
              style: homeTextStyle(color: roles.text.secondary),
            ),
          )
        else
          for (final Session session in window)
            _SessionRow(
              key: ValueKey<String>('session-${session.id}'),
              view: HomeSessionView.of(
                session: session,
                module: module,
                format: format,
                l10n: l10n,
                focusLabel: session.id == focus?.id ? focusLabel : null,
              ),
              focused: session.id == focus?.id,
              onOpen: onOpen,
            ),
      ],
    );
  }

  // The Home summary can supply one session without the rest of the weekend.
  // Use the detail snapshot and its sessions from the same cached view, so a
  // detail arriving ahead of the Home update cannot confirm an older row.
  bool _hasMatchingDetail(WidgetRef ref, Session session) {
    final GrandPrixDetailView? detail = ref
        .watch(
          grandPrixCacheProvider((season: module.season, round: module.round)),
        )
        .value;
    if (detail == null || detail.freshness == null) return false;
    final GrandPrix event = detail.grandPrix;
    if (event.id != module.focus.grandPrix.id || event.sessions.length != 1) {
      return false;
    }
    final Session cached = event.sessions.single;
    return cached.id == session.id &&
        cached.startTime == session.startTime &&
        cached.status == session.status;
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({
    super.key,
    required this.view,
    required this.focused,
    required this.onOpen,
  });

  final HomeSessionView view;
  final bool focused;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = context.gvPrimer;
    final bool dark = roles.brightness == Brightness.dark;
    final Color accent = homeLinkColor(roles);
    final TextStyle meta = homeTextStyle(
      size: 12,
      height: 1.2,
      color: roles.text.secondary,
    );
    final Widget? date = view.date == null
        ? null
        : Text(view.date!, style: meta);
    final Widget identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          view.name,
          style: homeTextStyle(
            size: 15,
            weight: focused ? 820 : 650,
            height: 1.15,
            color: roles.text.primary,
          ),
        ),
        const SizedBox(height: 2),
        Wrap(
          spacing: 6,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            if (view.focusLabel case final String label)
              Text(
                label,
                style: meta.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            if (view.statusKind != GvPrimerChipKind.known)
              GvPrimerStatusChip(
                label: view.statusLabel,
                kind: view.statusKind,
                size: GvPrimerChipSize.small,
              )
            else if (view.focusLabel == null)
              Text(view.statusLabel, style: meta),
          ],
        ),
      ],
    );
    Widget timing(TextAlign align) => Column(
      crossAxisAlignment: align == TextAlign.start
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: <Widget>[
        if (view.time case final String time)
          HomeDisplayText(
            time,
            size: 17,
            cap: 29,
            weight: 800,
            height: 1.12,
            tabular: true,
            textAlign: align,
            color: roles.text.primary,
          ),
        if (view.zone case final String zone)
          Text(zone, textAlign: align, style: meta),
        if (view.secondaryTime case final String other)
          Text(other, textAlign: align, style: meta),
      ],
    );
    final Widget content = DecoratedBox(
      decoration: focused
          ? BoxDecoration(
              color: dark ? const Color(0xFF182A3D) : const Color(0xFFE7F1F9),
              border: Border.all(color: accent.withValues(alpha: 0.34)),
              borderRadius: BorderRadius.circular(8),
            )
          : BoxDecoration(
              border: Border(bottom: BorderSide(color: roles.line.subtle)),
            ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: GvPrimerLayout.minTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bool stacked =
                    constraints.maxWidth < 250 ||
                    MediaQuery.textScalerOf(context).scale(15) > 20;
                if (stacked) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      identity,
                      ?date,
                      timing(TextAlign.start),
                    ],
                  );
                }

                return Row(
                  children: <Widget>[
                    if (date != null) ...<Widget>[
                      SizedBox(width: 72, child: date),
                      const SizedBox(width: 8),
                    ],
                    Expanded(flex: 3, child: identity),
                    if (view.time != null) ...<Widget>[
                      const SizedBox(width: 8),
                      Expanded(flex: 2, child: timing(TextAlign.end)),
                    ],
                    const SizedBox(width: 7),
                    SizedBox(
                      width: 25,
                      child: focused ? const HomeChevron() : null,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
    if (!focused) {
      return Semantics(
        container: true,
        label: view.semanticLabel,
        child: ExcludeSemantics(child: content),
      );
    }
    return GvPrimerFocusTarget(
      key: const ValueKey<String>('home-session-focus'),
      onActivate: onOpen,
      role: GvPrimerTargetRole.link,
      semanticLabel: view.semanticLabel,
      child: ExcludeSemantics(child: content),
    );
  }
}

/// One session reduced to plain, already-formatted strings, built from the
/// domain read model per build, assembled so a screen reader hears the label,
/// the session name, its local date and time, then its status.
class HomeSessionView {
  const HomeSessionView({
    required this.name,
    required this.statusLabel,
    required this.statusKind,
    required this.semanticLabel,
    this.focusLabel,
    this.time,
    this.zone,
    this.date,
    this.secondaryTime,
  });

  final String name;
  final String statusLabel;
  final GvPrimerChipKind statusKind;
  final String semanticLabel;

  /// The relevance label on the focused row, when supported by the schedule.
  final String? focusLabel;

  /// The primary clock time, its zone label and its localized date; all
  /// `null` when the session carries no start time.
  final String? time;
  final String? zone;
  final String? date;

  /// The second clock in Both mode, only when it differs; the day is repeated
  /// only when the conversion lands on a different date.
  final String? secondaryTime;

  static HomeSessionView of({
    required Session session,
    required HomeEventModule module,
    required HomeFormatter format,
    required AppLocalizations l10n,
    required String? focusLabel,
  }) {
    final PresentedTime? shown = format.time.present(
      session.startTime,
      eventTimeZone: module.focus.grandPrix.timezone,
    );
    final String name = sessionDisplayName(l10n, session);
    final String status = requiredSessionStatusLabel(l10n, session.status);
    final String? secondary = switch (shown?.secondary) {
      final DisplayedTime other => <String>[
        if (shown!.crossesDay) '${other.dayLabel} ·',
        other.time,
        other.zoneLabel,
      ].join(' '),
      null => null,
    };
    final String? spokenTime = shown == null
        ? null
        : '${shown.primary.dayLabel} · '
              '${shown.primary.time} ${shown.primary.zoneLabel}';
    return HomeSessionView(
      name: name,
      statusLabel: status,
      statusKind: homeSessionStatusKind(session.status),
      focusLabel: focusLabel,
      time: shown?.primary.time,
      zone: shown?.primary.zoneLabel,
      date: shown?.primary.dayLabel,
      secondaryTime: secondary,
      semanticLabel: <String>[
        ?focusLabel,
        name,
        ?spokenTime,
        ?secondary,
        status,
      ].join(', '),
    );
  }
}
