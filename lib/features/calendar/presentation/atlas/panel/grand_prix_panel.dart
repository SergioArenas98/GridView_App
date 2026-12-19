import 'package:flutter/material.dart';

import '../atlas_link.dart';
import 'race_command_panel.dart';

/// The shared Grand Prix panel beneath the globe and the calendar: Race
/// Command. It keeps the former panel's footprint, so the globe and the
/// Precision calendar above it are laid out as approved.
class GrandPrixPanel extends StatelessWidget {
  const GrandPrixPanel({super.key, required this.link});

  final AtlasLink link;

  static const height = 266.0;

  @override
  Widget build(BuildContext context) => RaceCommandPanel(link: link);
}
