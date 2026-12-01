import 'package:flutter/material.dart';

import '../theme/gv_app_surfaces.dart';
import '../theme/gv_primer_roles.dart';

/// The colours of the shared navigation, the matte motorsport plate: the
/// bottom navigation and the segmented selectors.
///
/// Restrained surfaces (the shared header surface and a recessed rail), a flat
/// steel selection plate and quiet ink. Derived from the roles and the shared
/// surfaces; nothing here is specific to one screen.
class GvNavPalette {
  const GvNavPalette({
    required this.surface,
    required this.rail,
    required this.plate,
    required this.onPlate,
    required this.ink,
    required this.idle,
  });

  /// The bar surface.
  final Color surface;

  /// The recessed rail behind a segmented selector.
  final Color rail;

  /// The flat selected plate.
  final Color plate;

  /// Icon and label on the plate.
  final Color onPlate;

  /// The selected destination's name when it stands outside the plate.
  final Color ink;

  /// Unselected icons and labels.
  final Color idle;

  factory GvNavPalette.of(GvPrimerRoles roles) {
    final bool dark = roles.brightness == Brightness.dark;
    return GvNavPalette(
      surface: GvAppSurfaces.header(roles),
      rail: dark ? gvDarkPage : roles.surface.band,
      plate: dark ? const Color(0xFF3F6A8C) : const Color(0xFF365A78),
      onPlate: dark ? const Color(0xFFF2F6FA) : const Color(0xFFFFFFFF),
      ink: roles.text.primary,
      idle: roles.text.secondary,
    );
  }
}
