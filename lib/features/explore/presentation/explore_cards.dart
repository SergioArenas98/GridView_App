import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/entity_navigation.dart';
import '../../../app/router/route_paths.dart';
import '../../../core/media/media_image_loader.dart';
import '../../../core/theme/gv_team_accent.dart';
import '../../../l10n/app_localizations.dart';
import '../../calendar/presentation/calendar_screen.dart'
    show calendarCircuitArtProvider;
import '../../shared/domain/entities/enums.dart';
import '../../shared/domain/entities/season_card.dart';
import '../../shared/domain/media/media_presentation.dart';
import '../../shared/domain/media/media_slot_policy.dart';
import '../../shared/domain/media/media_variant_selector.dart';
import '../../shared/presentation/entity_formatting.dart';
import '../../shared/presentation/media_slot.dart';
import '../../shared/presentation/season_media_art.dart';
import '../../standings/presentation/standings_screen.dart'
    show constructorStandingsArtProvider, driverStandingsPortraitsProvider;
import 'widgets/explore_entity_row.dart';

MediaImageRequest? _identityArtwork(
  BuildContext context, {
  required EntityMedia? media,
  required MediaEntityType type,
  required String ownerId,
  required List<MediaCategory> preference,
  required Size size,
}) {
  final MediaPresentation? asset = media?.preferred(preference);
  if (asset == null || asset.entityType != type || asset.ownerId != ownerId) {
    return null;
  }
  return requestForAsset(
    context,
    asset: asset,
    role: MediaDisplayRole.thumbnail,
    logicalWidth: size.width,
    logicalHeight: size.height,
  );
}

/// Retain the spoken standings context without taking space on the card face.
List<String> _spokenStanding(
  AppLocalizations l10n,
  EntityFormatter fmt, {
  required int? position,
  required double? points,
}) {
  final String? shown = fmt.points(points);
  return <String>[
    if (position != null) l10n.standingsPositionSemantics('$position'),
    if (shown != null) l10n.standingsPointsSemantics(shown),
  ];
}

/// The row's accessible name: the present parts, comma-separated.
String _label(List<String?> parts) =>
    EntityFormatter.joinDetails(parts, separator: ', ') ?? '';

EntityFormatter _formatter(BuildContext context) => EntityFormatter(
  Localizations.localeOf(context).toString(),
  AppLocalizations.of(context),
);

/// One driver in the Explore drivers collection.
class ExploreDriverCardRow extends ConsumerWidget {
  const ExploreDriverCardRow({super.key, required this.card});

  final SeasonDriverCard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final EntityFormatter fmt = _formatter(context);
    final String? number = fmt.count(card.raceNumber);
    final String? nationality = EntityFormatter.joinDetails([card.nationality]);
    final String? constructorId = card.constructorId;
    final MediaImageRequest? portrait = constructorId == null
        ? null
        : ref.watch(driverStandingsPortraitsProvider)[(
                season: card.season,
                driverId: card.driverId,
                constructorId: constructorId,
              )] ??
              seasonArtRequest(
                context,
                catalogDriverPortrait(
                  watchSeasonMediaCatalog(ref, card.season),
                  driverId: card.driverId,
                  constructorId: constructorId,
                ),
                role: MediaDisplayRole.thumbnail,
                logicalWidth: ExploreCardKind.driver.artSize.width,
                logicalHeight: ExploreCardKind.driver.artSize.height,
              );
    return ExploreEntityRow(
      key: ValueKey<String>('explore-driver-${card.driverId}'),
      name: card.name,
      subtitle: EntityFormatter.joinDetails([card.teamName]),
      supportingText: nationality,
      figure: number,
      accent: GvTeamAccent.parse(card.teamColor),
      semanticLabel: _label(<String?>[
        card.name,
        card.teamName,
        if (number != null) '${l10n.fieldNumber} $number',
        nationality,
        ..._spokenStanding(
          l10n,
          fmt,
          position: card.position,
          points: card.points,
        ),
      ]),
      media:
          portrait ??
          _identityArtwork(
            context,
            media: card.media,
            type: MediaEntityType.driver,
            ownerId: card.driverId,
            preference: MediaSlotPolicy.driverPortrait,
            size: ExploreCardKind.driver.artSize,
          ),
      onOpen: () => context.openEntity(
        RoutePaths.driver(card.driverId),
        season: card.season,
      ),
    );
  }
}

