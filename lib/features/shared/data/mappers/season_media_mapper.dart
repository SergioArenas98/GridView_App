import '../../../../core/api/dto/season_media_dto.dart';
import '../../domain/entities/season_media.dart';
import 'media_mapper.dart';

/// Maps a contract-checked season media catalog DTO to the domain catalog.
///
/// Callers run `seasonMediaCatalogProblems` first: this mapper performs no
/// semantic validation of its own.
SeasonMediaCatalog seasonMediaCatalogFromDto(
  SeasonMediaCatalogDto dto,
) => SeasonMediaCatalog(
  season: dto.season,
  catalogVersion: dto.catalogVersion,
  assets: dto.assets.map(mediaAssetFromDto).toList(),
  driverPortraits: <SeasonDriverPortraitLink>[
    for (final SeasonDriverPortraitDto p in dto.driverPortraits)
      SeasonDriverPortraitLink(
        driverId: p.driverId,
        constructorId: p.constructorId,
        mediaId: p.mediaId,
      ),
  ],
  constructorCars: <SeasonConstructorLink>[
    for (final SeasonConstructorMediaDto l in dto.constructorCars)
      SeasonConstructorLink(constructorId: l.constructorId, mediaId: l.mediaId),
  ],
  constructorLogos: <SeasonConstructorLink>[
    for (final SeasonConstructorMediaDto l in dto.constructorLogos)
      SeasonConstructorLink(constructorId: l.constructorId, mediaId: l.mediaId),
  ],
  grandPrixLayouts: <SeasonGrandPrixLayoutLink>[
    for (final SeasonGrandPrixLayoutDto l in dto.grandPrixLayouts)
      SeasonGrandPrixLayoutLink(
        round: l.round,
        circuitId: l.circuitId,
        mediaId: l.mediaId,
      ),
  ],
);
