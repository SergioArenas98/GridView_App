import 'package:gridview/core/api/dto/season_media_dto.dart';
import 'package:gridview/core/api/envelope/api_response.dart';
import 'package:gridview/features/shared/data/remote/remote_result.dart';
import 'package:gridview/features/shared/domain/entities/enums.dart';
import 'package:gridview/features/shared/domain/entities/media.dart';
import 'package:gridview/features/shared/domain/entities/season_media.dart';

import 'fixtures.dart';
import 'media_fixtures.dart';

/// Synthetic season media catalog fixtures (ADR 0032). Every URL is on the
/// reserved test host; nothing resembles real Formula 1 media.

const String kCatalogDigestA =
    'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const String kCatalogDigestB =
    'sha256:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const String kCatalogDigestEmpty =
    'sha256:eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

/// A catalog asset of [entityType]/[entityId]/[category] at [version]. The
/// variant URLs embed the version, so a correction changes the descriptor.
MediaAsset catalogAsset(
  String id, {
  required MediaEntityType entityType,
  required String entityId,
  required MediaCategory category,
  String version = 'v1',
  String attribution = 'GridView synthetic fixture',
}) {
  final String owner = switch (entityType) {
    MediaEntityType.driver => 'drivers',
    MediaEntityType.constructor => 'constructors',
    MediaEntityType.circuit => 'circuits',
    _ => 'other',
  };
  return MediaAsset(
    id: id,
    entityType: entityType,
    entityId: entityId,
    category: category,
    format: MediaFormat.webp,
    version: version,
    aspectRatio: 1,
    attribution: attribution,
    license: 'GridView-owned synthetic fixture',
    fallbackCategory: category.wire,
    variants: MediaVariants(
      thumbnail: variant(
        testMediaUrl(owner, id, version, 'thumbnail'),
        width: 160,
        height: 160,
      ),
      card: variant(
        testMediaUrl(owner, id, version, 'card'),
        width: 480,
        height: 480,
      ),
    ),
  );
}

MediaAsset portraitOf(String id, String driverId, {String version = 'v1'}) =>
    catalogAsset(
      id,
      entityType: MediaEntityType.driver,
      entityId: driverId,
      category: MediaCategory.portrait,
      version: version,
    );

MediaAsset carOf(String id, String constructorId, {String version = 'v1'}) =>
    catalogAsset(
      id,
      entityType: MediaEntityType.constructor,
      entityId: constructorId,
      category: MediaCategory.car,
      version: version,
    );

MediaAsset logoOf(String id, String constructorId, {String version = 'v1'}) =>
    catalogAsset(
      id,
      entityType: MediaEntityType.constructor,
      entityId: constructorId,
      category: MediaCategory.logo,
      version: version,
    );

MediaAsset layoutOf(String id, String circuitId, {String version = 'v1'}) =>
    catalogAsset(
      id,
      entityType: MediaEntityType.circuit,
      entityId: circuitId,
      category: MediaCategory.circuitLayout,
      version: version,
    );

/// A populated synthetic catalog: one portrait, one car, one logo and one
/// layout, with an overridable shared layout asset.
SeasonMediaCatalog populatedCatalog(
  int season, {
  String catalogVersion = kCatalogDigestA,
  MediaAsset? layout,
}) {
  final MediaAsset portrait = portraitOf(
    'test-driver-team-a-$season-portrait',
    'test-driver',
  );
  final MediaAsset car = carOf('test-team-a-car-$season', 'test-team-a');
  final MediaAsset logo = logoOf('test-team-a-logo', 'test-team-a');
  final MediaAsset track =
      layout ?? layoutOf('test-circuit-layout', 'test-circuit');
  return SeasonMediaCatalog(
    season: season,
    catalogVersion: catalogVersion,
    assets: <MediaAsset>[portrait, car, logo, track],
    driverPortraits: <SeasonDriverPortraitLink>[
      SeasonDriverPortraitLink(
        driverId: 'test-driver',
        constructorId: 'test-team-a',
        mediaId: portrait.id,
      ),
    ],
    constructorCars: <SeasonConstructorLink>[
      SeasonConstructorLink(constructorId: 'test-team-a', mediaId: car.id),
    ],
    constructorLogos: <SeasonConstructorLink>[
      SeasonConstructorLink(constructorId: 'test-team-a', mediaId: logo.id),
    ],
    grandPrixLayouts: <SeasonGrandPrixLayoutLink>[
      SeasonGrandPrixLayoutLink(
        round: 1,
        circuitId: 'test-circuit',
        mediaId: track.id,
      ),
    ],
  );
}

/// The M3 contract fixtures under `services/edge-api/test/fixtures/api/v1`.
const String kMediaPopulated = 'media/season-populated.json';
const String kMediaNoCuratedCatalog = 'media/season-no-curated-catalog.json';
const String kMediaCuratedEmpty = 'media/season-curated-empty.json';

/// A `200` for `GET /v1/seasons/{season}/media` built from a contract fixture.
///
/// [season] rewrites both the payload and meta season; the publication fields
/// can be overridden to model a later release, and [edit] mutates the decoded
/// `data` map (to fabricate a correction, a conflict or an invalid payload).
RemoteResult<SeasonMediaCatalogDto> seasonMediaModified({
  String fixture = kMediaPopulated,
  int season = 2026,
  String? generatedAt,
  String? sourceUpdatedAt,
  String? staleAfter,
  String? etag,
  void Function(Map<String, dynamic> data)? edit,
}) {
  final Map<String, dynamic> json = loadFixture(fixture);
  final Map<String, dynamic> data = json['data'] as Map<String, dynamic>;
  final Map<String, dynamic> meta = json['meta'] as Map<String, dynamic>;
  data['season'] = season;
  meta['season'] = season;
  if (generatedAt != null) meta['generatedAt'] = generatedAt;
  if (sourceUpdatedAt != null) meta['sourceUpdatedAt'] = sourceUpdatedAt;
  if (staleAfter != null) meta['staleAfter'] = staleAfter;
  edit?.call(data);
  final ApiResponse<SeasonMediaCatalogDto> parsed =
      ApiResponse.parse<SeasonMediaCatalogDto>(
        json,
        (Object? d) =>
            SeasonMediaCatalogDto.fromJson(d! as Map<String, dynamic>),
      );
  return RemoteModified<SeasonMediaCatalogDto>(
    data: parsed.data,
    meta: parsed.meta,
    etag: etag ?? 'W/"media-$season-${meta['generatedAt']}"',
    requestId: parsed.meta.requestId,
  );
}
