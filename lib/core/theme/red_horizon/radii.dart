import 'package:flutter/material.dart';

/// Approved Angular corner radii, in logical pixels.
enum SurfaceCorner {
  sheet(14),
  dock(12),
  dockSelection(8),
  feature(9),
  atlas(9),
  panel(8),
  compact(7),
  button(7),
  track(6),
  segmentSelection(3),
  profileProgressClip(4),
  progress(1),
  teamRule(.75);

  const SurfaceCorner(this.dp);

  final double dp;

  BorderRadius get circular => BorderRadius.circular(dp);
}
