import 'package:flutter/material.dart';

import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../shared/domain/entities/entity_profile.dart';
import '../../../shared/domain/entities/enums.dart';
import '../../../shared/presentation/red_horizon/profile_parts.dart';
import 'profile_facts.dart';

class BaselineDriverProfile extends StatelessWidget {
  const BaselineDriverProfile({
    super.key,
    required this.facts,
    required this.openWeekend,
    required this.openStandings,
    required this.openConstructor,
    required this.openDriver,
    this.notices = const [],
  });

  final DriverProfileFacts facts;
  final ValueChanged<DriverPublishedResult> openWeekend;
  final VoidCallback openStandings;
  final VoidCallback? openConstructor;
  final ValueChanged<String> openDriver;
  final List<Widget> notices;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final number = facts.number;
    final team = facts.teamColor ?? p.sea;
    final standing = facts.profile.standing;
    final metrics = [
      if (standing?.position case final position?) ('P$position', 'Position'),
      if (standing != null) (facts.format.points(standing.points)!, 'Points'),
      if (standing?.wins case final wins?) ('$wins', 'Wins'),
    ];
    final identityLine = [
      ?facts.country,
      if (number != null) 'CAR $number',
    ].join(' / ');
    return SingleChildScrollView(
      key: const ValueKey('driver-detail-list'),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(19, 10, 19, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...notices,
                ClipRRect(
                  borderRadius: SurfaceCorner.feature.circular,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(painter: _ProfileLines(team, p)),
                      ),
                      if (number != null)
                        Positioned(
                          top: 0,
                          right: 12,
                          bottom: 0,
                          child: ExcludeSemantics(
                            child: Center(
                              child: Text(
                                number,
                                textScaler: TextScaler.noScaling,
                                style: context.type.carNumber(
                                  number.length == 1 ? 224 : 169,
                                  color: team.withValues(alpha: .34),
                                ),
                              ),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 19, 18, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (identityLine.isNotEmpty)
                              Text(
                                identityLine,
                                style: context.type.label(
                                  10,
                                  color: const Color(0xffb9d1da),
                                  tracking: 1.35,
                                ),
                              ),
                            SizedBox(height: number == null ? 16 : 57),
                            Semantics(
                              header: true,
                              child: Text(
                                facts.coverName,
                                style: context.type.display(
                                  DisplayRole.identity,
                                  color: const Color(0xfffaf3e6),
                                ),
                              ),
                            ),
                            if (facts.affiliation?.teamName
                                case final teamName?) ...[
                              const SizedBox(height: 11),
                              Row(
                                children: [
                                  ProfileTeamRule(team),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      facts.active != null
                                          ? teamName
                                          : '$teamName \u00b7 Last recorded',
                                      style: context.type.body(
                                        13,
                                        color: const Color(0xfff0eee7),
                                        bold: true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ProfileChampionship(
                  metrics: metrics,
                  contextLine: profileStandingsLabel(
                    facts.season,
                    standing != null,
                    standing?.provisional,
                  ),
                  standingsKey: const ValueKey<String>('driver-standings-link'),
                  openStandings: openStandings,
                ),
                const SizedBox(height: 7),
                _recent(context),
                if (facts.affiliation?.teamName != null) _team(context),
                _information(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _recent(BuildContext context) {
    final p = context.palette;
    final rounds = facts.resultGroups;
    final markStyle = context.type.score(19);
    final pointsStyle = context.type.timing(12, color: p.muted);
    final markWidth = profileTextColumnWidth(context, [
      for (final d in facts.profile.recentResults) (resultMark(d), markStyle),
    ]);
    final pointsWidth = profileTextColumnWidth(context, [
      for (final d in facts.profile.recentResults)
        if (d.row.points case final value?)
          ('${facts.format.points(value)} pts', pointsStyle),
    ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Recent results'),
        Text(
          rounds.isEmpty
              ? 'No published classifications saved for this driver.'
              : '${facts.season} \u00b7 Saved results, coverage may be partial',
          style: context.type.body(12, color: p.muted),
        ),
        if (rounds.isNotEmpty) ...[
          const SizedBox(height: 8),
          Panel(
            corner: SurfaceCorner.compact,
            child: Column(
              children: [
                for (final group in rounds.entries) ...[
                  if (group.key != rounds.keys.first)
                    Divider(height: 1, color: p.line),
                  for (final (index, drive) in group.value.indexed)
                    Builder(
                      builder: (context) {
                        final primary = index == 0;
                        return InkWell(
                          onTap: () => openWeekend(drive),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: primary ? 48 : 40,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(11, 7, 9, 7),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 32,
                                    child: Text(
                                      primary
                                          ? 'R${roundNumber(drive.round)}'
                                          : '',
                                      style: context.type.timing(
                                        10,
                                        color: p.sea,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (primary)
                                          Text(
                                            drive.eventName,
                                            style: context.type.body(
                                              14,
                                              bold: true,
                                            ),
                                          ),
                                        Text(
                                          [
                                            if (drive.session ==
                                                SessionType.sprint)
                                              'Sprint'
                                            else
                                              facts.raceDate(drive) ??
                                                  'Grand Prix',
                                            if (drive.status ==
                                                ResultStatus.provisional)
                                              'Provisional',
                                          ].join(' \u00b7 '),
                                          style: context.type.label(
                                            10,
                                            color: p.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  SizedBox(
                                    width: pointsWidth,
                                    child: Text(
                                      drive.row.points == null
                                          ? ''
                                          : '${facts.format.points(drive.row.points!)} pts',
                                      style: pointsStyle,
                                      textAlign: TextAlign.end,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: markWidth,
                                    child: Text(
                                      resultMark(drive),
                                      style: markStyle,
                                      textAlign: TextAlign.end,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.chevron_right,
                                    size: 17,
                                    color: p.muted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _team(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          facts.active == null ? 'Last recorded team' : 'Team',
          action: 'Constructor',
          onTap: openConstructor,
        ),
        Text(
          [
            facts.affiliation!.teamName!,
            if (facts.lineupRound case final round?)
              'Round ${roundNumber(round)}',
          ].join(' \u00b7 '),
          style: context.type.body(13, color: p.muted),
        ),
        for (final mate in facts.teammates)
          InkWell(
            onTap: () => openDriver(mate.driver.id),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 32),
                child: Row(
                  children: [
                    ProfileTeamRule(facts.teamColor ?? p.sea),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mate.driver.fullName,
                            style: context.type.body(14, bold: true),
                          ),
                          Text(
                            'Teammate',
                            style: context.type.label(10, color: p.muted),
                          ),
                        ],
                      ),
                    ),
                    if (mate.entry.raceNumber case final number?)
                      Text('#$number', style: context.type.timing(13)),
                    const SizedBox(width: 5),
                    const Icon(Icons.chevron_right, size: 17),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _information(BuildContext context) {
    final p = context.palette;
    final driver = facts.profile.driver;
    final fields = [
      if (driver.nationality case final national?)
        (
          'Nationality',
          [if (facts.flag.isNotEmpty) facts.flag, national].join('  '),
        )
      else if (facts.country case final code?)
        ('Country', [if (facts.flag.isNotEmpty) facts.flag, code].join('  ')),
      if (facts.active?.entry.shortCode ?? driver.shortCode case final code?)
        ('Abbreviation', code),
      if (facts.birth case final birth?) ('Born', birth),
      if (driver.placeOfBirth case final place?) ('Place of birth', place),
      if (driver.permanentNumber case final n?) ('Permanent number', '#$n'),
    ];
    if (fields.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Driver information'),
        for (final (label, value) in fields)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: p.line.withValues(alpha: .65)),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: context.type.body(12, color: p.muted),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    value,
                    style: context.type.body(13, bold: true),
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ProfileLines extends CustomPainter {
  const _ProfileLines(this.team, this.palette);

  final Color team;
  final MeridianPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            palette.film,
            Color.lerp(palette.film, palette.raisedSurface, .22)!,
            Color.alphaBlend(
              Color.lerp(team, palette.rim, .60)!.withValues(alpha: .27),
              palette.film,
            ),
          ],
        ).createShader(rect),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..color = Color.lerp(team, palette.rim, .45)!.withValues(alpha: .23)
      ..strokeWidth = .7;
    for (var i = 0; i < 10; i++) {
      final lead = i * 12.0;
      final path = Path()
        ..moveTo(size.width * .31 + lead, -22)
        ..cubicTo(
          size.width * .34 + lead,
          size.height * .57,
          size.width * .78 + lead,
          size.height * .25,
          size.width * .98 + lead,
          size.height + 5,
        );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_ProfileLines oldDelegate) =>
      oldDelegate.team != team || oldDelegate.palette != palette;
}
