import 'package:flutter/material.dart';
import 'package:gridview/core/preferences/preference_values.dart';

/// Keep every compact locale/theme cell and cover both locales and themes
/// on the reference phone. Viewport and text scale are one scenario factor.
const List<(Locale, Size, double, AppThemePreference)> responsiveCases =
    <(Locale, Size, double, AppThemePreference)>[
      (Locale('en'), Size(390, 844), 1, AppThemePreference.dark),
      (Locale('es'), Size(390, 844), 1, AppThemePreference.light),
      (Locale('en'), Size(320, 693), 2, AppThemePreference.dark),
      (Locale('en'), Size(320, 693), 2, AppThemePreference.light),
      (Locale('es'), Size(320, 693), 2, AppThemePreference.dark),
      (Locale('es'), Size(320, 693), 2, AppThemePreference.light),
    ];
