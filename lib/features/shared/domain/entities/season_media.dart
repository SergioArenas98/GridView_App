import 'media.dart';

/// A driver portrait association: [mediaId] is shown for [driverId] while
/// driving for [constructorId] in the catalog's season (ADR 0032 D1).
class SeasonDriverPortraitLink {
  const SeasonDriverPortraitLink({
    required this.driverId,
    required this.constructorId,
    required this.mediaId,
  });

  final String driverId;
  final String constructorId;
  final String mediaId;
}

/// A constructor car or logo association for the catalog's season.
class SeasonConstructorLink {
  const SeasonConstructorLink({
    required this.constructorId,
    required this.mediaId,
  });

  final String constructorId;
  final String mediaId;
}

/// A Grand Prix layout association. [circuitId] is asserted: the layout is
/// shown only when it also equals the round's circuit in local sporting data.
class SeasonGrandPrixLayoutLink {
  const SeasonGrandPrixLayoutLink({
    required this.round,
    required this.circuitId,
    required this.mediaId,
  });

  final int round;
  final String circuitId;
  final String mediaId;
}

/// One season's media catalog: the assets it uses and its contextual
/// associations (ADR 0032 D1). Used both as the write input and the read model.
///
/// The lookups implement **strict context**: a slot receives only the asset
/// associated with its exact key, never another season's, team's or round's.
/// A dormant association (whose subject is absent locally) is simply never
/// asked for.
class SeasonMediaCatalog {
  SeasonMediaCatalog({
    required this.season,
    this.catalogVersion,
    List<MediaAsset> assets = const <MediaAsset>[],
    this.driverPortraits = const <SeasonDriverPortraitLink>[],
    this.constructorCars = const <SeasonConstructorLink>[],
    this.constructorLogos = const <SeasonConstructorLink>[],
    this.grandPrixLayouts = const <SeasonGrandPrixLayoutLink>[],
  }) : assets = List<MediaAsset>.unmodifiable(assets);

  /// The empty catalog of a season with nothing stored.
  factory SeasonMediaCatalog.empty(int season) =>
      SeasonMediaCatalog(season: season);

  final int season;

  /// The server-derived digest, or null for a season with no curated catalog.
  final String? catalogVersion;

  final List<MediaAsset> assets;
  final List<SeasonDriverPortraitLink> driverPortraits;
  final List<SeasonConstructorLink> constructorCars;
  final List<SeasonConstructorLink> constructorLogos;
  final List<SeasonGrandPrixLayoutLink> grandPrixLayouts;

  bool get isEmpty =>
      driverPortraits.isEmpty &&
      constructorCars.isEmpty &&
      constructorLogos.isEmpty &&
      grandPrixLayouts.isEmpty;

  late final Map<String, MediaAsset> _byId = <String, MediaAsset>{
    for (final MediaAsset a in assets) a.id: a,
  };

  late final Map<(String, String), MediaAsset> _portraits =
      <(String, String), MediaAsset>{
        for (final SeasonDriverPortraitLink l in driverPortraits)
          if (_byId[l.mediaId] case final MediaAsset a)
            (l.driverId, l.constructorId): a,
      };

  late final Map<String, MediaAsset> _cars = _constructorMap(constructorCars);
  late final Map<String, MediaAsset> _logos = _constructorMap(constructorLogos);

  late final Map<int, SeasonGrandPrixLayoutLink> _layouts =
      <int, SeasonGrandPrixLayoutLink>{
        for (final SeasonGrandPrixLayoutLink l in grandPrixLayouts) l.round: l,
      };

  Map<String, MediaAsset> _constructorMap(List<SeasonConstructorLink> links) =>
      <String, MediaAsset>{
        for (final SeasonConstructorLink l in links)
          if (_byId[l.mediaId] case final MediaAsset a) l.constructorId: a,
      };

  /// The asset with [id], when this catalog carries it.
  MediaAsset? assetById(String id) => _byId[id];

  /// The portrait of [driverId] driving for [constructorId] in this season.
  MediaAsset? portraitFor({
    required String driverId,
    required String constructorId,
  }) => _portraits[(driverId, constructorId)];

  /// The constructor ids [driverId] has a portrait for in this season.
  Set<String> portraitConstructorsOf(String driverId) => <String>{
    for (final SeasonDriverPortraitLink l in driverPortraits)
      if (l.driverId == driverId && _byId.containsKey(l.mediaId))
        l.constructorId,
  };

  MediaAsset? carFor(String constructorId) => _cars[constructorId];

  MediaAsset? logoFor(String constructorId) => _logos[constructorId];

  /// The layout of [round], only when its asserted circuit equals
  /// [circuitId], the round's circuit in local sporting data.
  MediaAsset? layoutFor({required int round, required String circuitId}) {
    final SeasonGrandPrixLayoutLink? link = _layouts[round];
    if (link == null || link.circuitId != circuitId) return null;
    return _byId[link.mediaId];
  }
}
