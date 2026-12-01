import 'package:flutter/material.dart' show Brightness;
import 'package:flutter/painting.dart';

import 'gv_primer_roles.dart';

/// The page behind every redesigned screen in Dark: the deep navy the root
/// screens, the detail screens and the navigation share. (Light keeps the
/// Primer page surface.)
const Color gvDarkPage = Color(0xFF0B121E);

/// The app-bar surface in Dark: one step above [gvDarkPage].
const Color gvDarkHeader = Color(0xFF101926);

/// Dark panel and its heading band, for functional surfaces (results,
/// schedules, circuit and constructor rows).
const Color gvDarkPanel = Color(0xFF161F2D);
const Color gvDarkPanelHead = Color(0xFF202A38);

/// The shared screen surfaces, resolved per theme, so no feature screen
/// carries its own copy of these values.
///
/// * [page] — behind the screen.
/// * [header] — root and detail app bars and the navigation.
/// * [panel] / [panelHead] — a functional panel and its heading band.
/// * [link] — the steel colour of links and "next" markers.
abstract final class GvAppSurfaces {
  static bool _dark(GvPrimerRoles roles) => roles.brightness == Brightness.dark;

  static Color page(GvPrimerRoles roles) =>
      _dark(roles) ? gvDarkPage : roles.surface.page;

  static Color header(GvPrimerRoles roles) =>
      _dark(roles) ? gvDarkHeader : roles.surface.page;

  static Color panel(GvPrimerRoles roles) =>
      _dark(roles) ? gvDarkPanel : const Color(0xFFF7F9FC);

  static Color panelHead(GvPrimerRoles roles) =>
      _dark(roles) ? gvDarkPanelHead : const Color(0xFFEAF0F6);

  /// The steel link colour: navigation affordances (links, chevrons,
  /// "Next", selection). The Ember / Red Oxide `text.accent` is kept for
  /// states that need attention (live, errors, the mock-data banner), not for
  /// neutral descriptive content.
  static Color link(GvPrimerRoles roles) =>
      _dark(roles) ? const Color(0xFFACD3EF) : const Color(0xFF305C7A);
}
