import 'package:flutter/widgets.dart';

/// One piece of text in both supported languages.
@immutable
class ReleaseText {
  const ReleaseText({required this.en, required this.es});

  final String en;
  final String es;

  /// The text for [locale]; any language other than Spanish reads English.
  String resolve(Locale locale) => locale.languageCode == 'es' ? es : en;
}

/// Whether a release is public.
enum ReleaseStatus {
  /// Distributed on Google Play. Shown to everyone.
  published,

  /// Drafted for a coming release. Never shown in production, and it carries
  /// no version number or date until release preparation confirms them.
  upcoming,
}

/// One entry of the "What's new" history.
@immutable
class ReleaseNote {
  const ReleaseNote({
    required this.status,
    required this.changes,
    this.version,
    this.date,
    this.title,
  });

  final ReleaseStatus status;

  /// The public version name. `null` only while [ReleaseStatus.upcoming].
  final String? version;

  /// The publication date as `yyyy-MM-dd`, only where it has been verified.
  /// Never guessed.
  final String? date;

  /// [date] as a calendar date, or `null` when absent or malformed.
  DateTime? get parsedDate => date == null ? null : DateTime.tryParse(date!);

  final ReleaseText? title;

  /// User-visible changes, one short sentence each.
  final List<ReleaseText> changes;
}

/// GridView's release history, **newest first**. The single source of the
/// "What's new" screen: nothing else in the app lists versions.
///
/// ## Maintaining it
///
/// For every public release, in the same change that prepares it
/// (`docs/release/play-store-baseline.md`, "Rules"):
///
/// 1. Take the draft [ReleaseStatus.upcoming] entry, set `status` to
///    [ReleaseStatus.published], and fill in `version` (it must equal the
///    `pubspec.yaml` version name).
/// 2. Add `date` only once the publication date is confirmed.
/// 3. Add a new empty `upcoming` draft above it for the next release if work
///    for it has started.
///
/// English and Spanish are written together; `release_history_test.dart`
/// enforces order, non-empty text and the single-draft rule.
///
/// Only genuinely public releases are listed. Development and staging builds
/// are not releases. Version 1.0.0 (versionCode 2) reached only a closed
/// testing track, and no record survives for 1.1.x (versionCodes 3, 5 and 6),
/// so neither appears.
const List<ReleaseNote> releaseHistory = <ReleaseNote>[
  ReleaseNote(
    status: ReleaseStatus.published,
    version: '2.1.3',
    // Add `date` once the publication date is confirmed.
    title: ReleaseText(
      en: 'A simpler GridView',
      es: 'Una GridView más sencilla',
    ),
    changes: <ReleaseText>[
      ReleaseText(
        en: 'Circuit information is now on each Grand Prix page, below the schedule and results.',
        es: 'La información del circuito está ahora en la página de cada gran premio, debajo del horario y los resultados.',
      ),
      ReleaseText(
        en: 'A cleaner Home, race results and championship standings.',
        es: 'Inicio, resultados y clasificaciones del campeonato más limpios.',
      ),
      ReleaseText(
        en: 'The light and dark theme is now changed only in Settings.',
        es: 'El tema claro u oscuro se cambia ahora solo en Ajustes.',
      ),
    ],
  ),
  ReleaseNote(
    status: ReleaseStatus.published,
    version: '2.0.0',
    title: ReleaseText(en: 'A new GridView', es: 'Una nueva GridView'),
    changes: <ReleaseText>[
      ReleaseText(
        en: 'A new design, built from the ground up.',
        es: 'Un diseño nuevo, creado desde cero.',
      ),
      ReleaseText(
        en: 'The race calendar with the full weekend schedule and race results, updated automatically.',
        es: 'Calendario de carreras con el horario completo de cada fin de semana y los resultados de las carreras, que se actualizan automáticamente.',
      ),
      ReleaseText(
        en: 'Drivers, teams and circuits to explore, and the championship standings.',
        es: 'Pilotos, equipos y circuitos para explorar, y las clasificaciones del campeonato.',
      ),
      ReleaseText(
        en: 'Works offline: what you have already loaded stays available.',
        es: 'Funciona sin conexión: lo que ya has consultado sigue disponible.',
      ),
      ReleaseText(
        en: 'English and Spanish, light and dark themes, and your choice of local or circuit time.',
        es: 'Disponible en español e inglés, con tema claro u oscuro y la opción de ver la hora local o la del circuito.',
      ),
    ],
  ),
  ReleaseNote(
    status: ReleaseStatus.published,
    version: '1.2.1',
    // No date: Play Console's bundle explorer records only the upload
    // (versionCode 7, 2025-04-19; docs/release/data-safety.md §3.5), which is
    // not the rollout date. Add `date` once the real rollout date is confirmed.
    changes: <ReleaseText>[
      ReleaseText(
        en: 'Information about Formula 1 grand prix, drivers and circuits.',
        es: 'Información sobre los grandes premios, pilotos y circuitos de la Fórmula 1.',
      ),
    ],
  ),
];
