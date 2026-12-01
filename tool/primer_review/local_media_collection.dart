// Review-harness access to the operator's LOCAL candidate media (never bundled).
//
// The external media workspace (GRIDVIEW_MEDIA_WORKSPACE, outside Git) holds a
// season catalog and its variants built by
// `evaluation/2026-collection/build-local-media.ts` from the importer's pending
// drafts with the repository's own processing. This file only reads them:
//
// - the catalog goes through the production DTO, contract check and mapper,
//   then into the harness's [FakeSeasonMediaRepository], so every slot selects
//   its variant through the real catalog lookups and `requestForAsset`;
// - [LocalMediaLoader] answers only `https://media.review.invalid/...` URLs, from
//   files in the workspace. Nothing is fetched, cached on a device or copied
//   into the repository.
//
// Rights are NOT evaluated for these images; they are for local visual review
// only and must never be committed, bundled or published.
import 'dart:convert';
import 'dart:io';

import 'package:gridview/core/api/dto/season_media_dto.dart';
import 'package:gridview/core/media/media_image_loader.dart';
import 'package:gridview/core/media/media_load_outcome.dart';
import 'package:gridview/features/shared/data/mappers/season_media_mapper.dart';
import 'package:gridview/features/shared/data/remote/season_media_contract.dart';
import 'package:gridview/features/shared/domain/entities/season_media.dart';

import '../../test/support/fake_season_media_repository.dart';

const String localMediaHost = 'media.review.invalid';

/// One driver seat or team or round of the workspace identity snapshot.
typedef LocalSeat = ({String driverId, String name, String constructorId});
typedef LocalRound = ({int round, String name, String circuitId});

class LocalMediaCollection {
  LocalMediaCollection._(this.root, this.catalog, this.identity);

  /// The collection under `$GRIDVIEW_MEDIA_WORKSPACE`, or null when the
  /// variable is unset (the captures then skip).
  static LocalMediaCollection? fromEnvironment({int season = 2026}) {
    final String? workspace = Platform.environment['GRIDVIEW_MEDIA_WORKSPACE'];
    if (workspace == null || workspace.isEmpty) return null;
    final Directory root = Directory(
      '$workspace/evaluation/$season-collection/local-media',
    );
    final File catalogFile = File('${root.path}/season-$season-media.json');
    if (!catalogFile.existsSync()) {
      throw StateError(
        'No local catalog at ${catalogFile.path}; run build-local-media.ts.',
      );
    }
    final Map<String, dynamic> body =
        jsonDecode(catalogFile.readAsStringSync()) as Map<String, dynamic>;
    final SeasonMediaCatalogDto dto = SeasonMediaCatalogDto.fromJson(
      body['data'] as Map<String, dynamic>,
    );
    final List<String> problems = seasonMediaCatalogProblems(
      dto,
      season: season,
    );
    if (problems.isNotEmpty) {
      throw StateError('Local catalog violates the contract: $problems');
    }
    final Map<String, dynamic> identity =
        jsonDecode(File('$workspace/identity/$season.json').readAsStringSync())
            as Map<String, dynamic>;
    return LocalMediaCollection._(
      root,
      seasonMediaCatalogFromDto(dto),
      identity,
    );
  }

  final Directory root;
  final SeasonMediaCatalog catalog;
  final Map<String, dynamic> identity;

  FakeSeasonMediaRepository get repository => FakeSeasonMediaRepository(
    <int, SeasonMediaCatalog>{catalog.season: catalog},
  );

  LocalMediaLoader get loader => LocalMediaLoader(root);

  String _name(String list, String idKey, String id, String field) =>
      (identity[list] as List<dynamic>).cast<Map<String, dynamic>>().firstWhere(
            (Map<String, dynamic> e) => '${e[idKey]}' == id,
            orElse: () => <String, dynamic>{field: id},
          )[field]
          as String;

  /// The seats the catalog has a portrait for, in catalog order.
  List<LocalSeat> get portraitSeats => <LocalSeat>[
    for (final SeasonDriverPortraitLink l in catalog.driverPortraits)
      (
        driverId: l.driverId,
        name: _name('drivers', 'driverId', l.driverId, 'fullName'),
        constructorId: l.constructorId,
      ),
  ];

  List<String> get carTeams => <String>[
    for (final SeasonConstructorLink l in catalog.constructorCars)
      l.constructorId,
  ];

  String teamName(String constructorId) =>
      _name('constructors', 'constructorId', constructorId, 'name');

  /// The rounds the catalog has a layout for, with their calendar names.
  List<LocalRound> get layoutRounds => <LocalRound>[
    for (final SeasonGrandPrixLayoutLink l in catalog.grandPrixLayouts)
      (
        round: l.round,
        name: _name('calendar', 'round', '${l.round}', 'name'),
        circuitId: l.circuitId,
      ),
  ];
}

/// Serves `https://media.review.invalid/<object key>` from [root]; refuses
/// every other URL exactly as the production URL policy would.
class LocalMediaLoader implements MediaImageLoader {
  LocalMediaLoader(this.root);

  final Directory root;
  final List<String> missing = <String>[];

  File? _file(MediaImageRequest request) {
    final Uri uri = Uri.parse(request.url);
    if (uri.scheme != 'https' || uri.host != localMediaHost) return null;
    final File file = File('${root.path}${uri.path}');
    if (!file.existsSync()) {
      missing.add(uri.path);
      return null;
    }
    return file;
  }

  @override
  Future<File?> cached(MediaImageRequest request) async => _file(request);

  @override
  Future<MediaLoadOutcome> load(MediaImageRequest request) async {
    final File? file = _file(request);
    return file == null
        ? const MediaLoadFailed(MediaFailureKind.rejectedUrl)
        : MediaLoaded(file: file, fromCache: true);
  }
}
