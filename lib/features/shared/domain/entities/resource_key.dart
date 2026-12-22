/// Builds the canonical resource keys used by [ResourceSyncState] and the
/// `resource_sync_metadata` table.
///
/// Every season-scoped resource embeds its season, so keys never collide across
/// seasons (`home:2025` vs `home:2026`, `driver:max-verstappen:2025` vs
/// `driver:max-verstappen:2026`). Keys are assembled from stable identifiers
/// only — never a display name — through this single builder rather than
/// hand-assembled strings scattered across the codebase.
class ResourceKey {
  const ResourceKey._();

  /// The first-launch aggregate (`GET /v1/bootstrap`).
  ///
  /// Bootstrap is **one** HTTP representation with **one** ETag, so it owns a
  /// single unscoped key. The compact families it carries never acquire
  /// bootstrap's validator or provenance under their own keys — each individual
  /// endpoint earns its own metadata only when its own representation is
  /// refreshed (see ADR 0014).
  static String bootstrap() => 'bootstrap';

  /// The current-season resource (`GET /v1/seasons/current`).
  static String currentSeason() => 'season:current';

  /// Season metadata (`GET /v1/seasons/{season}`).
  static String season(int season) => 'season:$season';

  /// The Home view for a specific [season].
  ///
  /// Home is a **season-scoped** representation: the server serves a different
  /// Home per season, so its validator, provenance and attempt metadata belong
  /// to a specific year. There is deliberately no unscoped or "current" Home
  /// key — a caller that does not yet know the season cannot build a canonical
  /// key, and must resolve the season first rather than invent one.
  static String home(int season) => 'home:$season';

  static String calendar(int season) => 'calendar:$season';

  static String driverStandings(int season) => 'standings:drivers:$season';

  static String constructorStandings(int season) =>
      'standings:constructors:$season';

  static String drivers(int season) => 'drivers:$season';

  static String driver(String driverId, int season) =>
      'driver:$driverId:$season';

  static String constructors(int season) => 'constructors:$season';

  static String constructor(String constructorId, int season) =>
      'constructor:$constructorId:$season';

  static String circuits(int season) => 'circuits:$season';

  static String circuit(String circuitId, int season) =>
      'circuit:$circuitId:$season';

  static String grandPrix(int season, int round) => 'grand-prix:$season:$round';

  static String grandPrixResults(int season, int round) =>
      'grand-prix-results:$season:$round';

  /// A sprint weekend's sprint classification
  /// (`GET /v1/seasons/{season}/grand-prix/{round}/sprint-results`).
  static String grandPrixSprintResults(int season, int round) =>
      'grand-prix-sprint-results:$season:$round';

  /// The curated content/media manifest (`GET /v1/content/manifest`).
  static String contentManifest() => 'content:manifest';

  /// One season's media catalog (`GET /v1/seasons/{season}/media`, ADR 0032).
  static String seasonMedia(int season) => 'media:$season';
}
