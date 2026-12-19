import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

bool _registered = false;

/// Makes the bundled globe and circuit attribution available in app licences.
void registerAtlasLicenses() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Season Atlas geography and circuit outlines',
    ], await rootBundle.loadString('assets/atlas/geo/NOTICE.txt'));
    yield LicenseEntryWithLineBreaks(const [
      'Season Atlas globe imagery',
    ], await rootBundle.loadString('assets/atlas/globe/NOTICE.txt'));
  });
}
