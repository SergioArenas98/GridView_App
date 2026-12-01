import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/media/media_image_loader.dart';
import '../application/season_media_providers.dart';
import '../domain/entities/enums.dart';
import '../domain/entities/media.dart';
import '../domain/entities/season_media.dart';
import '../domain/media/media_presentation.dart';
import '../domain/media/media_slot_policy.dart';
import '../domain/media/media_variant_selector.dart';
import 'media_slot.dart';

// Production season media for the redesigned slots (ADR 0032 D1/D8).
//
// A screen watches the catalog of the season it shows once, in `build`
// ([watchSeasonMediaCatalog]); the lookups below are pure, exact-key reads of
// that catalog. A slot receives only the asset associated with its own season
// and subject, never another season's, team's or round's, and a miss is null:
// the slot's existing placeholder. The review providers keep precedence at
// each call site, so the review harness overrides are unaffected.
//
// Sizing runs through [seasonArtRequest] → `requestForAsset`, with the slot's
// logical size and the real device pixel ratio.

/// [season]'s stored catalog, or null when none is stored yet. Watching it
/// rebuilds the caller after every media commit, and, for a historical
/// season, starts the one on-demand catalog refresh when it is due.
SeasonMediaCatalog? watchSeasonMediaCatalog(WidgetRef ref, int season) {
  // Started and kept alive, but its result never rebuilds the slot.
  ref.watch(
    seasonMediaDemandProvider(season).select((AsyncValue<Object?> _) => 0),
  );
  return ref.watch(seasonMediaCatalogsProvider).value?[season];
}

MediaPresentation? _accepted(
  MediaEntityType type,
  String ownerId,
  List<MediaAsset?> candidates,
  List<MediaCategory> preference,
) => EntityMedia.from(type, ownerId, <MediaAsset>[
  for (final MediaAsset? asset in candidates)
    if (asset != null && asset.entityId == ownerId) asset,
]).preferred(preference);

/// The portrait of [driverId] driving for [constructorId] in [catalog]'s
/// season.
MediaPresentation? catalogDriverPortrait(
  SeasonMediaCatalog? catalog, {
  required String driverId,
  required String constructorId,
}) {
  if (catalog == null) return null;
  return _accepted(MediaEntityType.driver, driverId, <MediaAsset?>[
    catalog.portraitFor(driverId: driverId, constructorId: constructorId),
  ], MediaSlotPolicy.seasonDriverPortrait);
}

/// [constructorId]'s art in [catalog]'s season, by [preference]: the car
/// alone ([MediaSlotPolicy.seasonConstructorCar]) or the car then the logo
/// ([MediaSlotPolicy.seasonTeamRow]). Both come from the same season.
MediaPresentation? catalogConstructorArt(
  SeasonMediaCatalog? catalog, {
  required String constructorId,
  List<MediaCategory> preference = MediaSlotPolicy.seasonConstructorCar,
}) {
  if (catalog == null) return null;
  return _accepted(MediaEntityType.constructor, constructorId, <MediaAsset?>[
    catalog.carFor(constructorId),
    catalog.logoFor(constructorId),
  ], preference);
}

/// The layout of [round] in [catalog]'s season, only when the catalog's
/// asserted circuit equals [circuitId], the round's circuit in local sporting
/// data.
MediaPresentation? catalogGrandPrixLayout(
  SeasonMediaCatalog? catalog, {
  required int round,
  required String circuitId,
}) {
  if (catalog == null) return null;
  return _accepted(MediaEntityType.circuit, circuitId, <MediaAsset?>[
    catalog.layoutFor(round: round, circuitId: circuitId),
  ], MediaSlotPolicy.seasonCircuitLayout);
}

/// The image request for a catalog [asset] in a slot of [logicalWidth]
/// (and optionally [logicalHeight]), through the shared selector. Null when
/// there is no asset or no loadable variant: the slot's placeholder.
MediaImageRequest? seasonArtRequest(
  BuildContext context,
  MediaPresentation? asset, {
  required MediaDisplayRole role,
  required double logicalWidth,
  double? logicalHeight,
  double? intendedAspectRatio,
}) => asset == null
    ? null
    : requestForAsset(
        context,
        asset: asset,
        role: role,
        logicalWidth: logicalWidth,
        logicalHeight: logicalHeight,
        intendedAspectRatio: intendedAspectRatio,
      );
