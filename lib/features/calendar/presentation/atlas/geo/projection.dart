import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'geo_data.dart';

const _radians = math.pi / 180;
const earthRadiusKm = 6371.0;

/// A point on the unit sphere: x towards 0° E on the equator, y towards
/// 90° E, z towards the North Pole.
typedef Vec3 = ({double x, double y, double z});

Vec3 unitVector(GeoPoint p) {
  final lat = p.lat * _radians, lon = p.lon * _radians;
  final c = math.cos(lat);
  return (x: c * math.cos(lon), y: c * math.sin(lon), z: math.sin(lat));
}

GeoPoint geoPoint(Vec3 v) => GeoPoint(
  math.atan2(v.y, v.x) / _radians,
  math.atan2(v.z, math.sqrt(v.x * v.x + v.y * v.y)) / _radians,
);

double _dot(Vec3 a, Vec3 b) => a.x * b.x + a.y * b.y + a.z * b.z;

/// The angle between two places, in radians.
double centralAngle(GeoPoint a, GeoPoint b) {
  final lat1 = a.lat * _radians, lat2 = b.lat * _radians;
  final dLat = lat2 - lat1, dLon = (b.lon - a.lon) * _radians;
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLon / 2), 2);
  return 2 * math.asin(math.min(1, math.sqrt(h)));
}

/// Great-circle distance between two places, in kilometres.
double greatCircleKm(GeoPoint a, GeoPoint b) =>
    centralAngle(a, b) * earthRadiusKm;

/// The point a fraction [t] of the way along the great circle from [a] to [b].
GeoPoint slerp(GeoPoint a, GeoPoint b, double t) {
  final va = unitVector(a), vb = unitVector(b);
  final omega = math.acos(_dot(va, vb).clamp(-1.0, 1.0));
  if (omega < 1e-9) return a;
  final s = math.sin(omega);
  final wa = math.sin((1 - t) * omega) / s, wb = math.sin(t * omega) / s;
  return geoPoint((
    x: wa * va.x + wb * vb.x,
    y: wa * va.y + wb * vb.y,
    z: wa * va.z + wb * vb.z,
  ));
}

/// Points along the great circle from [a] to [b], with longitudes unwrapped
/// so a crossing of the date line stays continuous.
List<GeoPoint> greatCircle(GeoPoint a, GeoPoint b, {int steps = 48}) {
  final points = <GeoPoint>[];
  double? previous;
  for (var i = 0; i <= steps; i++) {
    final p = slerp(a, b, i / steps);
    var lon = p.lon;
    if (previous != null) {
      while (lon - previous > 180) {
        lon -= 360;
      }
      while (lon - previous < -180) {
        lon += 360;
      }
    }
    previous = lon;
    points.add(GeoPoint(lon, p.lat));
  }
  return points;
}

/// One ring of geodata, pre-computed on the unit sphere, with a bounding cap
/// so hidden rings are skipped without projecting them.
class SphereRing {
  SphereRing(Float32List lonLat, {this.closed = true})
    : length = lonLat.length ~/ 2,
      xyz = Float32List(lonLat.length ~/ 2 * 3) {
    var cx = 0.0, cy = 0.0, cz = 0.0;
    var area = 0.0;
    for (var i = 0; i < length; i++) {
      final v = unitVector(GeoPoint(lonLat[i * 2], lonLat[i * 2 + 1]));
      xyz[i * 3] = v.x;
      xyz[i * 3 + 1] = v.y;
      xyz[i * 3 + 2] = v.z;
      cx += v.x;
      cy += v.y;
      cz += v.z;
      final j = (i + 1) % length;
      area +=
          lonLat[i * 2] * lonLat[j * 2 + 1] - lonLat[j * 2] * lonLat[i * 2 + 1];
    }
    final norm = math.sqrt(cx * cx + cy * cy + cz * cz);
    centre = norm < 1e-9
        ? (x: 0.0, y: 0.0, z: 1.0)
        : (x: cx / norm, y: cy / norm, z: cz / norm);
    var widest = 0.0;
    for (var i = 0; i < length; i++) {
      final angle = math.acos(
        (xyz[i * 3] * centre.x +
                xyz[i * 3 + 1] * centre.y +
                xyz[i * 3 + 2] * centre.z)
            .clamp(-1.0, 1.0),
      );
      if (angle > widest) widest = angle;
    }
    // Rings that reach round a pole cannot be culled by a cap.
    reach = norm < 1e-9 ? math.pi : widest;
    counterClockwise = area >= 0;
  }

  final int length;
  final Float32List xyz;
  final bool closed;
  late final Vec3 centre;
  late final double reach;
  late final bool counterClockwise;

  static List<SphereRing> all(List<Float32List> rings, {bool closed = true}) =>
      List.unmodifiable([
        for (final ring in rings) SphereRing(ring, closed: closed),
      ]);
}

