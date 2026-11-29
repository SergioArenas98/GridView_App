// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'season_media_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SeasonDriverPortraitDto _$SeasonDriverPortraitDtoFromJson(
  Map<String, dynamic> json,
) => _SeasonDriverPortraitDto(
  driverId: json['driverId'] as String,
  constructorId: json['constructorId'] as String,
  mediaId: json['mediaId'] as String,
);

Map<String, dynamic> _$SeasonDriverPortraitDtoToJson(
  _SeasonDriverPortraitDto instance,
) => <String, dynamic>{
  'driverId': instance.driverId,
  'constructorId': instance.constructorId,
  'mediaId': instance.mediaId,
};

_SeasonConstructorMediaDto _$SeasonConstructorMediaDtoFromJson(
  Map<String, dynamic> json,
) => _SeasonConstructorMediaDto(
  constructorId: json['constructorId'] as String,
  mediaId: json['mediaId'] as String,
);

Map<String, dynamic> _$SeasonConstructorMediaDtoToJson(
  _SeasonConstructorMediaDto instance,
) => <String, dynamic>{
  'constructorId': instance.constructorId,
  'mediaId': instance.mediaId,
};

_SeasonGrandPrixLayoutDto _$SeasonGrandPrixLayoutDtoFromJson(
  Map<String, dynamic> json,
) => _SeasonGrandPrixLayoutDto(
  round: (json['round'] as num).toInt(),
  circuitId: json['circuitId'] as String,
  mediaId: json['mediaId'] as String,
);

Map<String, dynamic> _$SeasonGrandPrixLayoutDtoToJson(
  _SeasonGrandPrixLayoutDto instance,
) => <String, dynamic>{
  'round': instance.round,
  'circuitId': instance.circuitId,
  'mediaId': instance.mediaId,
};

_SeasonMediaCatalogDto _$SeasonMediaCatalogDtoFromJson(
  Map<String, dynamic> json,
) => _SeasonMediaCatalogDto(
  season: (json['season'] as num).toInt(),
  catalogVersion: json['catalogVersion'] as String?,
  assets: (json['assets'] as List<dynamic>)
      .map((e) => MediaAssetDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  driverPortraits: (json['driverPortraits'] as List<dynamic>)
      .map((e) => SeasonDriverPortraitDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  constructorCars: (json['constructorCars'] as List<dynamic>)
      .map((e) => SeasonConstructorMediaDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  constructorLogos: (json['constructorLogos'] as List<dynamic>)
      .map((e) => SeasonConstructorMediaDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  grandPrixLayouts: (json['grandPrixLayouts'] as List<dynamic>)
      .map((e) => SeasonGrandPrixLayoutDto.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$SeasonMediaCatalogDtoToJson(
  _SeasonMediaCatalogDto instance,
) => <String, dynamic>{
  'season': instance.season,
  'catalogVersion': instance.catalogVersion,
  'assets': instance.assets,
  'driverPortraits': instance.driverPortraits,
  'constructorCars': instance.constructorCars,
  'constructorLogos': instance.constructorLogos,
  'grandPrixLayouts': instance.grandPrixLayouts,
};
