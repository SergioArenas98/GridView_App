import 'package:flutter_test/flutter_test.dart';

import 'package:gridview/core/api/dto/media_dto.dart';
import 'package:gridview/core/api/dto/season_media_dto.dart';
import 'package:gridview/core/api/envelope/api_response.dart';
import 'package:gridview/features/shared/data/remote/season_media_contract.dart';

import '../support/fixtures.dart';

SeasonMediaCatalogDto _decode(String file) => ApiResponse.parse(
  loadFixture(file),
  (Object? d) => SeasonMediaCatalogDto.fromJson(d! as Map<String, dynamic>),
).data;

Map<String, dynamic> _data(String file) =>
    Map<String, dynamic>.from(loadFixture(file)['data'] as Map);

void main() {
  group('SeasonMediaCatalogDto decoding', () {
    test('decodes the populated catalog, reusing MediaAssetDto', () {
      final SeasonMediaCatalogDto catalog = _decode(
        'media/season-populated.json',
      );
      expect(catalog.season, 2026);
      expect(catalog.catalogVersion, matches(RegExp(r'^sha256:[0-9a-f]{64}$')));
      expect(catalog.assets, isNotEmpty);
      expect(catalog.assets.first.variants.card, isNotNull);
      // A mid-season transfer: one driver, two constructors.
      expect(
        catalog.driverPortraits.map((p) => p.constructorId).toSet(),
        hasLength(2),
      );
      expect(catalog.constructorCars, hasLength(1));
      expect(catalog.constructorLogos, hasLength(1));
      expect(catalog.grandPrixLayouts.map((l) => l.round), <int>[3, 9]);
      expect(seasonMediaCatalogProblems(catalog, season: 2026), isEmpty);
    });

    test(
      'distinguishes the null-version catalog from the curated empty one',
      () {
        final SeasonMediaCatalogDto none = _decode(
          'media/season-no-curated-catalog.json',
        );
        final SeasonMediaCatalogDto curated = _decode(
          'media/season-curated-empty.json',
        );
        expect(none.catalogVersion, isNull);
        expect(curated.catalogVersion, isNotNull);
        for (final SeasonMediaCatalogDto c in <SeasonMediaCatalogDto>[
          none,
          curated,
        ]) {
          expect(c.assets, isEmpty);
          expect(c.driverPortraits, isEmpty);
          expect(seasonMediaCatalogProblems(c, season: 2026), isEmpty);
        }
      },
    );

    test('ignores additive fields, as every DTO does', () {
      final Map<String, dynamic> data = _data('media/season-populated.json')
        ..['futureField'] = 1;
      expect(SeasonMediaCatalogDto.fromJson(data).season, 2026);
    });

    test('rejects structurally invalid payloads', () {
      final Map<String, dynamic> missing = _data('media/season-populated.json')
        ..remove('assets');
      expect(
        () => SeasonMediaCatalogDto.fromJson(missing),
        throwsA(isA<TypeError>()),
      );
      final Map<String, dynamic> wrongType = _data(
        'media/season-populated.json',
      )..['season'] = '2026';
      expect(
        () => SeasonMediaCatalogDto.fromJson(wrongType),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('seasonMediaCatalogProblems', () {
    late SeasonMediaCatalogDto valid;
    setUp(() => valid = _decode('media/season-populated.json'));

    test('refuses a catalog for another season', () {
      expect(
        seasonMediaCatalogProblems(valid, season: 2025),
        contains('season season-mismatch'),
      );
    });

    test(
      'refuses a null version on a non-empty catalog, and a bad grammar',
      () {
        expect(
          seasonMediaCatalogProblems(
            valid.copyWith(catalogVersion: null),
            season: 2026,
          ),
          contains('catalogVersion null-version-not-empty'),
        );
        expect(
          seasonMediaCatalogProblems(
            valid.copyWith(catalogVersion: 'v1'),
            season: 2026,
          ),
          contains('catalogVersion catalog-version-format'),
        );
      },
    );

    test('refuses duplicate descriptors and duplicate natural keys', () {
      expect(
        seasonMediaCatalogProblems(
          valid.copyWith(
            assets: <MediaAssetDto>[...valid.assets, valid.assets.first],
          ),
          season: 2026,
        ),
        contains('assets[${valid.assets.length}] duplicate-asset'),
      );
      expect(
        seasonMediaCatalogProblems(
          valid.copyWith(
            grandPrixLayouts: <SeasonGrandPrixLayoutDto>[
              ...valid.grandPrixLayouts,
              valid.grandPrixLayouts.first,
            ],
          ),
          season: 2026,
        ),
        contains('grandPrixLayouts[2] duplicate-association'),
      );
    });

    test('refuses missing references and unreferenced descriptors', () {
      final List<String> problems = seasonMediaCatalogProblems(
        valid.copyWith(
          constructorCars: <SeasonConstructorMediaDto>[
            const SeasonConstructorMediaDto(
              constructorId: 'test-team-red',
              mediaId: 'test-missing',
            ),
          ],
        ),
        season: 2026,
      );
      expect(problems, contains('constructorCars[0].mediaId missing-asset'));
      expect(
        problems.where((p) => p.endsWith('unreferenced-asset')),
        isNotEmpty,
      );
    });

    test('refuses entity and category mismatches', () {
      final String car = valid.constructorCars.first.mediaId;
      final String logo = valid.constructorLogos.first.mediaId;
      expect(
        seasonMediaCatalogProblems(
          valid.copyWith(
            constructorCars: <SeasonConstructorMediaDto>[
              SeasonConstructorMediaDto(
                constructorId: 'test-team-blue',
                mediaId: car,
              ),
            ],
          ),
          season: 2026,
        ),
        contains('constructorCars[0].mediaId entity-mismatch'),
      );
      expect(
        seasonMediaCatalogProblems(
          valid.copyWith(
            constructorCars: <SeasonConstructorMediaDto>[
              SeasonConstructorMediaDto(
                constructorId: 'test-team-red',
                mediaId: logo,
              ),
            ],
            constructorLogos: <SeasonConstructorMediaDto>[
              SeasonConstructorMediaDto(
                constructorId: 'test-team-red',
                mediaId: car,
              ),
            ],
          ),
          season: 2026,
        ),
        containsAll(<String>[
          'constructorCars[0].mediaId category-mismatch',
          'constructorLogos[0].mediaId category-mismatch',
        ]),
      );
    });

    test('refuses an unsupported media version', () {
      expect(
        seasonMediaCatalogProblems(
          valid.copyWith(
            assets: <MediaAssetDto>[
              valid.assets.first.copyWith(version: '1.0'),
              ...valid.assets.skip(1),
            ],
          ),
          season: 2026,
        ),
        contains('assets[0].version asset-version'),
      );
    });
  });
}
