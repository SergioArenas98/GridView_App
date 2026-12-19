import 'package:flutter/material.dart';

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
    final (label, headline, body) = switch (state) {
      ResultState.running => (
        'UNDER WAY',
        s!.name,
        'Session status is confirmed. Live timing is unavailable.',
      ),
      ResultState.scheduled => (
        approach ? 'APPROACHING' : 'SCHEDULED',
        'Scheduled start',
        s == null ? '' : link.when(s.start),
      ),
      ResultState.elapsed => (
        'SCHEDULE ELAPSED',
        'Scheduled start elapsed',
        'The session status has not been confirmed.',
      ),
      ResultState.pending => (
        'PUBLICATION PENDING',
        'Session completed',
        'The classification is awaiting publication.',
      ),
      ResultState.completed => (
        'SESSION COMPLETE',
        'Session completed',
        'This session classification is unavailable.',
      ),
      _ => (
        'NO DATA',
        s == null ? 'Programme unavailable' : stateSentence(f, s),
        s == null ? 'Session information is unavailable for this weekend.' : '',
      ),
    };
    final unavailable =
        s != null &&
        (!s.supportsClassification ||
            (s.type == SessionType.sprint &&
                f.documents.containsKey(SessionType.race)));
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
              Text('Scheduled window', style: type.label(7, tracking: 1)),
              const SizedBox(height: 6),
              DayRail(rows: railRows(link, start, end), lead: countdown),
            ],
            if (body.isNotEmpty &&
                !(unavailable && state == ResultState.pending)) ...[
              const SizedBox(height: 7),
              Text(body, style: type.body(12)),
            ],
            if (state == ResultState.elapsed ||
                state == ResultState.running) ...[
              if (start != null) ...[
                const SizedBox(height: 7),
                Text(
                  'Scheduled start \u00b7 ${link.when(start)}',
                  style: type.body(11, color: p.muted),
                ),
              ],
            ],
            const SizedBox(height: 10),
            if (state == ResultState.pending || state == ResultState.completed)
              const ChequerBand(confirmed: true)
            else if (state == ResultState.elapsed ||
                state == ResultState.unavailable)
              HatchBand(
                text: s == null
                    ? 'PROGRAMME UNAVAILABLE'
                    : unavailable
                    ? 'CLASSIFICATION UNAVAILABLE'
                    : 'CLASSIFICATION UNPUBLISHED',
              ),
            if (unavailable &&
                state != ResultState.completed &&
                state != ResultState.elapsed &&
                state != ResultState.unavailable)
              Text(
                'Classification unavailable for this session.',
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
                child: TextButton(
                  onPressed: onRetry,
                  child: const Text('Retry'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
