import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/media/media_image_loader.dart';
import '../../../../core/theme/red_horizon/cover_wordmark.dart';
import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../../core/time/session_time.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shared/domain/entities/calendar_entry.dart';
import '../../../shared/domain/entities/enums.dart';
import '../../../shared/domain/entities/session.dart';
import '../../../shared/presentation/domain_status.dart';
import '../../application/home_state.dart';
import '../home_formatting.dart';

/// Red Horizon's cover travels into a pinned race bar as the page scrolls.
class RedHorizonCover extends SliverPersistentHeaderDelegate {
  const RedHorizonCover({
    required this.state,
    required this.format,
    required this.top,
    required this.expanded,
    required this.compact,
    required this.clock,
    required this.unconfirmedNext,
    required this.onOpen,
    required this.onSettings,
    required this.onAppearance,
    this.artwork,
  });

  final HomeReady state;
  final HomeFormatter format;
  final double top, expanded, compact;
  final DateTime Function() clock;
  final bool unconfirmedNext;
  final VoidCallback onOpen, onSettings, onAppearance;
  final MediaImageRequest? artwork;

  @override
  double get maxExtent => expanded;

  @override
  double get minExtent => compact;

  @override
  bool shouldRebuild(RedHorizonCover oldDelegate) => true;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final p = context.palette;
    final l10n = format.l10n;
    final event = state.event.focus.grandPrix;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final progress = (shrinkOffset / (expanded - compact)).clamp(0.0, 1.0);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final motion = reduced
        ? (progress < .5 ? 0.0 : 1.0)
        : Curves.easeInOutCubic.transform(progress);
    final expandedOpacity = (1 - progress * 2.8).clamp(0.0, 1.0);
    final compactOpacity = ((progress - .55) / .45).clamp(0.0, 1.0);
    final name = event.name;
    final meta = <String>[
      ?format.locationLine(
        CalendarEntry(grandPrix: event, circuit: state.event.focus.circuit),
      ),
      ?format.compactDateRange(event.startDate, event.endDate),
    ].join(' · ');
    final selected = state.event.sessionFocus;
    final session = selected?.session;
    final shown = format.time.present(
      session?.startTime,
      eventTimeZone: event.timezone,
    );
    String time(DisplayedTime time) =>
        '${time.dayLabel} · ${time.time} ${time.zoneLabel}';
    final titleStyle = context.type.display(
      DisplayRole.hero,
      color: coverWhite,
    );
    final titleParts = RegExp(r'^(.+) (Grand Prix)$').firstMatch(name);
    final title = titleParts?.group(1) ?? name;
    final expandedTitleStyle = titleStyle.copyWith(fontSize: 88, height: .90);
    final measure = TextPainter(
      text: TextSpan(text: title, style: expandedTitleStyle),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final room = math.max(1.0, MediaQuery.sizeOf(context).width - 38);
    final fittedHeight = measure.height * math.min(1.0, room / measure.width);
    measure.dispose();
    final titleTop = math.max(
      72 * textScale,
      math.min(
        expanded * .34 - top,
        expanded -
            top -
            fittedHeight -
            (state.event.focus.sessions.length > 1 ? 185 : 145) * textScale,
      ),
    );
    final status = requiredEventStatusLabel(l10n, event.status);
    final showContext =
        event.status != EventStatus.unknown ||
        event.hasResults ||
        event.startDate != null ||
        selected?.isNext == true ||
        selected?.isLive == true;
    final focusLabel = unconfirmedNext
        ? l10n.homeNextSessionUnconfirmed
        : selected == null
        ? null
        : format.sessionFocusLabel(selected);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: top > 0
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle(
              statusBarIconBrightness: p.isDark
                  ? Brightness.light
                  : Brightness.dark,
            ),
      child: Material(
        key: const ValueKey<String>('home-dynamic-cover'),
        color: p.film,
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              ExcludeSemantics(
                child: CustomPaint(painter: _CoverPlanes(p.film, p.filmAccent)),
              ),
              if (event.circuitId == 'miami')
                ExcludeSemantics(
                  child: Image.asset(
                    'assets/branding/red-horizon-miami.webp',
                    fit: BoxFit.cover,
                    alignment: Alignment(0, lerpDouble(0, .6, motion)!),
                    color: p.film.withValues(alpha: .47),
                    colorBlendMode: BlendMode.darken,
                  ),
                ),
              if (artwork case final request?)
                PositionedDirectional(
                  top: top + 60,
                  end: 12,
                  width: 224,
                  child: _CoverFade(
                    opacity: expandedOpacity * .4,
                    child: GvRemoteImage(
                      request: request,
                      aspectRatio: request.aspectRatio ?? 16 / 9,
                      logicalWidth: 224,
                      fit: BoxFit.contain,
                      showPlaceholder: false,
                      decorative: true,
                    ),
                  ),
                ),
              PositionedDirectional(
                top: top + 5,
                start: 17,
                end: 12,
                child: _CoverFade(
                  opacity: expandedOpacity,
                  child: HorizonHomeControls(
                    subtitle: <String>[
                      l10n.seasonLabel('${state.seasonYear}'),
                      '·',
                      l10n.roundLabel('${event.round}'),
                      if (state.season?.roundCount case final count?)
                        '/ $count',
                      if (event.format == WeekendFormat.sprint)
                        '· ${l10n.weekendFormatSprint}',
                    ].join(' '),
                    onSettings: onSettings,
                    onAppearance: onAppearance,
                  ),
                ),
              ),
              PositionedDirectional(
                top: lerpDouble(top + titleTop, top + 8, motion),
                start: 19,
                end: lerpDouble(19, 62, motion),
                child: Semantics(
                  header: true,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        title,
                        semanticsLabel: name,
                        maxLines: 1,
                        style: expandedTitleStyle.copyWith(
                          fontSize: lerpDouble(88, 29, motion),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                top: top + titleTop + fittedHeight + 3,
                start: 19,
                end: 19,
                child: _CoverFade(
                  opacity: expandedOpacity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (titleParts != null)
                        Text(
                          titleParts.group(2)!,
                          style: context.type
                              .display(DisplayRole.grandPrix, color: coverWhite)
                              .copyWith(fontSize: 24),
                        ),
                      if (showContext)
                        Text(
                          format.heroTitle(state.phase),
                          style: context.type.control(14, color: p.filmAccent),
                        ),
                      if (event.status == EventStatus.inProgress)
                        Text(
                          l10n.homeRaceWeekend,
                          style: context.type.label(11, color: coverSoft),
                        ),
                      if (meta.isNotEmpty)
                        Text(
                          meta,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.type.body(12, color: coverSoft),
                        ),
                      if (event.status != EventStatus.upcoming &&
                          event.status != EventStatus.scheduled)
                        Text(
                          selected?.isLive == true ? l10n.homeLiveNow : status,
                          style: context.type.label(11, color: coverSoft),
                        ),
                    ],
                  ),
                ),
              ),
              PositionedDirectional(
                start: 19,
                end: 19,
                bottom: 12,
                child: _CoverFade(
                  opacity: expandedOpacity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (state.event.focus.sessions.length > 1)
                        _WeekendTimeline(state.event, format),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Semantics(
                              button: session != null,
                              onTap: session == null ? null : onOpen,
                              label: session == null
                                  ? null
                                  : [
                                      ?focusLabel,
                                      sessionDisplayName(l10n, session),
                                      if (shown != null) time(shown.primary),
                                      if (shown?.secondary
                                          case final secondary?)
                                        time(secondary),
                                      requiredSessionStatusLabel(
                                        l10n,
                                        session.status,
                                      ),
                                    ].join(', '),
                              excludeSemantics: session != null,
                              child: InkWell(
                                key: session == null
                                    ? null
                                    : const ValueKey<String>(
                                        'home-session-focus',
                                      ),
                                onTap: session == null ? null : onOpen,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 48,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (session != null) ...[
                                        if (focusLabel != null)
                                          Text(
                                            focusLabel,
                                            style: context.type.label(
                                              11,
                                              color: p.filmAccent,
                                            ),
                                          ),
                                        Text(
                                          sessionDisplayName(l10n, session),
                                          style: context.type.label(
                                            11,
                                            color: p.filmAccent,
                                          ),
                                        ),
                                        if (shown != null) ...[
                                          Text(
                                            time(shown.primary),
                                            style: context.type.timing(
                                              16,
                                              color: coverWhite,
                                            ),
                                          ),
                                          if (shown.secondary
                                              case final second?)
                                            Text(
                                              time(second),
                                              style: context.type.timing(
                                                11,
                                                color: coverSoft,
                                              ),
                                            ),
                                        ] else
                                          Text(
                                            l10n.homeSessionUnavailable,
                                            style: context.type.body(
                                              12,
                                              color: coverSoft,
                                            ),
                                          ),
                                        if (session.startTime case final start?
                                            when selected!.isNext &&
                                                !unconfirmedNext)
                                          _Countdown(
                                            start: start,
                                            clock: clock,
                                          ),
                                        if (selected!.isLive)
                                          Text(
                                            requiredSessionStatusLabel(
                                              l10n,
                                              session.status,
                                            ),
                                            style: context.type.label(
                                              11,
                                              color: p.filmAccent,
                                            ),
                                          ),
                                      ] else
                                        Text(
                                          l10n.homeSessionUnavailable,
                                          style: context.type.body(
                                            12,
                                            color: coverSoft,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Flexible(
                            child: TextButton(
                              key: const ValueKey<String>('home-hero-open'),
                              onPressed: onOpen,
                              style: TextButton.styleFrom(
                                foregroundColor: coverWhite,
                                minimumSize: const Size.square(48),
                              ),
                              child: Text(
                                l10n.homeOpenGrandPrix,
                                textAlign: TextAlign.end,
                                style: context.type.control(
                                  12,
                                  color: coverWhite,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              PositionedDirectional(
                start: 19,
                end: 12,
                top: top + 38 * textScale,
                child: _CoverFade(
                  opacity: compactOpacity,
                  child: Text(
                    shown == null
                        ? l10n.roundLabel('${event.round}')
                        : '${_sessionCode(session!)} · ${time(shown.primary)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.timing(12, color: coverSoft),
                  ),
                ),
              ),
              PositionedDirectional(
                top: top + 4,
                end: 8,
                child: _CoverFade(
                  opacity: compactOpacity,
                  child: IconButton(
                    key: const ValueKey<String>('home-compact-weekend'),
                    tooltip: l10n.homeOpenGrandPrix,
                    onPressed: onOpen,
                    icon: Icon(
                      Icons.arrow_forward_rounded,
                      color: p.filmAccent,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HorizonHomeControls extends StatelessWidget {
  const HorizonHomeControls({
    super.key,
    this.subtitle,
    required this.onSettings,
    required this.onAppearance,
  });

  final String? subtitle;
  final VoidCallback onSettings, onAppearance;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FittedBox(fit: BoxFit.scaleDown, child: CoverWordmark()),
              if (subtitle case final text?)
                Text(
                  text.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.type.label(10, color: coverSoft),
                ),
            ],
          ),
        ),
        IconButton(
          key: const ValueKey<String>('home-settings'),
          tooltip: l10n.settingsOpen,
          onPressed: onSettings,
          icon: const Icon(Icons.settings_outlined, color: coverWhite),
          style: IconButton.styleFrom(minimumSize: const Size.square(48)),
        ),
        IconButton(
          tooltip: p.isDark ? l10n.settingsThemeLight : l10n.settingsThemeDark,
          onPressed: onAppearance,
          icon: Icon(
            p.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            color: coverWhite,
          ),
          style: IconButton.styleFrom(
            minimumSize: const Size.square(48),
            backgroundColor: coverWhite.withValues(alpha: .10),
            shape: RoundedRectangleBorder(
              borderRadius: SurfaceCorner.button.circular,
            ),
          ),
        ),
      ],
    );
  }
}

class _CoverFade extends StatelessWidget {
  const _CoverFade({required this.opacity, required this.child});
  final double opacity;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (opacity == 0) return const SizedBox.shrink();
    return IgnorePointer(
      ignoring: opacity < .5,
      child: ExcludeSemantics(
        excluding: opacity < .5,
        child: Opacity(opacity: opacity, child: child),
      ),
    );
  }
}

String _sessionCode(Session session) => switch (session.type) {
  SessionType.practice1 => 'FP1',
  SessionType.practice2 => 'FP2',
  SessionType.practice3 => 'FP3',
  SessionType.sprintQualifying => 'SQ',
  SessionType.sprint => 'SPR',
  SessionType.qualifying => 'Q',
  SessionType.race => 'GP',
  SessionType.unknown => '',
};

class _WeekendTimeline extends StatelessWidget {
  const _WeekendTimeline(this.module, this.format);
  final HomeEventModule module;
  final HomeFormatter format;

  @override
  Widget build(BuildContext context) {
    final sessions = module.focus.sessions;
    final labels = [
      for (final session in sessions)
        [
          sessionDisplayName(format.l10n, session),
          if (format.time.present(
                session.startTime,
                eventTimeZone: module.focus.grandPrix.timezone,
              )
              case final time?)
            '${time.primary.dayLabel} ${time.primary.time} ${time.primary.zoneLabel}',
          requiredSessionStatusLabel(format.l10n, session.status),
        ].join(', '),
    ];
    final focus = sessions.indexWhere(
      (s) => s.id == module.sessionFocus?.session.id,
    );
    return Semantics(
      label: '${format.l10n.homeSessions}. ${labels.join('. ')}',
      child: ExcludeSemantics(
        child: CustomPaint(
          painter: _TimelineRule(
            sessions.map((s) => s.status).toList(),
            focus,
            context.palette.filmAccent,
          ),
          child: Row(
            children: [
              for (final (index, session) in sessions.indexed)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 23),
                    child: Text(
                      _sessionCode(session),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: context.type.label(
                        10,
                        color: index == focus
                            ? context.palette.filmAccent
                            : coverSoft,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Equal slots communicate programme order even when exact chronology is absent.
class _TimelineRule extends CustomPainter {
  const _TimelineRule(this.statuses, this.focus, this.accent);
  final List<SessionStatus> statuses;
  final int focus;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    const axis = 11.0;
    canvas.drawLine(
      const Offset(0, axis),
      Offset(size.width, axis),
      Paint()..color = coverWhite.withValues(alpha: .26),
    );
    for (final (index, status) in statuses.indexed) {
      final x = size.width * (index + .5) / statuses.length;
      final selected = index == focus;
      canvas.drawLine(
        Offset(x, axis - 6),
        Offset(x, axis + 6),
        Paint()
          ..color = coverWhite.withValues(
            alpha: status == SessionStatus.completed ? .46 : .8,
          ),
      );
      if (selected) {
        canvas.save();
        canvas.translate(x, axis);
        canvas.rotate(math.pi / 4);
        canvas.drawRect(
          const Rect.fromLTWH(-4, -4, 8, 8),
          Paint()..color = accent,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_TimelineRule oldDelegate) =>
      focus != oldDelegate.focus ||
      accent != oldDelegate.accent ||
      !listEquals(statuses, oldDelegate.statuses);
}

class _CoverPlanes extends CustomPainter {
  const _CoverPlanes(this.film, this.accent);
  final Color film, accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(.78, -.30),
          radius: 1.2,
          colors: [Color.lerp(film, accent, .24)!, film],
        ).createShader(rect),
    );
    for (var i = 0; i < 4; i++) {
      final x = size.width * (.64 + i * .12);
      canvas.drawPath(
        Path()
          ..moveTo(x, 0)
          ..lineTo(x + size.width * .15, 0)
          ..lineTo(x - size.width * .43, size.height)
          ..lineTo(x - size.width * .58, size.height)
          ..close(),
        Paint()..color = accent.withValues(alpha: .032 + i * .011),
      );
    }
  }

  @override
  bool shouldRepaint(_CoverPlanes oldDelegate) =>
      film != oldDelegate.film || accent != oldDelegate.accent;
}

class _Countdown extends StatefulWidget {
  const _Countdown({required this.start, required this.clock});
  final DateTime start;
  final DateTime Function() clock;

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  Timer? _timer;

  void _schedule() {
    _timer?.cancel();
    final remaining = widget.start.difference(widget.clock());
    if (remaining.isNegative) return;
    _timer = Timer(
      remaining < const Duration(minutes: 1)
          ? remaining + const Duration(seconds: 1)
          : const Duration(minutes: 1),
      () {
        if (!widget.start.isAfter(widget.clock())) {
          setState(() {});
          return;
        }
        setState(_schedule);
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(_Countdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.start != widget.start) _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.start.difference(widget.clock());
    if (left <= Duration.zero) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final text = left.inDays >= 2
        ? l10n.horizonCountdownDays(left.inDays)
        : l10n.horizonCountdownTime(left.inHours, left.inMinutes.remainder(60));
    return Text(
      text,
      style: context.type.timing(11, color: context.palette.filmAccent),
    );
  }
}
