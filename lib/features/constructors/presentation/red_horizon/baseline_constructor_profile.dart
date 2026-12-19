import 'package:flutter/material.dart';

import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../shared/domain/entities/entity_profile.dart';
import '../../../shared/domain/entities/enums.dart';
import '../../../shared/domain/entities/season_card.dart';
import '../../../shared/presentation/red_horizon/profile_parts.dart';
import 'constructor_cover.dart';
import 'constructor_facts.dart';

class BaselineConstructorProfile extends StatelessWidget {
  const BaselineConstructorProfile({
    super.key,
    required this.facts,
    required this.openDriver,
    required this.openStandings,
    required this.openWeekend,
    this.notices = const [],
  });

  final ConstructorProfileFacts facts;
  final ValueChanged<TeamLineupMember> openDriver;
  final VoidCallback openStandings;
  final ValueChanged<ConstructorPublishedResult> openWeekend;
  final List<Widget> notices;

  @override
  Widget build(BuildContext context) {
    final standing = facts.profile.standing;
    return SingleChildScrollView(
      key: const ValueKey<String>('team-detail-list'),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(19, 10, 19, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...notices,
                TeamCover(facts),
                const SizedBox(height: 12),
                ProfileChampionship(
                  metrics: [
                    if (standing?.position case final position?)
                      ('P$position', 'Position'),
                    if (standing != null)
                      (facts.format.points(standing.points)!, 'Points'),
                    if (standing?.wins case final wins?) ('$wins', 'Wins'),
                  ],
                  contextLine: profileStandingsLabel(
                    facts.year,
                    standing != null,
                    standing?.provisional,
                  ),
                  standingsKey: const ValueKey<String>('team-standings-link'),
                  openStandings: openStandings,
                ),
                const SizedBox(height: 6),
                _drivers(context),
                const SizedBox(height: 7),
                _results(context),
                _information(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _drivers(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Drivers'),
        Text(
          [
            '${facts.year}',
            if (facts.round case final round?)
              'Round $round'
            else
              'Recorded season entries',
          ].join(' \u00b7 '),
          style: context.type.body(12, color: p.muted),
        ),
        if (facts.drivers.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              facts.round == null
                  ? 'No driver entries saved for this season.'
                  : 'No driver entries confirmed for this round.',
              style: context.type.body(13, color: p.muted),
            ),
          ),
        for (final entry in facts.drivers) _driver(context, entry),
      ],
    );
  }

  Widget _driver(BuildContext context, TeamLineupMember entry) {
    final p = context.palette;
    final flag = profileCountryFlag(entry.countryCode);
    final stint = switch ((entry.startRound, entry.endRound)) {
      (final start?, final end?) when start == end => 'Round $start',
      (final start?, final end?) => 'Rounds $start\u2013$end',
      (final start?, null) => 'From round $start',
      (null, final end?) => 'Through round $end',
      _ => null,
    };
    final detail = [
      if (entry.role == DriverRole.reserve) 'Reserve',
      if (entry.role == DriverRole.test) 'Test driver',
      ?stint,
    ].join(' \u00b7 ');
    return InkWell(
      onTap: () => openDriver(entry),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              ProfileTeamRule(facts.color ?? p.sea),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.name, style: context.type.body(14, bold: true)),
                    if (detail.isNotEmpty)
                      Text(
                        detail,
                        style: context.type.label(10, color: p.muted),
                      ),
                  ],
                ),
              ),
              if (flag.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Text(flag),
                ),
              if (entry.raceNumber case final n?)
                Text('#$n', style: context.type.timing(13)),
              const SizedBox(width: 5),
              Icon(Icons.chevron_right, size: 17, color: p.muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _results(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Recent results'),
        Text(
          facts.resultGroups.isEmpty
              ? 'No published classifications saved for this constructor.'
              : '${facts.year} \u00b7 Saved results, coverage may be partial',
          style: context.type.body(12, color: p.muted),
        ),
        if (facts.resultGroups.isNotEmpty) ...[
          const SizedBox(height: 8),
          Panel(
            corner: SurfaceCorner.compact,
            child: Column(
              children: [
                for (final (index, group)
                    in facts.resultGroups.values.indexed) ...[
                  if (index > 0) Divider(height: 1, color: p.line),
                  for (final (sessionIndex, result) in group.indexed)
                    _session(context, result, sessionIndex == 0),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _session(
    BuildContext context,
    ConstructorPublishedResult result,
    bool primary,
  ) {
    final p = context.palette;
    return InkWell(
      onTap: () => openWeekend(result),
      child: Padding(
        padding: EdgeInsets.fromLTRB(11, primary ? 9 : 5, 9, primary ? 8 : 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 32,
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: primary
                    ? Text(
                        'R${result.round.toString().padLeft(2, '0')}',
                        style: context.type.timing(10, color: p.sea),
                      )
                    : null,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (primary)
                    Text(
                      result.eventName,
                      style: context.type.body(14, bold: true),
                    ),
                  Text(
                    [
                      if (result.session == SessionType.sprint)
                        'Sprint'
                      else
                        facts.raceDate(result) ?? 'Grand Prix',
                      if (result.status == ResultStatus.provisional)
                        'Provisional',
                    ].join(' \u00b7 '),
                    style: context.type.label(10, color: p.muted),
                  ),
                  const SizedBox(height: 4),
                  LayoutBuilder(
                    builder: (context, size) => Wrap(
                      spacing: 16,
                      runSpacing: 3,
                      children: [
                        for (final row in result.entries)
                          SizedBox(
                            width: size.maxWidth >= 270
                                ? (size.maxWidth - 16) / 2
                                : size.maxWidth,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    facts.resultDriverName(
                                      row.driverId,
                                      result.round,
                                      row.driverName,
                                    ),
                                    style: context.type.label(
                                      10,
                                      color: p.muted,
                                    ),
                                  ),
                                ),
                                if (row.points != null)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: Text(
                                      '${facts.format.points(row.points)} pts',
                                      style: context.type.timing(
                                        11,
                                        color: p.muted,
                                      ),
                                    ),
                                  ),
                                Text(
                                  profileResultMark(row),
                                  style: context.type.score(primary ? 16 : 14),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, size: 17, color: p.muted),
          ],
        ),
      ),
    );
  }

  Widget _information(BuildContext context) {
    final p = context.palette;
    final info = facts.profile.seasonEntry;
    final country = facts.profile.constructor.countryCode;
    final fields = [
      if (facts.nationality case final nation?)
        (
          'Nationality',
          [if (facts.flag.isNotEmpty) facts.flag, nation].join('  '),
        )
      else if (country != null)
        (
          'Country',
          [if (facts.flag.isNotEmpty) facts.flag, country].join('  '),
        ),
      if (info?.base case final value?) ('Base', value),
      if (info?.teamPrincipal case final value?) ('Team principal', value),
      if (info?.powerUnit case final value?) ('Power unit', value),
      if (info?.chassis case final value?) ('Chassis', value),
    ];
    if (fields.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Constructor information'),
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
