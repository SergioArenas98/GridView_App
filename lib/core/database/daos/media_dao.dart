import 'package:drift/drift.dart';

import '../../../features/shared/domain/entities/enums.dart';
import '../../../features/shared/domain/entities/media.dart';
import '../../../features/shared/domain/media/media_presentation.dart';
import '../entity_validation.dart';
import '../gridview_database.dart';
import '../media_tables.dart';

part 'media_dao.g.dart';

/// Thrown when media ownership is inconsistent: the owner type is not one of the
/// four real entity types, or an asset's `entityType` does not match the owner
/// table it is being written under. The write is rejected and no rows change.
class InvalidMediaOwnershipException implements Exception {
  const InvalidMediaOwnershipException(this.message);

  final String message;

  @override
  String toString() => 'InvalidMediaOwnershipException: $message';
}

/// Thrown when an incoming descriptor has the **same version** as the stored
/// row for its id but a different descriptor, or — on the season catalog path —
/// names a different subject (entity type, entity id or category) than the
/// stored row at any version (ADR 0032 D2: an id is one visual subject, bound
/// forever). Either is a server consistency failure: the writer's whole
/// transaction rolls back and nothing is applied.
class MediaVersionConflictException implements Exception {
  const MediaVersionConflictException(
    this.mediaId,
    this.version, {
    this.subjectChanged = false,
  });

  final String mediaId;
  final String version;

  /// The conflict is a changed subject rather than a changed descriptor at an
  /// equal version.
  final bool subjectChanged;

  @override
  String toString() => subjectChanged
      ? 'MediaVersionConflictException: "$mediaId" $version names a different '
            'subject than the stored descriptor; a different subject needs a '
            'new id.'
      : 'MediaVersionConflictException: "$mediaId" $version differs from the '
            'stored descriptor at the same version.';
}

/// The media version grammar of the rights register: `v` and digits.
final RegExp _versionGrammar = RegExp(r'^v([0-9]{1,15})$');

/// The numeric value of a `v<N>` version token (`v10` > `v9`).
///
/// Throws [InvalidEntityException] for a malformed token, so no write ever
/// stores a version it cannot order.
int mediaVersionNumber(String version) {
  final RegExpMatch? match = _versionGrammar.firstMatch(version);
  if (match == null) {
    throw InvalidEntityException(
      'media version "$version" is not a valid v<N> token.',
    );
  }
  return int.parse(match.group(1)!);
}

/// Local data source for media assets and their FK-backed ownership.
///
/// A [MediaAsset] is persisted as one `media_assets` row, one `media_variants`
/// row per present size variant, and — for the four real owner types only — one
/// row in the matching ownership association table. `placeholder` and `unknown`
/// assets never receive an association row, so no foreign-key relationship is
/// ever fabricated for them.
///
/// Nothing Drift-shaped escapes: writes accept domain [MediaAsset]s and reads
/// return domain [MediaAsset]s.
@DriftAccessor(
  tables: <Type>[
    MediaAssets,
    MediaAssetVariants,
    DriverMedia,
    ConstructorMedia,
    CircuitMedia,
    GrandPrixMedia,
  ],
)
class MediaDao extends DatabaseAccessor<GridViewDatabase> with _$MediaDaoMixin {
  MediaDao(super.db);

  /// The `media_variants.variantName` tokens. [MediaVariantSlot] owns them so
  /// persistence and presentation cannot drift apart.
  static String get _thumbnail => MediaVariantSlot.thumbnail.wire;
  static String get _card => MediaVariantSlot.card.wire;
  static String get _detail => MediaVariantSlot.detail.wire;
  static String get _hero => MediaVariantSlot.hero.wire;

  // ---------------------------------------------------------------------------
  // Writes
  // ---------------------------------------------------------------------------

