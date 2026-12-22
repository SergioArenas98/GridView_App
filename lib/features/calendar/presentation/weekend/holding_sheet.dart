import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import 'state_marks.dart';

class StateSwap extends StatelessWidget {
  const StateSwap({
    super.key,
    required this.state,
    required this.child,
    this.travel = const Offset(0, .035),
  });

  final Object state;
  final Widget child;
  final Offset travel;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSize(
      duration: duration(context, 240),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: duration(context, 240),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topLeft,
          fit: StackFit.passthrough,
          children: [
            for (final outgoing in previous)
              Positioned(
                key: outgoing.key,
                top: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(child: ExcludeSemantics(child: outgoing)),
              ),
            ?current,
          ],
        ),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(begin: travel, end: Offset.zero).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(key: ValueKey(state), child: child),
      ),
    );
  }
}

class LiveDot extends StatelessWidget {
  const LiveDot({
    super.key,
    required this.color,
    required this.rest,
    this.size = 7,
  });

  final Color color, rest;
  final double size;

  @override
  Widget build(BuildContext context) => Pulse(
    builder: (context, t) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Color.lerp(color, rest, t * .8),
        shape: BoxShape.circle,
      ),
    ),
  );
}

class HoldingSheet extends StatelessWidget {
  const HoldingSheet({
    super.key,
    required this.link,
    required this.session,
    this.availabilityTitle,
    this.availabilityMessage,
    this.onRetry,
  });

  final WeekendLink link;
  final WeekendSession? session;
  final String? availabilityTitle, availabilityMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final f = link.facts;
    final s = session;
    final state = s == null ? ResultState.unavailable : f.resultState(s);
    final type = context.type;
    final p = context.palette;
    final start = s?.start;
    final end = s?.end;
    final remaining = start?.difference(f.clock);
    final countdown =
        state == ResultState.scheduled &&
        remaining != null &&
        !remaining.isNegative;
    final approach = countdown && remaining <= const Duration(hours: 1);
    final l10n = AppLocalizations.of(context);
    // GridView publishes race and sprint classifications only: every other
    // session says so plainly instead of implying that its classification is
    // missing or unconfirmed. A sprint without a stored classification reads
    // exactly as a race does (its results are published once classified).
    final raceOnly =
        s != null && s.type != SessionType.race && s.type != SessionType.sprint;
    final shown = raceOnly && state == ResultState.pending
        ? ResultState.completed
        : state;
    final (label, headline, body) = switch (shown) {
      ResultState.running => (
        l10n.weekendHoldingRunningLabel,
        s!.name,
        l10n.weekendHoldingRunningBody,
      ),
      ResultState.scheduled => (
        approach
            ? l10n.weekendHoldingApproachingLabel
            : l10n.weekendHoldingScheduledLabel,
        l10n.weekendHoldingScheduledHeadline,
        s == null ? '' : link.when(s.start),
      ),
      ResultState.elapsed => (
        l10n.weekendHoldingElapsedLabel,
        l10n.weekendHoldingElapsedHeadline,
        raceOnly
            ? l10n.weekendHoldingRaceResultsOnly
            : l10n.weekendHoldingResultsPending,
      ),
      ResultState.pending => (
        l10n.weekendHoldingPendingLabel,
        l10n.weekendHoldingCompletedHeadline,
        l10n.weekendHoldingResultsPending,
      ),
      ResultState.completed => (
        l10n.weekendHoldingCompletedLabel,
        l10n.weekendHoldingCompletedHeadline,
        l10n.weekendHoldingRaceResultsOnly,
      ),
      _ => (
        l10n.weekendHoldingNoDataLabel,
        s == null ? l10n.weekendHoldingProgrammeTitle : stateSentence(f, s),
        s == null ? l10n.weekendHoldingProgrammeBody : '',
      ),
    };
    final band = s == null
        ? l10n.weekendHoldingBandProgramme
        : raceOnly
        ? l10n.weekendHoldingBandRaceOnly
        : shown == ResultState.elapsed
        ? l10n.weekendHoldingBandNotPublished
        : l10n.weekendHoldingBandNoResults;
    return Panel(
      corner: SurfaceCorner.compact,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'R${f.number} \u00b7 ${f.place.toUpperCase()}',
              style: type.label(7, tracking: 1),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (state == ResultState.running) ...[
                  LiveDot(color: p.accent, rest: p.tint),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: type.label(8, color: p.accent, tracking: 1.2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              headline,
              style: type.display(DisplayRole.section).copyWith(fontSize: 22),
            ),
            if (countdown) ...[
              const SizedBox(height: 9),
              ClockFigure(
                segments: preciseSegments(remaining),
                size: 32,
                color: p.accent,
                unitColor: p.muted,
                colons: clockLike(remaining),
              ),
              if (approach) ...[
                const SizedBox(height: 8),
                ApproachPips(left: remaining, ink: p.ink, accent: p.accent),
              ],
            ],
            if ((countdown || state == ResultState.running) &&
                start != null &&
                end != null &&
                end.isAfter(start)) ...[
              const SizedBox(height: 12),
              Text(
                l10n.weekendHoldingScheduledWindow,
                style: type.label(7, tracking: 1),
              ),
              const SizedBox(height: 6),
              DayRail(rows: railRows(link, start, end), lead: countdown),
            ],
            if (body.isNotEmpty) ...[
              const SizedBox(height: 7),
              Text(body, style: type.body(12)),
            ],
            if (shown == ResultState.elapsed ||
                shown == ResultState.running) ...[
              if (start != null) ...[
                const SizedBox(height: 7),
                Text(
                  l10n.weekendHoldingScheduledStartAt(link.when(start)),
                  style: type.body(11, color: p.muted),
                ),
              ],
            ],
            const SizedBox(height: 10),
            if (shown == ResultState.pending || shown == ResultState.completed)
              const ChequerBand(confirmed: true)
            else if (shown == ResultState.elapsed ||
                shown == ResultState.unavailable)
              HatchBand(text: band),
            if (raceOnly &&
                (shown == ResultState.scheduled ||
                    shown == ResultState.running))
              Text(
                l10n.weekendHoldingRaceResultsOnly,
                style: type.body(11, color: p.muted),
              ),
            if (availabilityTitle case final title?) ...[
              const SizedBox(height: 8),
              Text(title, style: type.body(12, bold: true)),
            ],
            if (availabilityMessage case final message?)
              Text(message, style: type.body(11, color: p.muted)),
            if (onRetry != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(onPressed: onRetry, child: Text(l10n.retry)),
              ),
          ],
        ),
      ),
    );
  }
}
