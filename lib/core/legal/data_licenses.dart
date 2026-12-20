import 'package:flutter/foundation.dart';

/// Licence screen entry for the Jolpica F1 data GridView adapts.
///
/// Wording from `content/attribution/data-sources.json` and the licence note in
/// `content/registries/circuits.json` (ADR 0019 D5).
const String jolpicaLicensePackage = 'Jolpica F1 data';

/// Licence screen entry for the venue time zones (ADR 0033 D4).
///
/// Kept out of `content/attribution/data-sources.json` on purpose: a new
/// attribution version would change every release's `attributionVersion`.
const String timeZoneLicensePackage = 'Circuit time zones';

const String _jolpicaNotice =
    'Formula 1 data is adapted from Jolpica F1 '
    '(https://github.com/jolpica/jolpica-f1) and is available under the '
    'Creative Commons Attribution-NonCommercial-ShareAlike 4.0 International '
    'licence (CC BY-NC-SA 4.0, '
    'https://creativecommons.org/licenses/by-nc-sa/4.0/).\n\n'
    'Terms: https://github.com/jolpica/jolpica-f1/blob/main/TERMS.md\n\n'
    'ShareAlike: this adapted material, and any dataset derived from it, stays '
    'available under the same licence, with this attribution retained.\n\n'
    'Jolpica F1 does not guarantee uptime, availability or correctness of the '
    'data. GridView transforms and normalizes the data and is unofficial, not '
    'affiliated with Formula 1 or the FIA.';

const String _timeZoneNotice =
    'Time zones are looked up from the Jolpica F1 circuit coordinates in data '
    'from timezone-boundary-builder by Evan Siroky '
    '(https://github.com/evansiroky/timezone-boundary-builder), made available '
    'under the Open Database License (ODbL) 1.0 '
    '(https://opendatacommons.org/licenses/odbl/1-0/), through the tz-lookup '
    'package.';

bool _registered = false;

/// Makes the data-source notices available in the app's licence screen.
void registerDataLicenses() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(<String>[
      jolpicaLicensePackage,
    ], _jolpicaNotice);
    yield const LicenseEntryWithLineBreaks(<String>[
      timeZoneLicensePackage,
    ], _timeZoneNotice);
  });
}