  /// Replaces all media owned by [ownerId] of [ownerType] with [assets], in one
  /// transaction. The owner's previous association rows are removed first, the
  /// incoming descriptors go through the shared version-monotonic upsert
  /// ([upsertAssetsMonotonic]), and the orphan sweep ([sweepOrphanAssets]) then
  /// removes every asset nothing references any more. It never deletes an
  /// asset directly, so a legacy write can neither remove nor downgrade an
  /// asset a season catalog references (ADR 0032 D7).
  ///
  /// Single-owner integrity is enforced: [ownerType] must be one of the four
  /// real entity types (`driver`/`constructor`/`circuit`/`grand_prix`), each
  /// asset's `entityType` must equal [ownerType], and any prior association of
  /// an incoming asset under a different owner is cleared first (a clean
  /// ownership move). A mediaId therefore lives in exactly one owner table. A
  /// violating write throws [InvalidMediaOwnershipException] and rolls back.
  Future<void> replaceOwnerMedia(
    MediaEntityType ownerType,
    String ownerId,
    List<MediaAsset> assets,
  ) async {
    if (!_isRealOwner(ownerType)) {
      throw InvalidMediaOwnershipException(
        'A real owner type is required (driver/constructor/circuit/grand_prix), '
        'got "${ownerType.wire}".',
      );
    }
    validateSlug(ownerId, field: 'media owner id');
    for (final MediaAsset a in assets) {
      validateSlug(a.id, field: 'media id');
      mediaVersionNumber(a.version);
      if (a.entityType != ownerType) {
        throw InvalidMediaOwnershipException(
          'Media "${a.id}" has entityType "${a.entityType.wire}" but is being '
          'written under owner type "${ownerType.wire}".',
        );
      }
    }
    await transaction(() async {
      await _deleteOwnerAssociations(ownerType, ownerId);
      // An id a season catalog still references keeps its subject: the legacy
      // ownership move may rewrite only ids no catalog shows (ADR 0032 D2).
      await upsertAssetsMonotonic(
        assets,
        bindSubjectIds: await _seasonReferencedIds(<String>{
          for (final MediaAsset a in assets) a.id,
        }),
      );
      for (int i = 0; i < assets.length; i++) {
        // Clear any prior legacy association of this asset (under any owner) so
        // it ends up owned by exactly one legacy owner. Season links are never
        // touched: they belong to their catalogs.
        await _clearAllAssociations(assets[i].id);
        await _insertAssociation(ownerType, assets[i].id, ownerId, i);
      }
      await sweepOrphanAssets();
    });
  }

  /// Writes [assets] under the ADR 0032 D2 descriptor rule, compared with the
  /// stored row for the same id:
  ///
  /// - no stored row → insert the descriptor and its variants;
  /// - a lower version → keep the stored, newer descriptor; write nothing;
  /// - an equal version with an identical descriptor → no-op;
  /// - an equal version with a **conflicting** descriptor → throw
  ///   [MediaVersionConflictException] before anything is written;
  /// - a higher version → replace the descriptor and all its variants;
  /// - with [bindSubject], any stored row whose entity type, entity id or
  ///   category differs → throw [MediaVersionConflictException] before anything
  ///   is written, whatever the versions: the id names one subject forever, so
  ///   neither a newer nor an older descriptor may stand in for another subject.
  ///
  /// The season catalog writer binds subjects. The legacy per-owner writer binds
  /// only [bindSubjectIds], the ids a season catalog references: its documented
  /// ownership move may rewrite the owner of any other id at a higher version.
  ///
  /// Shared by both writers (catalog replacement and the legacy per-owner
  /// writer). Versions compare numerically. Monotonicity holds only while the
  /// row exists: a swept asset's version is forgotten. Must run inside the
  /// caller's transaction, so a conflict rolls the whole write back. Reads the
  /// stored descriptors in two batched queries.
  Future<void> upsertAssetsMonotonic(
    List<MediaAsset> assets, {
    bool bindSubject = false,
    Set<String> bindSubjectIds = const <String>{},
  }) async {
    if (assets.isEmpty) return;
    final Map<String, MediaAsset> stored = await readAssetsById(<String>{
      for (final MediaAsset a in assets) a.id,
    });
    final List<MediaAsset> writes = <MediaAsset>[];
    // Decide everything first: a conflict must leave nothing written.
    for (final MediaAsset incoming in assets) {
      final MediaAsset? current = stored[incoming.id];
      if (current == null) {
        writes.add(incoming);
        continue;
      }
      if ((bindSubject || bindSubjectIds.contains(incoming.id)) &&
          !sameMediaSubject(incoming, current)) {
        throw MediaVersionConflictException(
          incoming.id,
          incoming.version,
          subjectChanged: true,
        );
      }
      final int next = mediaVersionNumber(incoming.version);
      final int have = mediaVersionNumber(current.version);
      if (next > have) {
        writes.add(incoming);
      } else if (next == have && !sameMediaDescriptor(incoming, current)) {
        throw MediaVersionConflictException(incoming.id, incoming.version);
      }
    }
    for (final MediaAsset asset in writes) {
      await _writeDescriptor(asset);
    }
  }

