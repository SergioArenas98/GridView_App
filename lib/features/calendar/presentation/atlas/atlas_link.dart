import 'package:flutter/material.dart';

import 'atlas_facts.dart';
import 'geo/geo_data.dart';

/// The shared Atlas and Calendar selection, backed by the production branch.
class AtlasLink {
  const AtlasLink({
    required this.facts,
    required this.geo,
    required this.round,
    required this.selectRound,
    required this.open,
    required this.onTheme,
    this.buildLabel,
  });

  final AtlasFacts facts;
  final GeoData geo;
  final AtlasRound round;
  final ValueChanged<AtlasRound> selectRound, open;
  final VoidCallback onTheme;
  final String? buildLabel;
}
