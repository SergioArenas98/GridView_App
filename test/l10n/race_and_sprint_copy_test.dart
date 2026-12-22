import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/l10n/app_localizations_en.dart';
import 'package:gridview/l10n/app_localizations_es.dart';

/// Sessions other than the race and the sprint say GridView shows race and
/// sprint classifications only (sprint results are published).
void main() {
  test('English names both published classifications', () {
    final AppLocalizationsEn en = AppLocalizationsEn();
    expect(
      en.weekendHoldingRaceResultsOnly,
      'GridView shows race and sprint results only.',
    );
    expect(en.weekendHoldingBandRaceOnly, 'RACE AND SPRINT ONLY');
  });

  test('Spanish names both published classifications', () {
    final AppLocalizationsEs es = AppLocalizationsEs();
    expect(
      es.weekendHoldingRaceResultsOnly,
      'GridView solo muestra resultados de carrera y sprint.',
    );
    expect(es.weekendHoldingBandRaceOnly, 'SOLO CARRERA Y SPRINT');
  });
}