  /// Deletes every `media_assets` row referenced by none of the four legacy
  /// owner tables and none of the three season link tables. Variants cascade.
  ///
  /// Runs in the same transaction as every media write, so attribution never
  /// shows an orphan. Returns the number of assets removed.
  Future<int> sweepOrphanAssets() => customUpdate(
    'DELETE FROM media_assets WHERE '
    'id NOT IN (SELECT media_id FROM driver_media) AND '
    'id NOT IN (SELECT media_id FROM constructor_media) AND '
    'id NOT IN (SELECT media_id FROM circuit_media) AND '
    'id NOT IN (SELECT media_id FROM grand_prix_media) AND '
    'id NOT IN (SELECT media_id FROM season_driver_portraits) AND '
    'id NOT IN (SELECT media_id FROM season_constructor_media) AND '
    'id NOT IN (SELECT media_id FROM season_grand_prix_layouts)',
    updates: <TableInfo<Table, Object?>>{mediaAssets, mediaAssetVariants},
    updateKind: UpdateKind.delete,
  );

  /// The ids among [ids] that any of the three season link tables references.
  Future<Set<String>> _seasonReferencedIds(Set<String> ids) async {
    if (ids.isEmpty) return const <String>{};
    final String marks = List<String>.filled(ids.length, '?').join(', ');
    final List<Variable<Object>> args = <Variable<Object>>[
      for (final String id in ids) Variable<String>(id),
    ];
    final List<QueryRow> rows = await customSelect(
      'SELECT media_id FROM season_driver_portraits WHERE media_id IN ($marks) '
      'UNION SELECT media_id FROM season_constructor_media WHERE media_id IN ($marks) '
      'UNION SELECT media_id FROM season_grand_prix_layouts WHERE media_id IN ($marks)',
      variables: <Variable<Object>>[...args, ...args, ...args],
      readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
        attachedDatabase.seasonDriverPortraits,
        attachedDatabase.seasonConstructorMedia,
        attachedDatabase.seasonGrandPrixLayouts,
      },
    ).get();
    return <String>{for (final QueryRow r in rows) r.read<String>('media_id')};
  }

  /// Whether [a] and [b] depict the same subject: entity type, entity id and
  /// category (ADR 0032 D2).
  static bool sameMediaSubject(MediaAsset a, MediaAsset b) =>
      a.entityType == b.entityType &&
      a.entityId == b.entityId &&
      a.category == b.category;

  /// Whether [a] and [b] are the same descriptor: every field, including every
  /// variant's URL and dimensions (ADR 0032 D2 "identical").
  static bool sameMediaDescriptor(MediaAsset a, MediaAsset b) {
    bool sameVariant(MediaVariant? x, MediaVariant? y) {
      if (x == null || y == null) return x == null && y == null;
      return x.url == y.url && x.width == y.width && x.height == y.height;
    }

    return a.id == b.id &&
        a.entityType == b.entityType &&
        a.entityId == b.entityId &&
        a.category == b.category &&
        a.format == b.format &&
        a.aspectRatio == b.aspectRatio &&
        a.version == b.version &&
        a.attribution == b.attribution &&
        a.license == b.license &&
        a.fallbackCategory == b.fallbackCategory &&
        sameVariant(a.variants.thumbnail, b.variants.thumbnail) &&
        sameVariant(a.variants.card, b.variants.card) &&
        sameVariant(a.variants.detail, b.variants.detail) &&
        sameVariant(a.variants.hero, b.variants.hero);
  }

  /// The stored descriptors for [ids], keyed by id: one asset query and one
  /// variant query, whatever the number of ids.
  Future<Map<String, MediaAsset>> readAssetsById(Set<String> ids) async {
    if (ids.isEmpty) return const <String, MediaAsset>{};
    final List<MediaAssetRow> rows = await (select(
      mediaAssets,
    )..where((MediaAssets m) => m.id.isIn(ids))).get();
    final List<MediaVariantRow> variantRows = await (select(
      mediaAssetVariants,
    )..where((MediaAssetVariants v) => v.mediaId.isIn(ids))).get();
    final Map<String, List<MediaVariantRow>> variantsByMedia =
        <String, List<MediaVariantRow>>{};
    for (final MediaVariantRow v in variantRows) {
      (variantsByMedia[v.mediaId] ??= <MediaVariantRow>[]).add(v);
    }
    return <String, MediaAsset>{
      for (final MediaAssetRow r in rows)
        r.id: _assetFrom(r, variantsByMedia[r.id] ?? const <MediaVariantRow>[]),
    };
  }

  Future<void> _deleteOwnerAssociations(
    MediaEntityType ownerType,
    String ownerId,
  ) async {
    switch (ownerType) {
      case MediaEntityType.driver:
        await (delete(
          driverMedia,
        )..where((DriverMedia t) => t.driverId.equals(ownerId))).go();
      case MediaEntityType.constructor:
        await (delete(
          constructorMedia,
        )..where((ConstructorMedia t) => t.constructorId.equals(ownerId))).go();
      case MediaEntityType.circuit:
        await (delete(
          circuitMedia,
        )..where((CircuitMedia t) => t.circuitId.equals(ownerId))).go();
      case MediaEntityType.grandPrix:
        await (delete(
          grandPrixMedia,
        )..where((GrandPrixMedia t) => t.grandPrixId.equals(ownerId))).go();
      case MediaEntityType.placeholder:
      case MediaEntityType.unknown:
        break;
    }
  }

  bool _isRealOwner(MediaEntityType t) =>
      t == MediaEntityType.driver ||
      t == MediaEntityType.constructor ||
      t == MediaEntityType.circuit ||
      t == MediaEntityType.grandPrix;

  Future<void> _clearAllAssociations(String mediaId) async {
    await (delete(
      driverMedia,
    )..where((DriverMedia t) => t.mediaId.equals(mediaId))).go();
    await (delete(
      constructorMedia,
    )..where((ConstructorMedia t) => t.mediaId.equals(mediaId))).go();
    await (delete(
      circuitMedia,
    )..where((CircuitMedia t) => t.mediaId.equals(mediaId))).go();
    await (delete(
      grandPrixMedia,
    )..where((GrandPrixMedia t) => t.mediaId.equals(mediaId))).go();
  }

  /// Inserts or replaces one descriptor row and all its variants.
  Future<void> _writeDescriptor(MediaAsset asset) async {
    await into(mediaAssets).insertOnConflictUpdate(_assetCompanion(asset));

    await (delete(
      mediaAssetVariants,
    )..where((MediaAssetVariants v) => v.mediaId.equals(asset.id))).go();
    for (final MapEntry<String, MediaVariant> entry in _variantEntries(
      asset.variants,
    )) {
      await into(mediaAssetVariants).insert(
        MediaAssetVariantsCompanion.insert(
          mediaId: asset.id,
          variantName: entry.key,
          url: entry.value.url,
          width: Value<int?>(entry.value.width),
          height: Value<int?>(entry.value.height),
        ),
      );
    }
  }

  Future<void> _insertAssociation(
    MediaEntityType ownerType,
    String mediaId,
    String ownerId,
    int order,
  ) async {
    switch (ownerType) {
      case MediaEntityType.driver:
        await into(driverMedia).insert(
          DriverMediaCompanion.insert(
            mediaId: mediaId,
            driverId: ownerId,
            orderIndex: order,
          ),
        );
      case MediaEntityType.constructor:
        await into(constructorMedia).insert(
          ConstructorMediaCompanion.insert(
            mediaId: mediaId,
            constructorId: ownerId,
            orderIndex: order,
          ),
        );
      case MediaEntityType.circuit:
        await into(circuitMedia).insert(
          CircuitMediaCompanion.insert(
            mediaId: mediaId,
            circuitId: ownerId,
            orderIndex: order,
          ),
        );
      case MediaEntityType.grandPrix:
        await into(grandPrixMedia).insert(
          GrandPrixMediaCompanion.insert(
            mediaId: mediaId,
            grandPrixId: ownerId,
            orderIndex: order,
          ),
        );
      case MediaEntityType.placeholder:
      case MediaEntityType.unknown:
        // Not a real owner: never fabricate a foreign-key association.
        break;
    }
  }

  // ---------------------------------------------------------------------------
  // Reads
  // ---------------------------------------------------------------------------

  /// Every distinct credit line that must be displayed for the stored media.
  ///
  /// Deduplicated and deterministically ordered, so the acknowledgements screen
  /// is a pure read of what is already persisted: it needs no network, works
  /// offline, and renders the same list every time. Assets with no attribution
  /// text contribute nothing — an absent credit is not a credit for "unknown".
  ///
  /// Size variants are irrelevant here: they live in their own table and are
  /// never joined, so one asset in four sizes still produces one line.
  Future<List<MediaAttribution>> readAttributions() async {
    final List<MediaAssetRow> rows = await (select(
      mediaAssets,
    )..where((MediaAssets m) => m.attribution.isNotNull())).get();

    final Set<MediaAttribution> unique = <MediaAttribution>{};
    for (final MediaAssetRow row in rows) {
      final String text = (row.attribution ?? '').trim();
      if (text.isEmpty) continue;
      unique.add(
        MediaAttribution(
          category: MediaCategory.fromWire(row.category),
          attribution: text,
          license: _blankToNull(row.license),
        ),
      );
    }

    final List<MediaAttribution> ordered = unique.toList()
      ..sort((MediaAttribution a, MediaAttribution b) {
        final int byText = a.attribution.toLowerCase().compareTo(
          b.attribution.toLowerCase(),
        );
        if (byText != 0) return byText;
        return a.category.wire.compareTo(b.category.wire);
      });
    return ordered;
  }

  /// Streaming form of [readAttributions].
  ///
  /// Re-emits after any media commit, so a credit whose asset a replacement
  /// snapshot removed disappears from the acknowledgements screen without the
  /// screen asking for anything. Still a pure local read: no request is made and
  /// none is triggered.
  Stream<List<MediaAttribution>> watchAttributions() async* {
    yield await readAttributions();
    yield* attachedDatabase
        .tableUpdates(
          TableUpdateQuery.onAllTables(
            <ResultSetImplementation<dynamic, dynamic>>[mediaAssets],
          ),
        )
        .asyncMap((_) => readAttributions());
  }

  String? _blankToNull(String? value) {
    final String? trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  /// Reads the ordered media owned by [ownerId] of [ownerType]. Returns an empty
  /// list when the owner has no media (never `null`).
  Future<List<MediaAsset>> mediaForOwner(
    MediaEntityType ownerType,
    String ownerId,
  ) async {
    final List<String> orderedIds = await _orderedOwnedMediaIds(
      ownerType,
      ownerId,
    );
    if (orderedIds.isEmpty) return const <MediaAsset>[];

    final List<MediaAssetRow> assetRows = await (select(
      mediaAssets,
    )..where((MediaAssets m) => m.id.isIn(orderedIds))).get();
    final Map<String, MediaAssetRow> assetsById = <String, MediaAssetRow>{
      for (final MediaAssetRow r in assetRows) r.id: r,
    };

    final List<MediaVariantRow> variantRows = await (select(
      mediaAssetVariants,
    )..where((MediaAssetVariants v) => v.mediaId.isIn(orderedIds))).get();
    final Map<String, List<MediaVariantRow>> variantsByMedia =
        <String, List<MediaVariantRow>>{};
    for (final MediaVariantRow v in variantRows) {
      (variantsByMedia[v.mediaId] ??= <MediaVariantRow>[]).add(v);
    }

    final List<MediaAsset> result = <MediaAsset>[];
    for (final String id in orderedIds) {
      final MediaAssetRow? row = assetsById[id];
      if (row == null) continue;
      result.add(
        _assetFrom(row, variantsByMedia[id] ?? const <MediaVariantRow>[]),
      );
    }
    return result;
  }

  /// The ordered media owned by each of [ownerIds], keyed by owner id.
  ///
  /// The batched counterpart of [mediaForOwner], for collection screens: three
  /// queries for a whole roster rather than three per row. Owners with no media
  /// are simply absent from the result — an owner without imagery is an ordinary
  /// condition, not a missing entry to be reported.
  ///
  /// Reports **local availability only**: nothing is fetched or downloaded, and
  /// no image byte is touched. Returns domain [MediaAsset]s; no Drift row
  /// escapes.
  Future<Map<String, List<MediaAsset>>> mediaForOwners(
    MediaEntityType ownerType,
    Set<String> ownerIds,
  ) async {
    if (ownerIds.isEmpty || !_isRealOwner(ownerType)) {
      return const <String, List<MediaAsset>>{};
    }

    // (ownerId, mediaId) in stored order, one query.
    final List<(String, String)> associations = await _orderedAssociations(
      ownerType,
      ownerIds,
    );
    if (associations.isEmpty) return const <String, List<MediaAsset>>{};

    final Set<String> mediaIds = associations
        .map(((String, String) a) => a.$2)
        .toSet();

    final List<MediaAssetRow> assetRows = await (select(
      mediaAssets,
    )..where((MediaAssets m) => m.id.isIn(mediaIds))).get();
    final Map<String, MediaAssetRow> assetsById = <String, MediaAssetRow>{
      for (final MediaAssetRow r in assetRows) r.id: r,
    };

    final List<MediaVariantRow> variantRows = await (select(
      mediaAssetVariants,
    )..where((MediaAssetVariants v) => v.mediaId.isIn(mediaIds))).get();
    final Map<String, List<MediaVariantRow>> variantsByMedia =
        <String, List<MediaVariantRow>>{};
    for (final MediaVariantRow v in variantRows) {
      (variantsByMedia[v.mediaId] ??= <MediaVariantRow>[]).add(v);
    }

    final Map<String, List<MediaAsset>> result = <String, List<MediaAsset>>{};
    for (final (String ownerId, String mediaId) in associations) {
      final MediaAssetRow? row = assetsById[mediaId];
      if (row == null) continue;
      (result[ownerId] ??= <MediaAsset>[]).add(
        _assetFrom(row, variantsByMedia[mediaId] ?? const <MediaVariantRow>[]),
      );
    }
    return result;
  }

  /// `(ownerId, mediaId)` pairs for [ownerIds], ordered by owner then by the
  /// stored `orderIndex`, so a collection read reproduces the same order as the
  /// per-owner read.
  Future<List<(String, String)>> _orderedAssociations(
    MediaEntityType ownerType,
    Set<String> ownerIds,
  ) async {
    switch (ownerType) {
      case MediaEntityType.driver:
        final List<DriverMediaRow> rows =
            await (select(driverMedia)
                  ..where((DriverMedia t) => t.driverId.isIn(ownerIds))
                  ..orderBy(<OrderClauseGenerator<DriverMedia>>[
                    (DriverMedia t) => OrderingTerm(expression: t.driverId),
                    (DriverMedia t) => OrderingTerm(expression: t.orderIndex),
                  ]))
                .get();
        return rows.map((DriverMediaRow r) => (r.driverId, r.mediaId)).toList();
      case MediaEntityType.constructor:
        final List<ConstructorMediaRow> rows =
            await (select(constructorMedia)
                  ..where(
                    (ConstructorMedia t) => t.constructorId.isIn(ownerIds),
                  )
                  ..orderBy(<OrderClauseGenerator<ConstructorMedia>>[
                    (ConstructorMedia t) =>
                        OrderingTerm(expression: t.constructorId),
                    (ConstructorMedia t) =>
                        OrderingTerm(expression: t.orderIndex),
                  ]))
                .get();
        return rows
            .map((ConstructorMediaRow r) => (r.constructorId, r.mediaId))
            .toList();
      case MediaEntityType.circuit:
        final List<CircuitMediaRow> rows =
            await (select(circuitMedia)
                  ..where((CircuitMedia t) => t.circuitId.isIn(ownerIds))
                  ..orderBy(<OrderClauseGenerator<CircuitMedia>>[
                    (CircuitMedia t) => OrderingTerm(expression: t.circuitId),
                    (CircuitMedia t) => OrderingTerm(expression: t.orderIndex),
                  ]))
                .get();
        return rows
            .map((CircuitMediaRow r) => (r.circuitId, r.mediaId))
            .toList();
      case MediaEntityType.grandPrix:
        final List<GrandPrixMediaRow> rows =
            await (select(grandPrixMedia)
                  ..where((GrandPrixMedia t) => t.grandPrixId.isIn(ownerIds))
                  ..orderBy(<OrderClauseGenerator<GrandPrixMedia>>[
                    (GrandPrixMedia t) =>
                        OrderingTerm(expression: t.grandPrixId),
                    (GrandPrixMedia t) =>
                        OrderingTerm(expression: t.orderIndex),
                  ]))
                .get();
        return rows
            .map((GrandPrixMediaRow r) => (r.grandPrixId, r.mediaId))
            .toList();
      case MediaEntityType.placeholder:
      case MediaEntityType.unknown:
        return const <(String, String)>[];
    }
  }

  Future<List<String>> _orderedOwnedMediaIds(
    MediaEntityType ownerType,
    String ownerId,
  ) async {
    switch (ownerType) {
      case MediaEntityType.driver:
        final List<DriverMediaRow> rows =
            await (select(driverMedia)
                  ..where((DriverMedia t) => t.driverId.equals(ownerId))
                  ..orderBy(<OrderClauseGenerator<DriverMedia>>[
                    (DriverMedia t) => OrderingTerm(expression: t.orderIndex),
                  ]))
                .get();
        return rows.map((DriverMediaRow r) => r.mediaId).toList();
      case MediaEntityType.constructor:
        final List<ConstructorMediaRow> rows =
            await (select(constructorMedia)
                  ..where(
                    (ConstructorMedia t) => t.constructorId.equals(ownerId),
                  )
                  ..orderBy(<OrderClauseGenerator<ConstructorMedia>>[
                    (ConstructorMedia t) =>
                        OrderingTerm(expression: t.orderIndex),
                  ]))
                .get();
        return rows.map((ConstructorMediaRow r) => r.mediaId).toList();
      case MediaEntityType.circuit:
        final List<CircuitMediaRow> rows =
            await (select(circuitMedia)
                  ..where((CircuitMedia t) => t.circuitId.equals(ownerId))
                  ..orderBy(<OrderClauseGenerator<CircuitMedia>>[
                    (CircuitMedia t) => OrderingTerm(expression: t.orderIndex),
                  ]))
                .get();
        return rows.map((CircuitMediaRow r) => r.mediaId).toList();
      case MediaEntityType.grandPrix:
        final List<GrandPrixMediaRow> rows =
            await (select(grandPrixMedia)
                  ..where((GrandPrixMedia t) => t.grandPrixId.equals(ownerId))
                  ..orderBy(<OrderClauseGenerator<GrandPrixMedia>>[
                    (GrandPrixMedia t) =>
                        OrderingTerm(expression: t.orderIndex),
                  ]))
                .get();
        return rows.map((GrandPrixMediaRow r) => r.mediaId).toList();
      case MediaEntityType.placeholder:
      case MediaEntityType.unknown:
        return const <String>[];
    }
  }

  // ---------------------------------------------------------------------------
  // Mapping
  // ---------------------------------------------------------------------------

  MediaAssetsCompanion _assetCompanion(MediaAsset a) =>
      MediaAssetsCompanion.insert(
        id: a.id,
        entityType: a.entityType.wire,
        entityId: Value<String?>(a.entityId),
        category: a.category.wire,
        format: a.format.wire,
        aspectRatio: Value<double?>(a.aspectRatio),
        version: a.version,
        attribution: Value<String?>(a.attribution),
        license: Value<String?>(a.license),
        fallbackCategory: Value<String?>(a.fallbackCategory),
      );

  Iterable<MapEntry<String, MediaVariant>> _variantEntries(MediaVariants v) {
    return <MapEntry<String, MediaVariant>>[
      if (v.thumbnail != null)
        MapEntry<String, MediaVariant>(_thumbnail, v.thumbnail!),
      if (v.card != null) MapEntry<String, MediaVariant>(_card, v.card!),
      if (v.detail != null) MapEntry<String, MediaVariant>(_detail, v.detail!),
      if (v.hero != null) MapEntry<String, MediaVariant>(_hero, v.hero!),
    ];
  }

  MediaAsset _assetFrom(MediaAssetRow row, List<MediaVariantRow> variants) {
    MediaVariant? slot(String name) {
      for (final MediaVariantRow v in variants) {
        if (v.variantName == name) {
          return MediaVariant(url: v.url, width: v.width, height: v.height);
        }
      }
      return null;
    }

    return MediaAsset(
      id: row.id,
      entityType: MediaEntityType.fromWire(row.entityType),
      entityId: row.entityId,
      category: MediaCategory.fromWire(row.category),
      format: MediaFormat.fromWire(row.format),
      variants: MediaVariants(
        thumbnail: slot(_thumbnail),
        card: slot(_card),
        detail: slot(_detail),
        hero: slot(_hero),
      ),
      aspectRatio: row.aspectRatio,
      version: row.version,
      attribution: row.attribution,
      license: row.license,
      fallbackCategory: row.fallbackCategory,
    );
  }
}
