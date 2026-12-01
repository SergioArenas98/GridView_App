import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/entity_navigation.dart';
import '../../../app/router/route_paths.dart';
import '../../../core/media/media_image_loader.dart';
import '../../../core/theme/gv_team_accent.dart';
import '../../../core/widgets/widgets.dart' show GvPortraitFrame;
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
import '../../shared/presentation/visual_expression.dart';
import '../../standings/presentation/standings_screen.dart'
    show constructorStandingsArtProvider, driverStandingsPortraitsProvider;
import 'widgets/explore_circuit_tile.dart';
import 'widgets/explore_driver_tile.dart';
import 'widgets/explore_team_tile.dart';

MediaImageRequest? _identityArtwork(
  BuildContext context, {
  required EntityMedia? media,
  required MediaEntityType type,
  required String ownerId,
  required List<MediaCategory> preference,
  required Size size,
  bool heightFromAsset = false,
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
    // A portrait is requested at the height its own source needs at that
    // width, never at an assumed full-length figure: a square bust must not
    // be measured as if it were 2.9 times taller than it is, which would skip
    // every adequate variant and fetch the largest file for a small frame.
    logicalHeight: heightFromAsset && (asset.aspectRatio ?? 0) > 0
        ? size.width / asset.aspectRatio!
        : size.height,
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
    final MediaImageRequest? review = constructorId == null
        ? null
        : ref.watch(driverStandingsPortraitsProvider)[(
            season: card.season,
            driverId: card.driverId,
            constructorId: constructorId,
          )];
    final MediaPresentation? seasonPortrait = constructorId == null
        ? null
        : catalogDriverPortrait(
            watchSeasonMediaCatalog(ref, card.season),
            driverId: card.driverId,
            constructorId: constructorId,
          );
    // Review override, then the season catalog, then the driver's own
    // identity portrait; each resolved at the width the frame needs.
    MediaImageRequest? portrait(double width) =>
        review ??
        seasonArtRequest(
          context,
          seasonPortrait,
          role: width > 200 ? MediaDisplayRole.detail : MediaDisplayRole.card,
          logicalWidth: width,
        ) ??
        _identityArtwork(
          context,
          media: card.media,
          type: MediaEntityType.driver,
          ownerId: card.driverId,
          preference: MediaSlotPolicy.driverPortrait,
          size: Size(width, width / GvPortraitFrame.fullLengthAspect),
          heightFromAsset: true,
        );
    return ExploreDriverTile(
      key: ValueKey<String>('explore-driver-${card.driverId}'),
      name: card.name,
      team: EntityFormatter.joinDetails([card.teamName]),
      teamColor: GvTeamAccent.parse(card.teamColor),
      number: number,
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
      portrait: portrait,
      onOpen: () => context.openEntity(
        RoutePaths.driver(card.driverId),
        season: card.season,
      ),
    );
  }
}

/// One team in the Explore teams collection: the car-led discovery card.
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
              // Surnames for every member: consistent and recognisable,
              // where three-letter codes exist for only some drivers.
              .map((TeamLineupMember m) => splitDisplayName(m.name).$2)
              .join(' · ');
    final String? powerUnit = EntityFormatter.joinDetails([card.powerUnit]);
    final String name =
        EntityFormatter.joinDetails([card.shortName]) ?? card.displayName;
    final String? official = EntityFormatter.joinDetails([card.seasonName]);
    // Season context: the official season name and, after a rebrand, the
    // stable identity; then the power unit. Only values that differ.
    final List<String> seasonContext = <String>[
      if (official != null && official != name) official,
      if (card.stableName != name && card.stableName != official)
        card.stableName,
      if (powerUnit != null) '${l10n.fieldPowerUnit} $powerUnit',
    ];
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
          role: MediaDisplayRole.card,
          logicalWidth: ExploreTeamTile.carMaxWidth,
        );
    return ExploreTeamTile(
      key: ValueKey<String>('explore-team-${card.constructorId}'),
      name: name,
      context: seasonContext,
      lineup: lineup,
      teamColor: GvTeamAccent.parse(card.teamColor),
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
      car: car,
      // The stable identity's own mark; a car needs an explicit season.
      logo: _identityArtwork(
        context,
        media: card.media,
        type: MediaEntityType.constructor,
        ownerId: card.constructorId,
        preference: const <MediaCategory>[MediaCategory.logo],
        size: const Size(ExploreTeamTile.logoSize, ExploreTeamTile.logoSize),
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
                role: MediaDisplayRole.card,
                logicalWidth: ExploreCircuitTile.layoutMaxWidth,
              );
    final String? location = EntityFormatter.joinDetails(<String?>[
      card.locality,
      card.country,
    ], separator: ', ');
    final String? length = fmt.kilometres(card.lengthMeters);

    return ExploreCircuitTile(
      key: ValueKey<String>('explore-circuit-${card.circuitId}'),
      name: card.name,
      location: location,
      length: length,
      semanticLabel: _label(<String?>[
        card.name,
        location,
        length,
        event?.name,
      ]),
      layout: layout,
      layoutLabel: l10n.circuitLayoutImage(card.name),
      onOpen: () => context.openEntity(
        RoutePaths.circuit(card.circuitId),
        season: card.season,
      ),
    );
  }
}