/// An orthographic view of the globe: [centre] faces the viewer, drawn as a
/// disc of [radius] around [origin] on the screen.
class Globe {
  Globe({required this.centre, required this.radius, required this.origin})
    : _east = (
        x: -math.sin(centre.lon * _radians),
        y: math.cos(centre.lon * _radians),
        z: 0.0,
      ),
      _north = (
        x: -math.sin(centre.lat * _radians) * math.cos(centre.lon * _radians),
        y: -math.sin(centre.lat * _radians) * math.sin(centre.lon * _radians),
        z: math.cos(centre.lat * _radians),
      ),
      _front = unitVector(centre);

  final GeoPoint centre;
  final double radius;
  final Offset origin;
  final Vec3 _east, _north, _front;

  /// The view's axes on the unit sphere: screen right, screen up and towards
  /// the viewer.
  (Vec3, Vec3, Vec3) get axes => (_east, _north, _front);

  /// Where [p], on the far side, shows through the globe; null when it faces
  /// the viewer.
  Offset? projectFar(GeoPoint p) {
    final v = view(unitVector(p));
    if (v.z >= 0) return null;
    return screen(v.x, v.y);
  }

  Vec3 view(Vec3 v) =>
      (x: _dot(v, _east), y: _dot(v, _north), z: _dot(v, _front));

  Offset screen(double x, double y) =>
      Offset(origin.dx + radius * x, origin.dy - radius * y);

  /// The screen position of [p], or null on the far side.
  Offset? project(GeoPoint p, {double lift = 0}) {
    final v = view(unitVector(p));
    final r = 1 + lift;
    final outside = (v.x * v.x + v.y * v.y) * r * r > 1;
    if (v.z <= 0 && !outside) return null;
    return screen(v.x * r, v.y * r);
  }

  /// How far round the globe [p] faces away: 1 in front, 0 at the limb.
  double facing(GeoPoint p) => view(unitVector(p)).z;

  /// The visible cap on a screen of [size]: its angular radius from the
  /// point under the screen's centre, which is [centre] when [origin] is the
  /// screen centre.
  double visibleReach(Size size) {
    final half = Offset(size.width, size.height).distance / 2 / radius;
    return half >= 1 ? math.pi / 2 : math.asin(half);
  }

  bool _culled(SphereRing ring, double reach) {
    if (ring.reach >= math.pi) return false;
    final angle = math.acos(_dot(ring.centre, _front).clamp(-1.0, 1.0));
    return angle - ring.reach > reach;
  }

  /// Adds [rings] to [path], clipped at the horizon. Closed rings follow the
  /// limb between their exit and their next entry in their own winding, so
  /// land stays on the same side of its outline.
  void addRings(Path path, List<SphereRing> rings, {double reach = 1.62}) {
    for (final ring in rings) {
      if (_culled(ring, reach)) continue;
      if (ring.closed) {
        _closedRing(path, ring);
      } else {
        _openLine(path, ring);
      }
    }
  }

  void _openLine(Path path, SphereRing ring) {
    var pen = false;
    Vec3? last;
    for (var i = 0; i < ring.length; i++) {
      final v = view(_at(ring, i));
      if (v.z > 0) {
        if (!pen) {
          if (last != null) {
            final e = _limb(last, v);
            path.moveTo(screen(e.dx, e.dy).dx, screen(e.dx, e.dy).dy);
            final s = screen(v.x, v.y);
            path.lineTo(s.dx, s.dy);
          } else {
            final s = screen(v.x, v.y);
            path.moveTo(s.dx, s.dy);
          }
          pen = true;
        } else {
          final s = screen(v.x, v.y);
          path.lineTo(s.dx, s.dy);
        }
      } else if (pen && last != null) {
        final e = _limb(last, v);
        final s = screen(e.dx, e.dy);
        path.lineTo(s.dx, s.dy);
        pen = false;
      }
      last = v;
    }
  }

  void _closedRing(Path path, SphereRing ring) => _clipClosed(
    path,
    List<Vec3>.generate(ring.length, (i) => view(_at(ring, i))),
    ring.counterClockwise,
  );

  /// Adds the cap of angular [radius] (radians) around [centre], clipped at
  /// the horizon, e.g. the night side, or civil twilight.
  void addCap(Path path, GeoPoint centre, double radius, {int steps = 120}) {
    final a = unitVector(centre);
    // Two unit vectors normal to the cap's centre, so e1 × e2 = a and the
    // ring runs counter-clockwise seen from outside.
    var e1 = (x: -a.y, y: a.x, z: 0.0);
    var norm = math.sqrt(e1.x * e1.x + e1.y * e1.y);
    if (norm < 1e-6) {
      e1 = (x: 1.0, y: 0.0, z: 0.0);
      norm = 1;
    }
    e1 = (x: e1.x / norm, y: e1.y / norm, z: 0.0);
    final e2 = (
      x: a.y * e1.z - a.z * e1.y,
      y: a.z * e1.x - a.x * e1.z,
      z: a.x * e1.y - a.y * e1.x,
    );
    final c = math.cos(radius), r = math.sin(radius);
    final views = <Vec3>[
      for (var k = 0; k < steps; k++)
        view((
          x:
              c * a.x +
              r *
                  (e1.x * math.cos(2 * math.pi * k / steps) +
                      e2.x * math.sin(2 * math.pi * k / steps)),
          y:
              c * a.y +
              r *
                  (e1.y * math.cos(2 * math.pi * k / steps) +
                      e2.y * math.sin(2 * math.pi * k / steps)),
          z:
              c * a.z +
              r *
                  (e1.z * math.cos(2 * math.pi * k / steps) +
                      e2.z * math.sin(2 * math.pi * k / steps)),
        )),
    ];
    if (views.every((v) => v.z <= 0)) {
      // The edge is out of sight: the cap holds all of the view or none.
      if (_dot(a, _front) > c) {
        path.addOval(Rect.fromCircle(center: origin, radius: this.radius));
      }
      return;
    }
    _clipClosed(path, views, true);
  }

