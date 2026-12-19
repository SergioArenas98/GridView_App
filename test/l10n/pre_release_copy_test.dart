import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/l10n/app_localizations.dart';

/// Copy corrections from the real-data audit (2026-12-19).
void main() {
  final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
  final AppLocalizations es = lookupAppLocalizations(const Locale('es'));

  test('exactly one point reads in the singular (m2)', () {
    expect(en.standingsPointsSemantics('1'), '1 point');
    expect(en.standingsPointsSemantics('0'), '0 points');
    expect(en.standingsPointsSemantics('0.5'), '0.5 points');
    expect(en.standingsPointsSemantics('25'), '25 points');
    expect(es.standingsPointsSemantics('1'), '1 punto');
    expect(es.standingsPointsSemantics('18'), '18 puntos');
  });

  test('every season-unavailable state uses one title (m3)', () {
    final List<String> english = <String>{
      en.calendarSeasonUnavailableTitle,
      en.homeSeasonUnavailableTitle,
      en.standingsSeasonUnavailableTitle,
      en.exploreSeasonUnavailableTitle,
      en.detailSeasonUnavailableTitle,
    }.toList();
    expect(english, <String>['Season unavailable']);
    final List<String> spanish = <String>{
      es.calendarSeasonUnavailableTitle,
      es.homeSeasonUnavailableTitle,
      es.standingsSeasonUnavailableTitle,
      es.exploreSeasonUnavailableTitle,
      es.detailSeasonUnavailableTitle,
    }.toList();
    expect(spanish, <String>['Temporada no disponible']);
  });
}
