import 'package:drift/drift.dart';

import '../../../features/shared/domain/entities/constructor.dart';
import '../../../features/shared/domain/entities/detail_views.dart';
import '../../../features/shared/domain/entities/driver.dart';
import '../../../features/shared/domain/entities/entity_profile.dart';
import '../../../features/shared/domain/entities/enums.dart';
import '../../../features/shared/domain/entities/media.dart';
import '../../../features/shared/domain/entities/season_card.dart';
import '../../../features/shared/domain/entities/season_entry.dart';
import '../../../features/shared/domain/entities/standing.dart';
import '../../../features/shared/domain/media/media_presentation.dart';
import '../../../features/shared/domain/participation_span.dart';
import '../competitor_tables.dart';
import '../entity_validation.dart';
import '../gridview_database.dart';
import '../tables.dart';
import '../unresolved_identity.dart';

part 'competitor_dao.g.dart';

/// Thrown when a batch of [DriverSeasonEntry]s is internally inconsistent — an
/// inverted span (`startRound > endRound`) or two overlapping stints for the
/// same driver in the same season. The write is rejected and no rows change.
class InvalidSeasonEntriesException implements Exception {
  const InvalidSeasonEntriesException(this.message);

  final String message;

  @override
  String toString() => 'InvalidSeasonEntriesException: $message';
}