/// One team in the Explore teams collection.
class ExploreTeamCardRow extends ConsumerWidget {
  const ExploreTeamCardRow({super.key, required this.card});

  final SeasonTeamCard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final EntityFormatter fmt = _formatter(context);
    // A compact line-up summary from the derived participation entries.
    final String? lineup = card.lineup.isEmpty
        ? null
        : card.lineup
              .map((TeamLineupMember m) => m.shortCode ?? m.name)
              .join(' · ');
    final String? powerUnit = EntityFormatter.joinDetails([card.powerUnit]);
    final String name =
        EntityFormatter.joinDetails([card.shortName]) ?? card.displayName;
    final MediaImageRequest? car =
        ref.watch(constructorStandingsArtProvider)[(
          season: card.season,
          constructorId: card.constructorId,
        )] ??
        seasonArtRequest(
          context,
          catalogConstructorArt(
            watchSeasonMediaCatalog(ref, card.season),
            constructorId: card.constructorId,
            preference: MediaSlotPolicy.seasonTeamRow,
          ),
          role: MediaDisplayRole.thumbnail,
          logicalWidth: ExploreCardKind.team.artSize.width,
          logicalHeight: ExploreCardKind.team.artSize.height,
        );
    return ExploreEntityRow(
      key: ValueKey<String>('explore-team-${card.constructorId}'),
      name: name,
      supportingText: powerUnit ?? lineup,
      supportingLabel: powerUnit != null
          ? l10n.fieldPowerUnit
          : lineup == null
          ? null
          : l10n.teamLineupSection,
      accent: GvTeamAccent.parse(card.teamColor),
      kind: ExploreCardKind.team,
      semanticLabel: _label(<String?>[
        card.displayName,
        ..._spokenStanding(
          l10n,
          fmt,
          position: card.position,
          points: card.points,
        ),
        if (powerUnit != null) '${l10n.fieldPowerUnit} $powerUnit',
        for (final TeamLineupMember driver in card.lineup) driver.name,
      ]),
      media:
          car ??
          _identityArtwork(
            context,
            media: card.media,
            type: MediaEntityType.constructor,
            ownerId: card.constructorId,
            // The production read model supplies a stable team mark. A car
            // needs an explicit matching season via the review catalogue.
            preference: const <MediaCategory>[MediaCategory.logo],
            size: ExploreCardKind.team.artSize,
          ),
      onOpen: () => context.openEntity(
        RoutePaths.constructor(card.constructorId),
        season: card.season,
      ),
    );
  }
}

/// One circuit in the Explore circuits collection.
class ExploreCircuitCardRow extends ConsumerWidget {
  const ExploreCircuitCardRow({super.key, required this.card});

  final SeasonCircuitCard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final EntityFormatter fmt = _formatter(context);

    final RelatedGrandPrixSummary? event = card.relatedGrandPrix;
    // The stable circuit media read model cannot identify a layout edition.
    // Calendar's verified map catalogue keys each review map by exact edition.
    final MediaImageRequest? layout =
        event == null || event.season != card.season
        ? null
        : ref.watch(calendarCircuitArtProvider)[(
                season: event.season,
                round: event.round,
                circuitId: card.circuitId,
              )] ??
              seasonArtRequest(
                context,
                catalogGrandPrixLayout(
                  watchSeasonMediaCatalog(ref, event.season),
                  round: event.round,
                  circuitId: card.circuitId,
                ),
                role: MediaDisplayRole.thumbnail,
                logicalWidth: ExploreCardKind.circuit.artSize.width,
                logicalHeight: ExploreCardKind.circuit.artSize.height,
              );
    final String? location = EntityFormatter.joinDetails(<String?>[
      card.locality,
      card.country,
    ], separator: ', ');
    final String? length = fmt.kilometres(card.lengthMeters);

    return ExploreEntityRow(
      key: ValueKey<String>('explore-circuit-${card.circuitId}'),
      name: card.name,
      subtitle: location,
      figure: length,
      kind: ExploreCardKind.circuit,
      semanticLabel: _label(<String?>[
        card.name,
        location,
        length,
        event?.name,
      ]),
      media: layout,
      artLabel: l10n.circuitLayoutImage(card.name),
      onOpen: () => context.openEntity(
        RoutePaths.circuit(card.circuitId),
        season: card.season,
      ),
    );
  }
}
