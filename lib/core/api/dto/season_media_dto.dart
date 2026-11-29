import 'package:freezed_annotation/freezed_annotation.dart';

import 'media_dto.dart';

part 'season_media_dto.freezed.dart';
part 'season_media_dto.g.dart';

/// One driver portrait association: the portrait shown for [driverId] while
/// driving for [constructorId] in the catalog's season (ADR 0032 D1).
@freezed
abstract class SeasonDriverPortraitDto with _$SeasonDriverPortraitDto {
  const factory SeasonDriverPortraitDto({
    required String driverId,
    required String constructorId,
    required String mediaId,
  }) = _SeasonDriverPortraitDto;

  factory SeasonDriverPortraitDto.fromJson(Map<String, dynamic> json) =>
      _$SeasonDriverPortraitDtoFromJson(json);
}

/// One constructor car or logo association for the catalog's season.
@freezed
abstract class SeasonConstructorMediaDto with _$SeasonConstructorMediaDto {
  const factory SeasonConstructorMediaDto({
    required String constructorId,
    required String mediaId,
  }) = _SeasonConstructorMediaDto;

  factory SeasonConstructorMediaDto.fromJson(Map<String, dynamic> json) =>
      _$SeasonConstructorMediaDtoFromJson(json);
}

/// One Grand Prix layout association. [circuitId] is asserted: the layout is
/// shown only when it also equals the round's circuit in local data.
@freezed
abstract class SeasonGrandPrixLayoutDto with _$SeasonGrandPrixLayoutDto {
  const factory SeasonGrandPrixLayoutDto({
    required int round,
    required String circuitId,
    required String mediaId,
  }) = _SeasonGrandPrixLayoutDto;

  factory SeasonGrandPrixLayoutDto.fromJson(Map<String, dynamic> json) =>
      _$SeasonGrandPrixLayoutDtoFromJson(json);
}

/// `GET /v1/seasons/{season}/media` (ADR 0032 D1/D3): one season's media
/// assets, reusing [MediaAssetDto] unchanged, and its contextual associations.
///
/// [catalogVersion] is `null` only for the empty catalog of a season with no
/// curated catalog. An explicitly curated empty catalog carries a version.
/// Decoding is tolerant of additive fields, as for every DTO; the semantic
/// rules live in `season_media_contract.dart`.
@freezed
abstract class SeasonMediaCatalogDto with _$SeasonMediaCatalogDto {
  const factory SeasonMediaCatalogDto({
    required int season,
    String? catalogVersion,
    required List<MediaAssetDto> assets,
    required List<SeasonDriverPortraitDto> driverPortraits,
    required List<SeasonConstructorMediaDto> constructorCars,
    required List<SeasonConstructorMediaDto> constructorLogos,
    required List<SeasonGrandPrixLayoutDto> grandPrixLayouts,
  }) = _SeasonMediaCatalogDto;

  factory SeasonMediaCatalogDto.fromJson(Map<String, dynamic> json) =>
      _$SeasonMediaCatalogDtoFromJson(json);
}
