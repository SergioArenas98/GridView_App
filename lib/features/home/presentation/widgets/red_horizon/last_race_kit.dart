import 'package:flutter/material.dart';

import '../../../../../core/theme/gv_team_accent.dart';
import '../../../../../core/theme/red_horizon/red_horizon.dart';
import 'last_race_facts.dart';

/// A parallelogram leaning forward like the strokes of the GridView mark.
/// [lean] is the horizontal run per unit of height.
class BladePainter extends CustomPainter {
  const BladePainter({required this.color, this.lean = .32, this.gradient});

  final Color color;
  final double lean;
  final Gradient? gradient;

  static Path path(Size size, double lean) {
    final run = (lean * size.height).clamp(0.0, size.width);
    return Path()
      ..moveTo(run, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width - run, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..shader = gradient?.createShader(Offset.zero & size);
    canvas.drawPath(path(size, lean), paint);
  }

  @override
  bool shouldRepaint(BladePainter oldDelegate) =>
      color != oldDelegate.color ||
      lean != oldDelegate.lean ||
      gradient != oldDelegate.gradient;
}

/// `R05` on a film-coloured blade: the round, in the cover's colours.
class RoundTag extends StatelessWidget {
  const RoundTag(this.round, {super.key});

  final String round;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: 'Round ${int.tryParse(round) ?? round}',
      child: ExcludeSemantics(
        child: CustomPaint(
          painter: BladePainter(color: p.film),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(9, 3, 10, 3),
            child: Text(
              'R$round',
              style: context.type.label(
                9.5,
                color: p.filmAccent,
                tracking: 1.1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The round tag, the Grand Prix and its dates on one line.
class RaceIdentity extends StatelessWidget {
  const RaceIdentity({super.key, required this.facts, this.size = 14.5});

  final LastRaceFacts facts;
  final double size;

  @override
  Widget build(BuildContext context) {
    final stackDetails = MediaQuery.textScalerOf(context).scale(size) > 20;
    final details = Text(
      facts.contextLine,
      key: const ValueKey<String>('home-race-publication'),
      textAlign: TextAlign.end,
      style: context.type.label(9, tracking: .4),
    );
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              RoundTag(facts.round),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  facts.event.grandPrix.name,
                  style: context.type.body(size, bold: true),
                  maxLines: stackDetails ? null : 1,
                  overflow: stackDetails
                      ? TextOverflow.visible
                      : TextOverflow.ellipsis,
                ),
              ),
              if (!stackDetails && facts.contextLine.isNotEmpty) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * .4,
                  ),
                  child: details,
                ),
              ],
            ],
          ),
          if (stackDetails && facts.contextLine.isNotEmpty) details,
        ],
      ),
    );
  }
}

/// A car number on a team-colour blade.
class NumberBadge extends StatelessWidget {
  const NumberBadge({
    super.key,
    required this.number,
    required this.teamColor,
    this.size = 12.5,
  });

  final String number;
  final Color? teamColor;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Car $number',
    child: ExcludeSemantics(
      child: CustomPaint(
        painter: BladePainter(color: teamColor ?? context.palette.line),
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: size * 2.2),
          child: Padding(
            padding: EdgeInsets.fromLTRB(size * .55, 2, size * .65, 2),
            child: Text(
              number,
              textAlign: TextAlign.center,
              style: context.type
                  .carNumber(
                    size,
                    color: GvTeamAccent.foregroundOn(
                      teamColor ?? context.palette.line,
                    ),
                  )
                  .copyWith(height: 1.12),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The section heading, with the route to the race classification.
class LastRaceTitle extends StatelessWidget {
  const LastRaceTitle({
    super.key,
    this.onFull,
    this.action = 'Full result',
    this.title = 'Last race',
  });

  final VoidCallback? onFull;
  final String action;
  final String title;

  @override
  Widget build(BuildContext context) => SectionTitle(
    title,
    actionKey: const ValueKey<String>('home-latest-result'),
    action: onFull == null ? null : action,
    onTap: onFull,
  );
}

/// Plays once per app session, the first time [id] appears: [builder]
/// receives 0 to 1. Returning to Home later shows it complete, so the motion
/// stays rare. The delay is part of the run, so tests settle without pending
/// timers. With Android animations off it starts complete.
class Entrance extends StatefulWidget {
  const Entrance({
    super.key,
    required this.id,
    required this.builder,
    this.delay = 180,
    this.length = 820,
  });

  final String id;
  final Widget Function(BuildContext context, double t) builder;
  final int delay, length;

  static final Set<String> _played = {};

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.delay + widget.length),
  );
  late final Animation<double> progress = CurvedAnimation(
    parent: controller,
    curve: Interval(widget.delay / (widget.delay + widget.length), 1),
  );
  bool started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    if (MediaQuery.disableAnimationsOf(context) ||
        !Entrance._played.add(widget.id)) {
      controller.value = 1;
    } else {
      controller.forward();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: progress,
    builder: (context, _) => widget.builder(context, progress.value),
  );
}

/// The share of an entrance between [from] and [to], eased.
double phase(
  double t,
  double from,
  double to, [
  Curve curve = Curves.easeOutCubic,
]) => curve.transform(((t - from) / (to - from)).clamp(0.0, 1.0));