  void _clipClosed(Path path, List<Vec3> views, bool ccw) {
    final n = views.length;
    var visible = 0;
    for (final v in views) {
      if (v.z > 0) visible++;
    }
    if (visible == 0) return;
    if (visible == n) {
      for (var i = 0; i < n; i++) {
        final s = screen(views[i].x, views[i].y);
        i == 0 ? path.moveTo(s.dx, s.dy) : path.lineTo(s.dx, s.dy);
      }
      path.close();
      return;
    }
    // Start at an entry: a visible point after a hidden one.
    var start = 0;
    for (var i = 0; i < n; i++) {
      if (views[i].z > 0 && views[(i - 1 + n) % n].z <= 0) {
        start = i;
        break;
      }
    }
    final runs = <(Offset entry, List<Offset> points, Offset exit)>[];
    var i = 0;
    while (i < n) {
      final index = (start + i) % n;
      final v = views[index];
      if (v.z > 0 && views[(index - 1 + n) % n].z <= 0) {
        final entry = _limb(views[(index - 1 + n) % n], v);
        final points = <Offset>[];
        var j = i;
        while (j < n && views[(start + j) % n].z > 0) {
          final w = views[(start + j) % n];
          points.add(Offset(w.x, w.y));
          j++;
        }
        final lastVisible = views[(start + j - 1) % n];
        final exit = _limb(lastVisible, views[(start + j) % n]);
        runs.add((entry, points, exit));
        i = j;
      } else {
        i++;
      }
    }
    if (runs.isEmpty) return;
    // From each exit, the limb leads to the nearest entry in the ring's
    // winding, which need not be the next run in ring order: a coast that
    // dips behind the horizon several times (Eurasia's Arctic, seen over the
    // pole) makes several separate pieces.
    final entries = [for (final run in runs) math.atan2(run.$1.dy, run.$1.dx)];
    final used = List<bool>.filled(runs.length, false);
    for (var first = 0; first < runs.length; first++) {
      if (used[first]) continue;
      var r = first;
      var started = false;
      while (!used[r]) {
        used[r] = true;
        final (entry, points, exit) = runs[r];
        final at = screen(entry.dx, entry.dy);
        started ? path.lineTo(at.dx, at.dy) : path.moveTo(at.dx, at.dy);
        started = true;
        for (final p in points) {
          final s = screen(p.dx, p.dy);
          path.lineTo(s.dx, s.dy);
        }
        final out = screen(exit.dx, exit.dy);
        path.lineTo(out.dx, out.dy);
        final leaving = math.atan2(exit.dy, exit.dx);
        var next = r;
        var nearest = double.infinity;
        for (var k = 0; k < runs.length; k++) {
          var d = ccw ? entries[k] - leaving : leaving - entries[k];
          while (d < 0) {
            d += 2 * math.pi;
          }
          if (d < nearest) {
            nearest = d;
            next = k;
          }
        }
        _arc(path, exit, runs[next].$1, ccw);
        r = next;
      }
      path.close();
    }
  }

  /// Follows the limb from [from] to [to], counter-clockwise (as seen, with
  /// y up) for exterior rings and clockwise for holes.
  void _arc(Path path, Offset from, Offset to, bool counterClockwise) {
    final a = math.atan2(from.dy, from.dx);
    final b = math.atan2(to.dy, to.dx);
    var sweep = b - a;
    if (counterClockwise) {
      while (sweep < 0) {
        sweep += 2 * math.pi;
      }
    } else {
      while (sweep > 0) {
        sweep -= 2 * math.pi;
      }
    }
    final steps = math.max(1, (sweep.abs() / (4 * _radians)).ceil());
    for (var k = 1; k <= steps; k++) {
      final angle = a + sweep * k / steps;
      final s = screen(math.cos(angle), math.sin(angle));
      path.lineTo(s.dx, s.dy);
    }
  }

  /// Where the chord from visible [a] to hidden [b] crosses the limb.
  Offset _limb(Vec3 a, Vec3 b) {
    final t = a.z / (a.z - b.z);
    final x = a.x + (b.x - a.x) * t, y = a.y + (b.y - a.y) * t;
    final norm = math.sqrt(x * x + y * y);
    return norm < 1e-9 ? Offset(x, y) : Offset(x / norm, y / norm);
  }

  static Vec3 _at(SphereRing ring, int i) =>
      (x: ring.xyz[i * 3], y: ring.xyz[i * 3 + 1], z: ring.xyz[i * 3 + 2]);
}
