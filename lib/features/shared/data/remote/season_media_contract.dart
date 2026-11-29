import '../../../../core/api/dto/media_dto.dart';
import '../../../../core/api/dto/season_media_dto.dart';

/// The `catalogVersion` grammar: `sha256:` and 64 lower-case hex digits.
final RegExp _catalogVersion = RegExp(r'^sha256:[0-9a-f]{64}$');

/// The media version grammar of the rights register: `v` and digits.
final RegExp _mediaVersion = RegExp(r'^v[0-9]+$');

/// What each association list requires of the asset it names.
const Map<String, ({String entityType, String category})> _rules =
    <String, ({String entityType, String category})>{
      'driverPortraits': (entityType: 'driver', category: 'portrait'),
      'constructorCars': (entityType: 'constructor', category: 'car'),
      'constructorLogos': (entityType: 'constructor', category: 'logo'),
      'grandPrixLayouts': (entityType: 'circuit', category: 'circuit_layout'),
    };

/// The semantic contract problems of a decoded season media catalog that was
/// requested for [season] (ADR 0032 D1/D3), as `path code` strings. Empty when
/// the catalog is acceptable.
///
/// The same rules as the edge API's `seasonMediaCatalogProblems`, minus the
/// asset eligibility details the publisher already guarantees, and minus the
/// digest recomputation (the server owns the version). A catalog with any
/// problem must be treated as an invalid response and never partly applied:
///
/// - the payload's season is the requested season;
/// - `catalogVersion` is `null` only when every list is empty, and otherwise
///   has the digest grammar;
/// - asset ids and association natural keys are unique;
/// - every association names an asset of the right entity type, subject and
///   category, and every asset is referenced;
/// - every asset version has the register grammar.
List<String> seasonMediaCatalogProblems(
  SeasonMediaCatalogDto catalog, {
  required int season,
}) {
  final List<String> problems = <String>[];
  void add(String path, String code) => problems.add('$path $code');

  if (catalog.season != season) add('season', 'season-mismatch');

  final bool empty =
      catalog.assets.isEmpty &&
      catalog.driverPortraits.isEmpty &&
      catalog.constructorCars.isEmpty &&
      catalog.constructorLogos.isEmpty &&
      catalog.grandPrixLayouts.isEmpty;
  final String? version = catalog.catalogVersion;
  if (version == null) {
    if (!empty) add('catalogVersion', 'null-version-not-empty');
  } else if (!_catalogVersion.hasMatch(version)) {
    add('catalogVersion', 'catalog-version-format');
  }

  final Map<String, MediaAssetDto> assets = <String, MediaAssetDto>{};
  for (int i = 0; i < catalog.assets.length; i++) {
    final MediaAssetDto asset = catalog.assets[i];
    if (assets.containsKey(asset.id)) {
      add('assets[$i]', 'duplicate-asset');
      continue;
    }
    assets[asset.id] = asset;
    if (!_mediaVersion.hasMatch(asset.version)) {
      add('assets[$i].version', 'asset-version');
    }
  }

  final Set<String> referenced = <String>{};
  void check(String list, int index, String subject, String id) {
    final ({String entityType, String category}) rule = _rules[list]!;
    final MediaAssetDto? asset = assets[id];
    if (asset == null) {
      add('$list[$index].mediaId', 'missing-asset');
      return;
    }
    referenced.add(id);
    if (asset.entityType != rule.entityType || asset.entityId != subject) {
      add('$list[$index].mediaId', 'entity-mismatch');
    }
    if (asset.category != rule.category) {
      add('$list[$index].mediaId', 'category-mismatch');
    }
  }

  void unique(String list, List<String> keys) {
    final Set<String> seen = <String>{};
    for (int i = 0; i < keys.length; i++) {
      if (!seen.add(keys[i])) add('$list[$i]', 'duplicate-association');
    }
  }

  unique('driverPortraits', <String>[
    for (final SeasonDriverPortraitDto p in catalog.driverPortraits)
      '${p.driverId}|${p.constructorId}',
  ]);
  for (int i = 0; i < catalog.driverPortraits.length; i++) {
    final SeasonDriverPortraitDto p = catalog.driverPortraits[i];
    check('driverPortraits', i, p.driverId, p.mediaId);
  }
  for (final String list in <String>['constructorCars', 'constructorLogos']) {
    final List<SeasonConstructorMediaDto> links = list == 'constructorCars'
        ? catalog.constructorCars
        : catalog.constructorLogos;
    unique(list, <String>[
      for (final SeasonConstructorMediaDto l in links) l.constructorId,
    ]);
    for (int i = 0; i < links.length; i++) {
      check(list, i, links[i].constructorId, links[i].mediaId);
    }
  }
  unique('grandPrixLayouts', <String>[
    for (final SeasonGrandPrixLayoutDto l in catalog.grandPrixLayouts)
      '${l.round}',
  ]);
  for (int i = 0; i < catalog.grandPrixLayouts.length; i++) {
    final SeasonGrandPrixLayoutDto l = catalog.grandPrixLayouts[i];
    if (l.round < 1) add('grandPrixLayouts[$i].round', 'range');
    check('grandPrixLayouts', i, l.circuitId, l.mediaId);
  }

  for (int i = 0; i < catalog.assets.length; i++) {
    final MediaAssetDto asset = catalog.assets[i];
    if (identical(assets[asset.id], asset) && !referenced.contains(asset.id)) {
      add('assets[$i]', 'unreferenced-asset');
    }
  }
  return problems;
}
