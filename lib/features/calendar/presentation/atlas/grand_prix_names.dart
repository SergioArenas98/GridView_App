import 'dart:ui' show PlatformDispatcher;

import '../../../shared/domain/entities/grand_prix.dart';

/// How a Grand Prix is named in Season Atlas now that the panel no longer
/// carries a separate *Grand Prix* line: by place, not by adjective.
///
/// A presentation mapping only. The fixtures and the domain model keep the
/// official event names (`Chinese Grand Prix`); this reads the circuit's id,
/// which is stable, and answers in English or Spanish. Established event
/// identities stay: Emilia-Romagna is not Italy, Miami and Las Vegas are not
/// the United States, and Mexico City and São Paulo keep their city.
///
/// An event the table does not know falls back to its official name without
/// ` Grand Prix`, so a new calendar degrades to the old behaviour.
const Map<String, ({String en, String es})> _names = {
  'bahrain': (en: 'Bahrain', es: 'Baréin'),
  'saudi-arabia': (en: 'Saudi Arabia', es: 'Arabia Saudí'),
  'australia': (en: 'Australia', es: 'Australia'),
  'japan': (en: 'Japan', es: 'Japón'),
  'china': (en: 'China', es: 'China'),
  'miami': (en: 'Miami', es: 'Miami'),
  'imola': (en: 'Emilia-Romagna', es: 'Emilia-Romaña'),
  'monaco': (en: 'Monaco', es: 'Mónaco'),
  'canada': (en: 'Canada', es: 'Canadá'),
  'spain': (en: 'Spain', es: 'España'),
  'austria': (en: 'Austria', es: 'Austria'),
  'britain': (en: 'Great Britain', es: 'Gran Bretaña'),
  'hungary': (en: 'Hungary', es: 'Hungría'),
  'belgium': (en: 'Belgium', es: 'Bélgica'),
  'netherlands': (en: 'Netherlands', es: 'Países Bajos'),
  'italy': (en: 'Italy', es: 'Italia'),
  'azerbaijan': (en: 'Azerbaijan', es: 'Azerbaiyán'),
  'singapore': (en: 'Singapore', es: 'Singapur'),
  'usa': (en: 'United States', es: 'Estados Unidos'),
  'mexico': (en: 'Mexico City', es: 'Ciudad de México'),
  'brazil': (en: 'São Paulo', es: 'São Paulo'),
  'las-vegas': (en: 'Las Vegas', es: 'Las Vegas'),
  'qatar': (en: 'Qatar', es: 'Catar'),
  'abu-dhabi': (en: 'Abu Dhabi', es: 'Abu Dabi'),
  'portimao': (en: 'Portugal', es: 'Portugal'),
  'istanbul-park': (en: 'Turkey', es: 'Turquía'),
};

/// The language the Atlas speaks: Spanish on a Spanish device, English
/// otherwise.
String atlasLanguage([PlatformDispatcher? dispatcher]) =>
    (dispatcher ?? PlatformDispatcher.instance).locale.languageCode == 'es'
    ? 'es'
    : 'en';

/// The place a [race] is named by, in [language] (`en` or `es`), in the
/// case the fixtures give it; callers upper-case it for display.
String grandPrixPlace(GrandPrix race, {String language = 'en'}) {
  final names = switch (race.circuitId) {
    'madrid' => (en: 'Madrid', es: 'Madrid'),
    'barcelona-catalunya' when race.name.contains('Barcelona') => null,
    _ => _names[atlasLayoutKey(race.circuitId)],
  };
  if (names == null) {
    return race.name.replaceFirst(
      RegExp(r'\s+Grand Prix$', caseSensitive: false),
      '',
    );
  }
  return language == 'es' ? names.es : names.en;
}

/// Verified aliases from production circuit identities to the Lab's bundled
/// circuit keys. A Grand Prix name never identifies its circuit geometry.
String atlasLayoutKey(String id) => switch (id) {
  'bahrain-international' => 'bahrain',
  'jeddah-corniche' => 'saudi-arabia',
  'albert-park' => 'australia',
  'suzuka' => 'japan',
  'shanghai' => 'china',
  'gilles-villeneuve' => 'canada',
  'barcelona-catalunya' => 'spain',
  'spielberg' => 'austria',
  'silverstone' => 'britain',
  'hungaroring' => 'hungary',
  'spa-francorchamps' => 'belgium',
  'zandvoort' => 'netherlands',
  'monza' => 'italy',
  'baku' => 'azerbaijan',
  'marina-bay' => 'singapore',
  'circuit-of-the-americas' => 'usa',
  'hermanos-rodriguez' => 'mexico',
  'jose-carlos-pace' => 'brazil',
  'las-vegas-strip' => 'las-vegas',
  'lusail' => 'qatar',
  'yas-marina' => 'abu-dhabi',
  _ => id,
};

const _eventCodes = <String, String>{
  'bahrain': 'BHR',
  'saudi-arabia': 'SAU',
  'australia': 'AUS',
  'japan': 'JPN',
  'china': 'CHN',
  'miami': 'MIA',
  'imola': 'EMI',
  'monaco': 'MON',
  'canada': 'CAN',
  'spain': 'ESP',
  'austria': 'AUT',
  'britain': 'GBR',
  'hungary': 'HUN',
  'belgium': 'BEL',
  'netherlands': 'NED',
  'italy': 'ITA',
  'azerbaijan': 'AZE',
  'singapore': 'SGP',
  'usa': 'USA',
  'mexico': 'MXC',
  'brazil': 'SAP',
  'las-vegas': 'LVG',
  'qatar': 'QAT',
  'abu-dhabi': 'ABU',
  'portimao': 'POR',
  'istanbul-park': 'TUR',
};

String atlasEventCode(GrandPrix race) => switch (race.circuitId) {
  'madrid' => 'MAD',
  'barcelona-catalunya' when race.name.contains('Barcelona') => 'BCN',
  _ =>
    _eventCodes[atlasLayoutKey(race.circuitId)] ??
        String.fromCharCodes(grandPrixPlace(race).runes.take(3)).toUpperCase(),
};
