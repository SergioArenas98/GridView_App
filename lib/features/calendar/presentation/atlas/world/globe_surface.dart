import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../geo/projection.dart';

/// The Orbital planet, drawn by a fragment program per pixel: photographic
/// Earth in daylight in the light appearance, and Earth at night in the dark
/// one, with its air around it. The illumination is an aesthetic of the
/// appearance, not the replay clock's sun. Route, marks and labels stay
/// vector, on top.
///
/// Uniforms:
/// - `uDisc`: the disc's centre and radius in logical pixels, and the device
///   pixel ratio;
/// - `uEast`, `uNorth`, `uFront`: the view's axes on the unit sphere;
/// - `uMode`: 1 in the dark appearance, then the zoom detail (0 for the
///   whole planet, 1 at the pinch-in limit);
/// - `uTerrain`: elevation, coast distance and night lights
///   (`assets/atlas/globe/terrain.webp`);
/// - `uDay`: Blue Marble (`assets/atlas/globe/orbital_day.jpg`).
class GlobeSurface {
  GlobeSurface._(this._shader, this._terrain, this._day);

  final ui.FragmentShader _shader;
  final ui.Image _terrain;
  final ui.Image _day;
  final _slots = <String, List<ui.UniformFloatSlot>?>{};

  static const shaderAsset = 'assets/shaders/globe_orbital.frag';
  static const terrainAsset = 'assets/atlas/globe/terrain.webp';
  static const dayAsset = 'assets/atlas/globe/orbital_day.jpg';

  /// Pinch-out and pinch-in radii, in logical pixels on the reference
  /// viewport, between which the detail rises from 0 to 1.
  static const detailFrom = 190.0, detailTo = 460.0;

  static GlobeSurface? _ready;
  static Future<GlobeSurface?>? _loading;
  static final _images = <String, Future<ui.Image>>{};

  /// The surface if it is loaded; null while it loads, or if it could not be
  /// (a plain disc then stands in).
  static GlobeSurface? get ready => _ready;

  /// Loads the program and textures once. Completes with null when something
  /// is missing.
  static Future<GlobeSurface?> load() => _loading ??= () async {
    try {
      final program = await ui.FragmentProgram.fromAsset(shaderAsset);
      final terrain = await _image(terrainAsset);
      final day = await _image(dayAsset);
      return _ready = GlobeSurface._(program.fragmentShader(), terrain, day);
    } on Object catch (error) {
      debugPrint('Globe surface unavailable: $error');
      return null;
    }
  }();

  static Future<ui.Image> _image(String asset) => _images[asset] ??= () async {
    final buffer = await ui.ImmutableBuffer.fromAsset(asset);
    final codec = await ui.instantiateImageCodecFromBuffer(buffer);
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }();

  void _set(String name, List<double> values) {
    final slots = _slots.putIfAbsent(name, () {
      try {
        return [
          for (var i = 0; i < values.length; i++)
            _shader.getUniformFloat(name, i),
        ];
      } on ArgumentError {
        // The compiler drops a uniform the program does not read.
        return null;
      }
    });
    if (slots == null) return;
    for (var i = 0; i < values.length; i++) {
      slots[i].set(values[i]);
    }
  }

  /// Zoom detail for [radius]: 0 for the whole planet, 1 at the pinch-in
  /// limit.
  static double detail(double radius) =>
      ((radius - detailFrom) / (detailTo - detailFrom)).clamp(0.0, 1.0);

  /// Paints the planet and its air around [globe] onto [canvas].
  void paint(
    Canvas canvas,
    Size size,
    Globe globe, {
    required bool dark,
    required double density,
  }) {
    final (east, north, front) = globe.axes;
    _set('uDisc', [globe.origin.dx, globe.origin.dy, globe.radius, density]);
    _set('uEast', [east.x, east.y, east.z]);
    _set('uNorth', [north.x, north.y, north.z]);
    _set('uFront', [front.x, front.y, front.z]);
    _set('uMode', [dark ? 1 : 0, detail(globe.radius), 0, 0]);
    _shader.setImageSampler(0, _terrain, filterQuality: FilterQuality.medium);
    _shader.setImageSampler(1, _day, filterQuality: FilterQuality.medium);
    // The disc and its air, no further than the screen.
    final reach = globe.radius * 1.22 + 36;
    final area = Rect.fromCircle(
      center: globe.origin,
      radius: reach,
    ).intersect(Offset.zero & size);
    if (area.isEmpty) return;
    canvas.drawRect(area, Paint()..shader = _shader);
  }
}