/// Local data source for competitor identity and season participation.
///
/// Identity upserts ([upsertDrivers]/[upsertConstructors]) preserve the stable
/// row and refresh media through [MediaDao]. Season collections are replaced
/// wholesale per season so obsolete rows never linger. Detail reads compose the
/// stable identity (with media) with the current season entry, standing and —
/// for teams — the ordered line-up. Nothing Drift-shaped escapes.
@DriftAccessor(
  tables: <Type>[
    Drivers,
    Constructors,
    DriverSeasonEntries,
    ConstructorSeasonEntries,
    Seasons,
  ],
)
class CompetitorDao extends DatabaseAccessor<GridViewDatabase>
    with _$CompetitorDaoMixin {
  CompetitorDao(super.db);

  // ---------------------------------------------------------------------------
  // Identity writes
  // ---------------------------------------------------------------------------

  /// Upserts stable driver identities. When a driver's [Driver.media] is
  /// non-null it is refreshed (an empty list clears it); a null list leaves any
  /// existing media untouched.
  Future<void> upsertDrivers(List<Driver> items) {
    return transaction(() async {
      for (final Driver d in items) {
        validateSlug(d.id, field: 'driver id');
        validateDisplayName(d.fullName, field: 'driver fullName');
        validateCountryCode(d.countryCode, field: 'driver countryCode');
        await into(drivers).insertOnConflictUpdate(_driverCompanion(d));
        if (d.media != null) {
          await attachedDatabase.mediaDao.replaceOwnerMedia(
            MediaEntityType.driver,
            d.id,
            d.media!,
          );
        }
      }
    });
  }

  Future<void> upsertConstructors(List<Constructor> items) {
    return transaction(() async {
      for (final Constructor c in items) {
        validateSlug(c.id, field: 'constructor id');
        validateDisplayName(c.name, field: 'constructor name');
        validateCountryCode(c.countryCode, field: 'constructor countryCode');
        await into(
          constructors,
        ).insertOnConflictUpdate(_constructorCompanion(c));
        if (c.media != null) {
          await attachedDatabase.mediaDao.replaceOwnerMedia(
            MediaEntityType.constructor,
            c.id,
            c.media!,
          );
        }
      }
    });
  }

  /// Upserts the stable driver identity fields carried by a *season summary*
  /// (name, code, number, country) without clobbering the richer fields a driver
  /// detail sync owns (biography, given/family name, nationality, birth, media).
  Future<void> upsertDriverIdentities(List<Driver> items) {
    return transaction(() async {
      for (final Driver d in items) {
        validateSlug(d.id, field: 'driver id');
        validateDisplayName(d.fullName, field: 'driver fullName');
        validateCountryCode(d.countryCode, field: 'driver countryCode');
        await into(drivers).insertOnConflictUpdate(_driverIdentityCompanion(d));
      }
    });
  }

  /// Upserts the stable constructor identity fields carried by a *season summary*
  /// (base name, short name, base colour) without clobbering detail-owned fields
  /// (nationality, country, biography, media).
  Future<void> upsertConstructorIdentities(List<Constructor> items) {
    return transaction(() async {
      for (final Constructor c in items) {
        validateSlug(c.id, field: 'constructor id');
        validateDisplayName(c.name, field: 'constructor name');
        validateCountryCode(c.countryCode, field: 'constructor countryCode');
        await into(
          constructors,
        ).insertOnConflictUpdate(_constructorIdentityCompanion(c));
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Season participation writes
  // ---------------------------------------------------------------------------

  Future<void> replaceDriverSeasonEntries(
    int season,
    List<DriverSeasonEntry> entries,
  ) {
    return transaction(() async {
      // Reject invalid scalars and invalid/overlapping participation spans
      // before any write, so an invalid batch leaves the cached season
      // untouched (the whole transaction is rolled back / never applied).
      validateSeason(season);
      _validateDriverSpans(entries);
      for (final DriverSeasonEntry e in entries) {
        validateSlug(e.id, field: 'driver season entry id');
        validateSlug(e.driverId, field: 'driverId');
        validateSlug(e.constructorId, field: 'constructorId');
        validateSeason(e.season, field: 'entry season');
        validateRound(e.startRound, field: 'startRound');
        validateRound(e.endRound, field: 'endRound');
      }

      await _ensureSeason(season);
      await (delete(
        driverSeasonEntries,
      )..where((DriverSeasonEntries e) => e.season.equals(season))).go();
      for (final DriverSeasonEntry e in entries) {
        await ensureDriverIdentity(e.driverId);
        await ensureConstructorIdentity(e.constructorId);
        await into(driverSeasonEntries).insert(_driverEntryCompanion(e));
      }
    });
  }

  /// Validates driver participation spans for a season batch. Throws an
  /// [InvalidSeasonEntriesException] when a span is inverted (`startRound >
  /// endRound`) or when two stints for the same driver overlap. For overlap
  /// purposes a `null` `startRound` is the season start and a `null` `endRound`
  /// is unbounded (no exit observed) — ±infinity, never a full-season claim.
  void _validateDriverSpans(List<DriverSeasonEntry> entries) {
    final Map<String, List<DriverSeasonEntry>> byDriver =
        <String, List<DriverSeasonEntry>>{};
    for (final DriverSeasonEntry e in entries) {
      final int start = e.startRound ?? -1 << 30;
      final int end = e.endRound ?? 1 << 30;
      if (start > end) {
        throw InvalidSeasonEntriesException(
          'Driver season entry ${e.id} has startRound > endRound.',
        );
      }
      (byDriver[e.driverId] ??= <DriverSeasonEntry>[]).add(e);
    }
    for (final MapEntry<String, List<DriverSeasonEntry>> group
        in byDriver.entries) {
      final List<DriverSeasonEntry> stints = group.value
        ..sort(
          (DriverSeasonEntry a, DriverSeasonEntry b) =>
              (a.startRound ?? -1 << 30).compareTo(b.startRound ?? -1 << 30),
        );
      for (int i = 1; i < stints.length; i++) {
        final int prevEnd = stints[i - 1].endRound ?? 1 << 30;
        final int currStart = stints[i].startRound ?? -1 << 30;
        if (currStart <= prevEnd) {
          throw InvalidSeasonEntriesException(
            'Overlapping stints for driver ${group.key} in the same season.',
          );
        }
      }
    }
  }

  /// Replaces a season's constructor entries (branding/identity only). A
  /// constructor's line-up is NOT stored here: it is derived from the season's
  /// [DriverSeasonEntry] rows (the single source of truth for membership), so a
  /// provided [ConstructorSeasonEntry.driverLineup] is intentionally ignored.
  Future<void> replaceConstructorSeasonEntries(
    int season,
    List<ConstructorSeasonEntry> entries,
  ) {
    return transaction(() async {
      validateSeason(season);
      for (final ConstructorSeasonEntry e in entries) {
        validateSlug(e.id, field: 'constructor season entry id');
        validateSlug(e.constructorId, field: 'constructorId');
        validateSeason(e.season, field: 'entry season');
      }

      await _ensureSeason(season);
      await (delete(
        constructorSeasonEntries,
      )..where((ConstructorSeasonEntries e) => e.season.equals(season))).go();
      for (final ConstructorSeasonEntry e in entries) {
        await ensureConstructorIdentity(e.constructorId);
        await into(
          constructorSeasonEntries,
        ).insert(_constructorEntryCompanion(e));
      }
    });
  }

  // ---------------------------------------------------------------------------
  // List reads
  // ---------------------------------------------------------------------------

  /// The season roster: one element per participation **span**, each paired
  /// with its driver, so a driver with a mid-season move appears once per span.
  /// Ordered by race number (unnumbered last) then full name. Screens that need
  /// one row per driver use [seasonDriverCards].
  Future<List<SeasonDriver>> driversForSeason(int season) async {
    final List<DriverSeasonEntryRow> entryRows = await (select(
      driverSeasonEntries,
    )..where((DriverSeasonEntries e) => e.season.equals(season))).get();
    if (entryRows.isEmpty) return const <SeasonDriver>[];

    final Map<String, DriverRow> byId = await _driversById(
      entryRows.map((DriverSeasonEntryRow e) => e.driverId).toSet(),
    );

    final List<SeasonDriver> roster = <SeasonDriver>[];
    for (final DriverSeasonEntryRow e in entryRows) {
      final DriverRow? d = byId[e.driverId];
      // An identity that is still an unresolved referential stub is not a
      // domain driver, so the roster omits it rather than presenting a profile
      // with no name.
      if (d == null || isUnresolvedIdentityName(d.fullName)) continue;
      roster.add(
        SeasonDriver(driver: _driverFrom(d), entry: _driverEntryFrom(e)),
      );
    }
    roster.sort(_bySeasonDriver);
    return roster;
  }

  Future<List<SeasonConstructor>> constructorsForSeason(int season) async {
    final List<ConstructorSeasonEntryRow> entryRows = await (select(
      constructorSeasonEntries,
    )..where((ConstructorSeasonEntries e) => e.season.equals(season))).get();
    if (entryRows.isEmpty) return const <SeasonConstructor>[];

    final Map<String, ConstructorRow> byId = await _constructorsById(
      entryRows.map((ConstructorSeasonEntryRow e) => e.constructorId).toSet(),
    );

    final List<SeasonConstructor> list = <SeasonConstructor>[];
    for (final ConstructorSeasonEntryRow e in entryRows) {
      final ConstructorRow? c = byId[e.constructorId];
      // See driversForSeason: a referential stub is never a collection member.
      if (c == null || isUnresolvedIdentityName(c.name)) continue;
      list.add(
        SeasonConstructor(
          constructor: _constructorFrom(c),
          entry: _constructorEntryFrom(e),
        ),
      );
    }
    list.sort(
      (SeasonConstructor a, SeasonConstructor b) =>
          a.constructor.name.compareTo(b.constructor.name),
    );
    return list;
  }

  // ---------------------------------------------------------------------------
  // Detail reads
  // ---------------------------------------------------------------------------

  Future<DriverDetailView?> driverDetail(int season, String driverId) async {
    final DriverRow? row = await (select(
      drivers,
    )..where((Drivers d) => d.id.equals(driverId))).getSingleOrNull();
    // A row that exists only to satisfy a foreign key is not a materialized
    // driver detail: the caller must see "not available yet", not a profile
    // built around an unavailable name.
    if (row == null || isUnresolvedIdentityName(row.fullName)) return null;

    final List<MediaAsset> media = await attachedDatabase.mediaDao
        .mediaForOwner(MediaEntityType.driver, driverId);
    final DriverSeasonEntryRow? entry = await _currentDriverEntry(
      season,
      driverId,
    );
    final DriverStanding? standing = await attachedDatabase.standingsDao
        .driverStanding(season, driverId);

    return DriverDetailView(
      driver: _driverFrom(row, media: media),
      seasonEntry: entry == null ? null : _driverEntryFrom(entry),
      standing: standing,
    );
  }

  Future<TeamDetailView?> teamDetail(int season, String constructorId) async {
    final ConstructorRow? row = await (select(
      constructors,
    )..where((Constructors c) => c.id.equals(constructorId))).getSingleOrNull();
    // See driverDetail: a referential stub is not a materialized detail.
    if (row == null || isUnresolvedIdentityName(row.name)) return null;

    final List<MediaAsset> media = await attachedDatabase.mediaDao
        .mediaForOwner(MediaEntityType.constructor, constructorId);
    final ConstructorSeasonEntryRow? entry =
        await (select(constructorSeasonEntries)..where(
              (ConstructorSeasonEntries e) =>
                  e.season.equals(season) &
                  e.constructorId.equals(constructorId),
            ))
            .getSingleOrNull();
    final ConstructorStanding? standing = await attachedDatabase.standingsDao
        .constructorStanding(season, constructorId);
    final List<Driver> lineup = await _lineupForConstructor(
      season,
      constructorId,
    );

    return TeamDetailView(
      constructor: _constructorFrom(row, media: media),
      seasonEntry: entry == null ? null : _constructorEntryFrom(entry),
      standing: standing,
      lineup: lineup,
    );
  }

  // ---------------------------------------------------------------------------
  // Explore collection read models
  // ---------------------------------------------------------------------------

  /// The season's drivers as [SeasonDriverCard] read models.
  ///
  /// **One card per stable driver identity.** A mid-season move stores several
  /// participation spans for the same driver; those collapse into the single
  /// relevant span (the open one, else the latest) plus a span count, so the
  /// roster never shows the same driver twice and never flattens two stints into
  /// one false statement.
  ///
  /// Order is a deterministic **product rule**, not a provider-delivered one:
  /// the relevant span's race number (unnumbered last), then the stable name.
  /// The schema carries no delivered-order column for driver season entries, so
  /// this rule stands in until the contract supplies one. Standings enrichment
  /// is applied **after** ordering and can never reorder the collection.
  ///
  /// Unresolved driver stubs are omitted; an unresolved constructor contributes
  /// no team name and no team colour.
  Future<List<SeasonDriverCard>> seasonDriverCards(int season) async {
    final List<DriverSeasonEntryRow> entryRows = await (select(
      driverSeasonEntries,
    )..where((DriverSeasonEntries e) => e.season.equals(season))).get();
    if (entryRows.isEmpty) return const <SeasonDriverCard>[];

    final Map<String, List<DriverSeasonEntryRow>> byDriver =
        <String, List<DriverSeasonEntryRow>>{};
    for (final DriverSeasonEntryRow e in entryRows) {
      (byDriver[e.driverId] ??= <DriverSeasonEntryRow>[]).add(e);
    }

    final Map<String, DriverRow> identities = await _driversById(
      byDriver.keys.toSet(),
    );

    // One (identity, relevant span) pair per driver, stubs omitted.
    final List<(DriverRow, DriverSeasonEntryRow, int)> selected =
        <(DriverRow, DriverSeasonEntryRow, int)>[];
    for (final MapEntry<String, List<DriverSeasonEntryRow>> group
        in byDriver.entries) {
      final DriverRow? identity = identities[group.key];
      if (identity == null || isUnresolvedIdentityName(identity.fullName)) {
        continue;
      }
      final List<DriverSeasonEntryRow> spans = _sortedSpans(group.value);
      selected.add((identity, spans.first, spans.length));
    }

    selected.sort(
      (
        (DriverRow, DriverSeasonEntryRow, int) a,
        (DriverRow, DriverSeasonEntryRow, int) b,
      ) => _byRosterOrder(a.$1, a.$2, b.$1, b.$2),
    );

    final Set<String> teamIds = selected
        .map(((DriverRow, DriverSeasonEntryRow, int) s) => s.$2.constructorId)
        .toSet();
    final Map<String, ConstructorRow> teams = await _constructorsById(teamIds);
    final Map<String, ConstructorSeasonEntryRow> branding = await _brandingById(
      season,
      teamIds,
    );
    final Map<String, DriverStanding> standings = <String, DriverStanding>{
      for (final DriverStanding s
          in await attachedDatabase.standingsDao.driverStandingsForSeason(
            season,
          ))
        s.driverId: s,
    };
    // One batched media read for the whole roster: a list screen never issues a
    // per-row media lookup.
    final Map<String, List<MediaAsset>> mediaByDriver = await attachedDatabase
        .mediaDao
        .mediaForOwners(
          MediaEntityType.driver,
          selected
              .map(((DriverRow, DriverSeasonEntryRow, int) s) => s.$1.id)
              .toSet(),
        );

    final List<SeasonDriverCard> cards = <SeasonDriverCard>[];
    for (int i = 0; i < selected.length; i++) {
      final (DriverRow identity, DriverSeasonEntryRow entry, int spans) =
          selected[i];
      final ConstructorRow? team = teams[entry.constructorId];
      final ConstructorSeasonEntryRow? brand = branding[entry.constructorId];
      final DriverStanding? standing = standings[identity.id];
      final String? teamName =
          brand?.fullName ??
          brand?.shortName ??
          resolvedDisplayName(team?.name);
      cards.add(
        SeasonDriverCard(
          season: season,
          driverId: identity.id,
          name: identity.fullName,
          orderIndex: i,
          shortCode: entry.shortCode ?? identity.shortCode,
          raceNumber: entry.raceNumber,
          role: entry.role == null ? null : DriverRole.fromWire(entry.role),
          nationality: identity.nationality,
          countryCode: identity.countryCode,
          // Only a resolvable team contributes a name or a colour; the stable
          // identifier is never shown in its place.
          constructorId: entry.constructorId,
          teamName: teamName,
          teamColor: teamName == null
              ? null
              : (brand?.colorPrimary ?? team?.colorPrimary),
          position: standing?.position,
          points: standing?.points,
          spanCount: spans,
          media: EntityMedia.from(
            MediaEntityType.driver,
            identity.id,
            mediaByDriver[identity.id] ?? const <MediaAsset>[],
          ),
        ),
      );
    }
    return List<SeasonDriverCard>.unmodifiable(cards);
  }

  /// The season's teams as [SeasonTeamCard] read models, in a deterministic
  /// **product order** — the stable identity name, which rebranding does not
  /// vary, so a rebranded team keeps its place. As with the roster, the schema
  /// carries no delivered-order column for constructor season entries.
  ///
  /// The line-up is derived from the season's driver participation entries, the
  /// single source of truth for membership. Any
  /// [ConstructorSeasonEntry.driverLineup] the contract carries is deliberately
  /// not stored and not consulted.
  Future<List<SeasonTeamCard>> seasonTeamCards(int season) async {
    final List<ConstructorSeasonEntryRow> entryRows = await (select(
      constructorSeasonEntries,
    )..where((ConstructorSeasonEntries e) => e.season.equals(season))).get();
    if (entryRows.isEmpty) return const <SeasonTeamCard>[];

    final Set<String> ids = entryRows
        .map((ConstructorSeasonEntryRow e) => e.constructorId)
        .toSet();
    final Map<String, ConstructorRow> identities = await _constructorsById(ids);

    final List<(ConstructorRow, ConstructorSeasonEntryRow)> selected =
        <(ConstructorRow, ConstructorSeasonEntryRow)>[];
    for (final ConstructorSeasonEntryRow e in entryRows) {
      final ConstructorRow? identity = identities[e.constructorId];
      // A referential stub is never a collection member.
      if (identity == null || isUnresolvedIdentityName(identity.name)) continue;
      selected.add((identity, e));
    }
    selected.sort(
      (
        (ConstructorRow, ConstructorSeasonEntryRow) a,
        (ConstructorRow, ConstructorSeasonEntryRow) b,
      ) => a.$1.name.compareTo(b.$1.name),
    );

    final Map<String, List<TeamLineupMember>> lineups = await _seasonLineups(
      season,
    );
    final Map<String, ConstructorStanding> standings =
        <String, ConstructorStanding>{
          for (final ConstructorStanding s
              in await attachedDatabase.standingsDao
                  .constructorStandingsForSeason(season))
            s.constructorId: s,
        };
    final Map<String, List<MediaAsset>> mediaByTeam = await attachedDatabase
        .mediaDao
        .mediaForOwners(
          MediaEntityType.constructor,
          selected
              .map(((ConstructorRow, ConstructorSeasonEntryRow) s) => s.$1.id)
              .toSet(),
        );

    final List<SeasonTeamCard> cards = <SeasonTeamCard>[];
    for (int i = 0; i < selected.length; i++) {
      final (ConstructorRow identity, ConstructorSeasonEntryRow entry) =
          selected[i];
      final ConstructorStanding? standing = standings[identity.id];
      cards.add(
        SeasonTeamCard(
          season: season,
          constructorId: identity.id,
          stableName: identity.name,
          orderIndex: i,
          seasonName: entry.fullName,
          shortName: entry.shortName ?? identity.shortName,
          teamColor: entry.colorPrimary ?? identity.colorPrimary,
          nationality: identity.nationality,
          countryCode: identity.countryCode,
          powerUnit: entry.powerUnit,
          position: standing?.position,
          points: standing?.points,
          lineup: lineups[identity.id] ?? const <TeamLineupMember>[],
          media: EntityMedia.from(
            MediaEntityType.constructor,
            identity.id,
            mediaByTeam[identity.id] ?? const <MediaAsset>[],
          ),
        ),
      );
    }
    return List<SeasonTeamCard>.unmodifiable(cards);
  }

  // ---------------------------------------------------------------------------
  // Detail read models
  // ---------------------------------------------------------------------------

  /// Driver detail for one exact season, or `null` when no **real** identity
  /// exists (a missing row, or one that is still a referential stub).
  ///
  /// Every participation span in the season is carried, in relevance order, so a
  /// mid-season move stays representable instead of collapsing into one
  /// misleading "current team".
  Future<DriverProfile?> driverProfile(int season, String driverId) async {
    final DriverRow? row = await (select(
      drivers,
    )..where((Drivers d) => d.id.equals(driverId))).getSingleOrNull();
    if (row == null || isUnresolvedIdentityName(row.fullName)) return null;

    final List<MediaAsset> media = await attachedDatabase.mediaDao
        .mediaForOwner(MediaEntityType.driver, driverId);
    final List<DriverSeasonEntryRow> spans = _sortedSpans(
      await (select(driverSeasonEntries)..where(
            (DriverSeasonEntries e) =>
                e.season.equals(season) & e.driverId.equals(driverId),
          ))
          .get(),
    );

    final Set<String> teamIds = spans
        .map((DriverSeasonEntryRow e) => e.constructorId)
        .toSet();
    final Map<String, ConstructorRow> teams = await _constructorsById(teamIds);
    final Map<String, ConstructorSeasonEntryRow> branding = await _brandingById(
      season,
      teamIds,
    );

    return DriverProfile(
      driver: _driverFrom(row, media: media),
      season: season,
      participations: spans
          .map((DriverSeasonEntryRow e) {
            final ConstructorRow? team = teams[e.constructorId];
            final ConstructorSeasonEntryRow? brand = branding[e.constructorId];
            final String? teamName =
                brand?.fullName ??
                brand?.shortName ??
                resolvedDisplayName(team?.name);
            return DriverParticipation(
              entry: _driverEntryFrom(e),
              teamName: teamName,
              teamColor: teamName == null
                  ? null
                  : (brand?.colorPrimary ?? team?.colorPrimary),
            );
          })
          .toList(growable: false),
      recentResults: await attachedDatabase.resultsDao.recentDriverResults(
        season,
        driverId,
      ),
      standing: await attachedDatabase.standingsDao.driverStanding(
        season,
        driverId,
      ),
    );
  }

  /// Team detail for one exact season, or `null` when no real identity exists.
  ///
  /// Season branding decides the display name; the stable identity is preserved
  /// unchanged so rebranding never rewrites identity. The line-up is derived
  /// from the season's driver participation entries.
  Future<TeamProfile?> teamProfile(int season, String constructorId) async {
    final ConstructorRow? row = await (select(
      constructors,
    )..where((Constructors c) => c.id.equals(constructorId))).getSingleOrNull();
    if (row == null || isUnresolvedIdentityName(row.name)) return null;

    final List<MediaAsset> media = await attachedDatabase.mediaDao
        .mediaForOwner(MediaEntityType.constructor, constructorId);
    final ConstructorSeasonEntryRow? entry =
        await (select(constructorSeasonEntries)..where(
              (ConstructorSeasonEntries e) =>
                  e.season.equals(season) &
                  e.constructorId.equals(constructorId),
            ))
            .getSingleOrNull();
    final Map<String, List<TeamLineupMember>> lineups = await _seasonLineups(
      season,
    );

    return TeamProfile(
      constructor: _constructorFrom(row, media: media),
      season: season,
      seasonEntry: entry == null ? null : _constructorEntryFrom(entry),
      standing: await attachedDatabase.standingsDao.constructorStanding(
        season,
        constructorId,
      ),
      lineup: lineups[constructorId] ?? const <TeamLineupMember>[],
      recentResults: await attachedDatabase.resultsDao.recentConstructorResults(
        season,
        constructorId,
      ),
    );
  }

  /// Every team's season line-up, keyed by constructor id, derived in one pass
  /// from the season's driver participation entries.
  ///
  /// Each span is its own member, so a driver who joins or leaves mid-season
  /// stays visible with their exact span rather than being flattened into a
  /// false simultaneous line-up. Unresolved driver stubs are omitted.
  Future<Map<String, List<TeamLineupMember>>> _seasonLineups(int season) async {
    final List<DriverSeasonEntryRow> entryRows = await (select(
      driverSeasonEntries,
    )..where((DriverSeasonEntries e) => e.season.equals(season))).get();
    if (entryRows.isEmpty) return const <String, List<TeamLineupMember>>{};

    final Map<String, DriverRow> identities = await _driversById(
      entryRows.map((DriverSeasonEntryRow e) => e.driverId).toSet(),
    );

    final List<(DriverRow, DriverSeasonEntryRow)> members =
        <(DriverRow, DriverSeasonEntryRow)>[];
    for (final DriverSeasonEntryRow e in entryRows) {
      final DriverRow? identity = identities[e.driverId];
      if (identity == null || isUnresolvedIdentityName(identity.fullName)) {
        continue;
      }
      members.add((identity, e));
    }
    members.sort(
      (
        (DriverRow, DriverSeasonEntryRow) a,
        (DriverRow, DriverSeasonEntryRow) b,
      ) => _byRosterOrder(a.$1, a.$2, b.$1, b.$2),
    );

    final Map<String, List<TeamLineupMember>> byTeam =
        <String, List<TeamLineupMember>>{};
    for (final (DriverRow identity, DriverSeasonEntryRow entry) in members) {
      (byTeam[entry.constructorId] ??= <TeamLineupMember>[]).add(
        TeamLineupMember(
          entryId: entry.id,
          driverId: identity.id,
          name: identity.fullName,
          countryCode: identity.countryCode,
          shortCode: entry.shortCode ?? identity.shortCode,
          raceNumber: entry.raceNumber,
          role: entry.role == null ? null : DriverRole.fromWire(entry.role),
          startRound: entry.startRound,
          endRound: entry.endRound,
        ),
      );
    }
    return byTeam;
  }

  /// The season's constructor branding rows for [ids], keyed by constructor id.
  Future<Map<String, ConstructorSeasonEntryRow>> _brandingById(
    int season,
    Set<String> ids,
  ) async {
    if (ids.isEmpty) return const <String, ConstructorSeasonEntryRow>{};
    final List<ConstructorSeasonEntryRow> rows =
        await (select(constructorSeasonEntries)..where(
              (ConstructorSeasonEntries e) =>
                  e.season.equals(season) & e.constructorId.isIn(ids),
            ))
            .get();
    return <String, ConstructorSeasonEntryRow>{
      for (final ConstructorSeasonEntryRow r in rows) r.constructorId: r,
    };
  }

  /// A driver's spans in relevance order (see [sortBySpanRelevance]): the open
  /// span first, then the latest effective start. The first is the current span.
  List<DriverSeasonEntryRow> _sortedSpans(List<DriverSeasonEntryRow> rows) =>
      sortBySpanRelevance<DriverSeasonEntryRow>(
        rows,
        startRound: (DriverSeasonEntryRow r) => r.startRound,
        endRound: (DriverSeasonEntryRow r) => r.endRound,
      );

  /// The roster's authoritative order: race number ascending (unnumbered last),
  /// then the stable display name. Deterministic and independent of row
  /// insertion order and of standings.
  int _byRosterOrder(
    DriverRow aDriver,
    DriverSeasonEntryRow aEntry,
    DriverRow bDriver,
    DriverSeasonEntryRow bEntry,
  ) {
    final int? na = aEntry.raceNumber;
    final int? nb = bEntry.raceNumber;
    if ((na == null) != (nb == null)) return na == null ? 1 : -1;
    if (na != null && nb != null && na != nb) return na.compareTo(nb);
    final int byName = aDriver.fullName.compareTo(bDriver.fullName);
    if (byName != 0) return byName;
    // Two spans of the same driver: the relevance order already applies.
    return (aEntry.startRound ?? 0).compareTo(bEntry.startRound ?? 0);
  }

  // ---------------------------------------------------------------------------
  // Read-model streams
  // ---------------------------------------------------------------------------

  Stream<List<SeasonDriverCard>> watchSeasonDriverCards(int season) =>
      _watch(<ResultSetImplementation<dynamic, dynamic>>[
        drivers,
        driverSeasonEntries,
        constructors,
        constructorSeasonEntries,
        attachedDatabase.driverStandings,
        attachedDatabase.driverMedia,
      ], () => seasonDriverCards(season));

  Stream<List<SeasonTeamCard>> watchSeasonTeamCards(int season) =>
      _watch(<ResultSetImplementation<dynamic, dynamic>>[
        constructors,
        constructorSeasonEntries,
        drivers,
        driverSeasonEntries,
        attachedDatabase.constructorStandings,
        attachedDatabase.constructorMedia,
      ], () => seasonTeamCards(season));

  Stream<DriverProfile?> watchDriverProfile(int season, String driverId) =>
      _watch(<ResultSetImplementation<dynamic, dynamic>>[
        drivers,
        driverSeasonEntries,
        constructors,
        constructorSeasonEntries,
        attachedDatabase.driverStandings,
        attachedDatabase.raceResults,
        attachedDatabase.raceResultEntries,
        attachedDatabase.grandPrixEvents,
        attachedDatabase.driverMedia,
        attachedDatabase.mediaAssets,
        attachedDatabase.mediaAssetVariants,
      ], () => driverProfile(season, driverId));

  Stream<TeamProfile?> watchTeamProfile(int season, String constructorId) =>
      _watch(<ResultSetImplementation<dynamic, dynamic>>[
        constructors,
        constructorSeasonEntries,
        drivers,
        driverSeasonEntries,
        attachedDatabase.constructorStandings,
        attachedDatabase.raceResults,
        attachedDatabase.raceResultEntries,
        attachedDatabase.grandPrixEvents,
        attachedDatabase.constructorMedia,
        attachedDatabase.mediaAssets,
        attachedDatabase.mediaAssetVariants,
      ], () => teamProfile(season, constructorId));

  // ---------------------------------------------------------------------------
  // Streams and counts
  // ---------------------------------------------------------------------------

  Stream<List<SeasonDriver>> watchDriversForSeason(int season) => _watch(
    <ResultSetImplementation<dynamic, dynamic>>[drivers, driverSeasonEntries],
    () => driversForSeason(season),
  );

  Stream<List<SeasonConstructor>> watchConstructorsForSeason(int season) =>
      _watch(<ResultSetImplementation<dynamic, dynamic>>[
        constructors,
        constructorSeasonEntries,
      ], () => constructorsForSeason(season));

  Stream<DriverDetailView?> watchDriverDetail(int season, String driverId) =>
      _watch(<ResultSetImplementation<dynamic, dynamic>>[
        drivers,
        driverSeasonEntries,
        attachedDatabase.driverStandings,
        attachedDatabase.driverMedia,
        attachedDatabase.mediaAssets,
        attachedDatabase.mediaAssetVariants,
      ], () => driverDetail(season, driverId));

  Stream<TeamDetailView?> watchTeamDetail(int season, String constructorId) =>
      _watch(<ResultSetImplementation<dynamic, dynamic>>[
        constructors,
        constructorSeasonEntries,
        driverSeasonEntries,
        drivers,
        attachedDatabase.constructorStandings,
        attachedDatabase.constructorMedia,
        attachedDatabase.mediaAssets,
        attachedDatabase.mediaAssetVariants,
      ], () => teamDetail(season, constructorId));

  Future<int> countDriverSeasonEntries(int season) async {
    final List<DriverSeasonEntryRow> rows = await (select(
      driverSeasonEntries,
    )..where((DriverSeasonEntries e) => e.season.equals(season))).get();
    return rows.length;
  }

  Future<int> countConstructorSeasonEntries(int season) async {
    final List<ConstructorSeasonEntryRow> rows = await (select(
      constructorSeasonEntries,
    )..where((ConstructorSeasonEntries e) => e.season.equals(season))).get();
    return rows.length;
  }

  Future<int> countDriver(String id) async {
    final DriverRow? row = await (select(
      drivers,
    )..where((Drivers d) => d.id.equals(id))).getSingleOrNull();
    return row == null ? 0 : 1;
  }

  Future<int> countConstructor(String id) async {
    final ConstructorRow? row = await (select(
      constructors,
    )..where((Constructors c) => c.id.equals(id))).getSingleOrNull();
    return row == null ? 0 : 1;
  }

  /// Whether a **real** driver identity exists for [id].
  ///
  /// A referential stub is deliberately not counted: it exists only to satisfy a
  /// foreign key, so it is not a materialized local representation of the driver
  /// detail resource and must not suppress the `304` recovery retry (ADR 0012).
  Future<bool> hasResolvedDriver(String id) async {
    final DriverRow? row = await (select(
      drivers,
    )..where((Drivers d) => d.id.equals(id))).getSingleOrNull();
    return row != null && !isUnresolvedIdentityName(row.fullName);
  }

  /// Whether a **real** constructor identity exists for [id]. See
  /// [hasResolvedDriver].
  Future<bool> hasResolvedConstructor(String id) async {
    final ConstructorRow? row = await (select(
      constructors,
    )..where((Constructors c) => c.id.equals(id))).getSingleOrNull();
    return row != null && !isUnresolvedIdentityName(row.name);
  }

  Stream<T> _watch<T>(
    List<ResultSetImplementation<dynamic, dynamic>> tables,
    Future<T> Function() read,
  ) async* {
    yield await read();
    yield* attachedDatabase
        .tableUpdates(TableUpdateQuery.onAllTables(tables))
        .asyncMap((_) => read());
  }

  // ---------------------------------------------------------------------------
  // Read helpers
  // ---------------------------------------------------------------------------

  Future<Map<String, DriverRow>> _driversById(Set<String> ids) async {
    final List<DriverRow> rows = await (select(
      drivers,
    )..where((Drivers d) => d.id.isIn(ids))).get();
    return <String, DriverRow>{for (final DriverRow r in rows) r.id: r};
  }

  Future<Map<String, ConstructorRow>> _constructorsById(Set<String> ids) async {
    final List<ConstructorRow> rows = await (select(
      constructors,
    )..where((Constructors c) => c.id.isIn(ids))).get();
    return <String, ConstructorRow>{
      for (final ConstructorRow r in rows) r.id: r,
    };
  }

  /// Picks the participation entry in force for a (season, driver): the
  /// current span under [sortBySpanRelevance], never whichever row the query
  /// happens to return first.
  Future<DriverSeasonEntryRow?> _currentDriverEntry(
    int season,
    String driverId,
  ) async {
    final List<DriverSeasonEntryRow> rows =
        await (select(driverSeasonEntries)..where(
              (DriverSeasonEntries e) =>
                  e.season.equals(season) & e.driverId.equals(driverId),
            ))
            .get();
    if (rows.isEmpty) return null;
    return _sortedSpans(rows).first;
  }

  /// The constructor's season line-up, derived from the season's driver entries
  /// (the single source of truth for membership), ordered like the season
  /// roster (race number, unnumbered last, then full name). A driver who holds
  /// two spans for the same team (a return) is listed once.
  Future<List<Driver>> _lineupForConstructor(
    int season,
    String constructorId,
  ) async {
    final List<SeasonDriver> roster = await driversForSeason(season);
    final Set<String> seen = <String>{};
    return roster
        .where((SeasonDriver s) => s.entry.constructorId == constructorId)
        .map((SeasonDriver s) => s.driver)
        .where((Driver d) => seen.add(d.id))
        .toList(growable: false);
  }

  int _bySeasonDriver(SeasonDriver a, SeasonDriver b) {
    final int? na = a.entry.raceNumber;
    final int? nb = b.entry.raceNumber;
    if ((na == null) != (nb == null)) return na == null ? 1 : -1;
    if (na != null && nb != null && na != nb) return na.compareTo(nb);
    return a.driver.fullName.compareTo(b.driver.fullName);
  }

  // ---------------------------------------------------------------------------
  // Reference ensuring
  // ---------------------------------------------------------------------------

  Future<void> _ensureSeason(int year) => into(seasons).insert(
    SeasonsCompanion.insert(
      year: Value<int>(year),
      status: SeasonStatus.unknown.wire,
    ),
    mode: InsertMode.insertOrIgnore,
  );

  /// Ensures a `drivers` row exists for [id] as a **referential stub** — the
  /// single creation path for one, shared by every DAO that must satisfy the
  /// foreign key before the driver collection has synchronised.
  ///
  /// The stored name is [kUnresolvedIdentityName], never a name derived from the
  /// identifier. `INSERT OR IGNORE` makes this idempotent and means an identity
  /// that has already synchronised is never downgraded.
  Future<void> ensureDriverIdentity(String id) => into(drivers).insert(
    DriversCompanion.insert(id: id, fullName: kUnresolvedIdentityName),
    mode: InsertMode.insertOrIgnore,
  );

  /// Ensures a `constructors` row exists for [id] as a referential stub. See
  /// [ensureDriverIdentity].
  Future<void> ensureConstructorIdentity(String id) =>
      into(constructors).insert(
        ConstructorsCompanion.insert(id: id, name: kUnresolvedIdentityName),
        mode: InsertMode.insertOrIgnore,
      );

  // ---------------------------------------------------------------------------
  // Mapping
  // ---------------------------------------------------------------------------

  /// Partial companion: only the summary-known identity columns are set; the
  /// detail-owned columns are left absent so an upsert preserves them.
  DriversCompanion _driverIdentityCompanion(Driver d) =>
      DriversCompanion.insert(
        id: d.id,
        fullName: d.fullName,
        shortCode: Value.absentIfNull(d.shortCode),
        permanentNumber: Value.absentIfNull(d.permanentNumber),
        countryCode: Value.absentIfNull(d.countryCode),
      );

  /// Partial companion: only the summary-known identity columns are set.
  ConstructorsCompanion _constructorIdentityCompanion(Constructor c) =>
      ConstructorsCompanion.insert(
        id: c.id,
        name: c.name,
        shortName: Value<String?>(c.shortName),
        colorPrimary: Value<String?>(c.colorPrimary),
      );

  DriversCompanion _driverCompanion(Driver d) => DriversCompanion.insert(
    id: d.id,
    fullName: d.fullName,
    givenName: Value<String?>(d.givenName),
    familyName: Value<String?>(d.familyName),
    shortCode: Value<String?>(d.shortCode),
    permanentNumber: Value<int?>(d.permanentNumber),
    nationality: Value<String?>(d.nationality),
    countryCode: Value<String?>(d.countryCode),
    dateOfBirth: Value<String?>(d.dateOfBirth),
    placeOfBirth: Value<String?>(d.placeOfBirth),
    biography: Value<String?>(d.biography),
  );

  ConstructorsCompanion _constructorCompanion(Constructor c) =>
      ConstructorsCompanion.insert(
        id: c.id,
        name: c.name,
        shortName: Value<String?>(c.shortName),
        nationality: Value<String?>(c.nationality),
        countryCode: Value<String?>(c.countryCode),
        colorPrimary: Value<String?>(c.colorPrimary),
        biography: Value<String?>(c.biography),
      );

  DriverSeasonEntriesCompanion _driverEntryCompanion(DriverSeasonEntry e) =>
      DriverSeasonEntriesCompanion.insert(
        id: e.id,
        season: e.season,
        driverId: e.driverId,
        constructorId: e.constructorId,
        raceNumber: Value<int?>(e.raceNumber),
        role: Value<String?>(e.role?.wire),
        shortCode: Value<String?>(e.shortCode),
        startRound: Value<int?>(e.startRound),
        endRound: Value<int?>(e.endRound),
      );

  ConstructorSeasonEntriesCompanion _constructorEntryCompanion(
    ConstructorSeasonEntry e,
  ) => ConstructorSeasonEntriesCompanion.insert(
    id: e.id,
    season: e.season,
    constructorId: e.constructorId,
    fullName: Value<String?>(e.fullName),
    shortName: Value<String?>(e.shortName),
    colorPrimary: Value<String?>(e.colorPrimary),
    colorSecondary: Value<String?>(e.colorSecondary),
    powerUnit: Value<String?>(e.powerUnit),
    teamPrincipal: Value<String?>(e.teamPrincipal),
    base: Value<String?>(e.base),
    chassis: Value<String?>(e.chassis),
  );

  Driver _driverFrom(DriverRow r, {List<MediaAsset>? media}) => Driver(
    id: r.id,
    fullName: r.fullName,
    givenName: r.givenName,
    familyName: r.familyName,
    shortCode: r.shortCode,
    permanentNumber: r.permanentNumber,
    nationality: r.nationality,
    countryCode: r.countryCode,
    dateOfBirth: r.dateOfBirth,
    placeOfBirth: r.placeOfBirth,
    biography: r.biography,
    media: media,
  );

  Constructor _constructorFrom(ConstructorRow r, {List<MediaAsset>? media}) =>
      Constructor(
        id: r.id,
        name: r.name,
        shortName: r.shortName,
        nationality: r.nationality,
        countryCode: r.countryCode,
        colorPrimary: r.colorPrimary,
        biography: r.biography,
        media: media,
      );

  DriverSeasonEntry _driverEntryFrom(DriverSeasonEntryRow r) =>
      DriverSeasonEntry(
        id: r.id,
        season: r.season,
        driverId: r.driverId,
        constructorId: r.constructorId,
        raceNumber: r.raceNumber,
        role: r.role == null ? null : DriverRole.fromWire(r.role),
        shortCode: r.shortCode,
        startRound: r.startRound,
        endRound: r.endRound,
      );

  ConstructorSeasonEntry _constructorEntryFrom(ConstructorSeasonEntryRow r) =>
      ConstructorSeasonEntry(
        id: r.id,
        season: r.season,
        constructorId: r.constructorId,
        fullName: r.fullName,
        shortName: r.shortName,
        colorPrimary: r.colorPrimary,
        colorSecondary: r.colorSecondary,
        powerUnit: r.powerUnit,
        teamPrincipal: r.teamPrincipal,
        base: r.base,
        chassis: r.chassis,
        driverLineup: null,
      );
}
