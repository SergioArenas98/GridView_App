import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';

/// A place on Earth, in degrees.
class GeoPoint {
  const GeoPoint(this.lon, this.lat);

  final double lon, lat;

  @override
  String toString() => 'GeoPoint($lon, $lat)';
}

/// A circuit's layout from the bundled geodata: its centroid and its outline
/// in metres east and north of the centroid.
class CircuitLayout {
  CircuitLayout._(this.source, this.centre, this.outline)
    : bounds = _bounds(outline);

  final String source;
  final GeoPoint centre;
  final List<Offset> outline;
  final Rect bounds;

  static Rect _bounds(List<Offset> points) {
    var left = double.infinity, top = double.infinity;
    var right = -double.infinity, bottom = -double.infinity;
    for (final p in points) {
      if (p.dx < left) left = p.dx;
      if (p.dx > right) right = p.dx;
      if (p.dy < top) top = p.dy;
      if (p.dy > bottom) bottom = p.dy;
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }
}

/// The study's offline map data, built by `tools/geo_build.py`:
/// - Natural Earth land, lakes and borders (public domain), as rings of
///   longitude and latitude, interleaved in a [Float32List];
/// - circuit layouts from bacinger/f1-circuits (MIT).
///
/// Land and lake rings run counter-clockwise in longitude and latitude, holes
/// clockwise.
class GeoData {
  GeoData._({
    required this.land110,
    required this.land50,
    required this.lakes110,
    required this.lakes50,
    required this.borders50,
    required this.circuits,
  });

  factory GeoData.empty() => GeoData._(
    land110: const [],
    land50: const [],
    lakes110: const [],
    lakes50: const [],
    borders50: const [],
    circuits: const {},
  );

  final List<Float32List> land110, land50, lakes110, lakes50, borders50;
  final Map<String, CircuitLayout> circuits;

  /// Venue points keyed by GridView circuit ID, without race-edition outlines.
  /// Source: bacinger/f1-circuits, f1-locations-2026.json (MIT).
  static const venuePoints = <String, GeoPoint>{
    'madrid': GeoPoint(-3.620, 40.471), // es-2026
    'sepang': GeoPoint(101.738, 2.761), // my-1999
  };

  // Host countries for venues with no bundled outline, used only when the API
  // publishes no country: the Bahrain-branded edition's Sepang circuit, and
  // Madring, the Madrid venue of the Spanish Grand Prix.
  static const venueCountries = {'sepang': 'Malaysia', 'madrid': 'Spain'};

  static const attribution =
      'Coastlines: Natural Earth (public domain). Circuit layouts: '
      'bacinger/f1-circuits, MIT, © 2019–2025 Tomislav Bacinger, unofficial.';

  static GeoData? _cached;

  /// The data once [load] has finished, for painters that cannot wait.
  static GeoData? get loaded => _cached;

  static Future<GeoData> load({AssetBundle? bundle}) async {
    if (_cached case final data?) return data;
    final assets = bundle ?? rootBundle;
    Future<List<Float32List>> rings(String name) async =>
        _decode(await assets.load('assets/atlas/geo/$name'));
    final parts = await Future.wait([
      rings('land110.bin'),
      rings('land50.bin'),
      rings('lakes110.bin'),
      rings('lakes50.bin'),
      rings('borders50.bin'),
    ]);
    final circuits =
        jsonDecode(await assets.loadString('assets/atlas/geo/circuits.json'))
            as Map<String, Object?>;
    return _cached = GeoData._(
      land110: parts[0],
      land50: parts[1],
      lakes110: parts[2],
      lakes50: parts[3],
      borders50: parts[4],
      circuits: _layouts(circuits['circuits']! as Map<String, Object?>),
    );
  }

  static List<Float32List> _decode(ByteData data) {
    if (data.lengthInBytes < 8 ||
        String.fromCharCodes(data.buffer.asUint8List(data.offsetInBytes, 4)) !=
            'GVG1') {
      throw const FormatException('Not a GridView geodata file');
    }
    final count = data.getUint32(4, Endian.little);
    var offset = 8;
    final rings = <Float32List>[];
    for (var r = 0; r < count; r++) {
      final n = data.getUint32(offset, Endian.little);
      offset += 4;
      final ring = Float32List(n * 2);
      for (var i = 0; i < n; i++) {
        ring[i * 2] = data.getInt16(offset, Endian.little) / 100;
        ring[i * 2 + 1] = data.getInt16(offset + 2, Endian.little) / 100;
        offset += 4;
      }
      rings.add(ring);
    }
    return List.unmodifiable(rings);
  }

  static Map<String, CircuitLayout> _layouts(Map<String, Object?> json) => {
    for (final MapEntry(:key, :value) in json.entries)
      key: () {
        final row = value! as Map<String, Object?>;
        return CircuitLayout._(
          row['source']! as String,
          GeoPoint(
            (row['lon']! as num).toDouble(),
            (row['lat']! as num).toDouble(),
          ),
          List.unmodifiable([
            for (final p in (row['outline']! as List<Object?>))
              Offset(
                ((p! as List<Object?>)[0]! as num).toDouble(),
                ((p as List<Object?>)[1]! as num).toDouble(),
              ),
          ]),
        );
      }(),
  };
}
