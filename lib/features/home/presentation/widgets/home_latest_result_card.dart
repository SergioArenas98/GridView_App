import 'package:flutter/material.dart';

import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shared/domain/entities/enums.dart';
import '../../../shared/presentation/domain_status.dart';
import '../../application/home_state.dart';
import '../../domain/home_race_winner.dart';
import '../home_formatting.dart';
import '../home_status_kinds.dart';
import 'home_card_style.dart';
import 'home_primer_parts.dart';

/// The latest completed Grand Prix, read alongside its cached race winner.
///
/// Result enrichment stays strictly additive:
/// - a winner is shown only when the read model resolved one from an already
///   cached **race** classification; a sprint winner is never substituted;
/// - a cached classification that named no resolvable winner says "Winner
///   unavailable"; with no cached classification the section says whether a
///   classified result exists to open, or that none is available;
/// - the classification's own status is shown with the event status, so
///   nothing is called final unless the stored status says so. The one
///   exception is a completed event whose stored classification is final:
///   there "Final" alone says both (the approved reference shows a single
///   indicator), so the "Completed" chip is not repeated. Any other pairing
///   (unknown, postponed or cancelled events; provisional, unavailable or
///   unknown classifications; no cached classification) keeps both facts.
///
/// Home never requests a result document to fill this in.
class HomeLatestResultCard extends StatelessWidget {
  const HomeLatestResultCard({
    super.key,
    required this.module,
    required this.format,
    required this.onOpen,
    this.hasTicker = false,
  });

  final HomeLatestResultModule module;
  final HomeFormatter format;
  final VoidCallback onOpen;
  final bool hasTicker;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final EventStatus status = module.event.grandPrix.status;
    final HomeRaceWinner? winner = module.winner;
    final ResultStatus? resultStatus = module.resultStatus;
    final bool showEventStatus = !homeFinalResultCoversEvent(
      status,
      resultStatus,
    );
    final String meta = <String>[
      l10n.roundLabel('${module.round}'),
      ?format.locationLine(module.event),
      ?format.dateRange(
        module.event.grandPrix.startDate,
        module.event.grandPrix.endDate,
      ),
    ].join(' · ');
    final TextStyle small = context.type.body(13, color: context.palette.muted);
    final Widget event = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          header: true,
          child: HomeReadable(
            child: Text(
              module.event.grandPrix.name,
              style: context.type.body(16, bold: true),
            ),
          ),
        ),
        const SizedBox(height: 4),
        HomeReadable(child: Text(meta, style: small)),
      ],
    );
    final Widget outcome = winner == null
        ? HomeReadable(
            child: Text(
              resultStatus != null
                  ? l10n.homeWinnerUnavailable
                  : _uncachedResultMessage(l10n),
              style: small,
            ),
          )
        : MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l10n.homeWinnerLabel, style: small),
                const SizedBox(height: 3),
                HomeReadable(
                  child: Text(
                    winner.name,
                    style: context.type.body(16, bold: true),
                  ),
                ),
                if (winner.teamName case final String team)
                  Text(team, style: small),
              ],
            ),
          );

    return HomeStretchedLink(
      key: const ValueKey<String>('home-latest-result'),
      onOpen: onOpen,
      ringGeometry: GvPrimerFocusGeometry.leaderRow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            key: const ValueKey<String>('home-latest-result-head'),
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: <Widget>[
                Semantics(
                  header: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.homeLatestResult,
                      key: const ValueKey<String>('home-latest-result-title'),
                      style: context.type.display(DisplayRole.section),
                    ),
                  ),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    if (showEventStatus)
                      GvPrimerStatusChip(
                        label: requiredEventStatusLabel(l10n, status),
                        kind: homeEventStatusKind(status),
                      ),
                    if (resultStatus != null)
                      GvPrimerStatusChip(
                        label: resultStatusLabel(l10n, resultStatus),
                        kind: homeResultStatusKind(resultStatus),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Panel(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (hasTicker && winner != null)
                    event
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        if (constraints.maxWidth < 272 ||
                            MediaQuery.textScalerOf(context).scale(16) > 21) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              event,
                              const SizedBox(height: 10),
                              outcome,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(flex: 6, child: event),
                            const SizedBox(width: 14),
                            Expanded(flex: 4, child: outcome),
                          ],
                        );
                      },
                    ),
                  HomeCardAction(l10n.homeOpenGrandPrix),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// With no classification cached: a published classified result exists
  /// (open the Grand Prix to read it), or no result is available.
  String _uncachedResultMessage(AppLocalizations l10n) =>
      module.event.grandPrix.hasResults
      ? l10n.homeResultNotLoaded
      : l10n.homeResultUnavailable;
}
