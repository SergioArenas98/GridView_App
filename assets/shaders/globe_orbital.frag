#include <flutter/runtime_effect.glsl>

// Orbital: photographic Earth, lit by the appearance rather than by the
// replay clock. The light appearance is the whole visible planet in
// daylight: Blue Marble graded to sit on Red Horizon's pale ground, with no
// terminator, no night shadow and no city lights. The dark appearance is the
// whole visible planet at night, built for its own character rather than
// darkened from the day: ink-blue seas that hold a faint glow along the
// shelves, land read from the photograph's tones as moonlit slate and mauve
// with lit relief, and the real city lights of Black Marble with a warm
// bloom. Both keep a soft studio key light from the upper left, so the
// sphere keeps its volume, and a thin atmosphere at the limb.
//
// Illumination here is an aesthetic of the appearance. Nothing in it
// represents the sun at the replay clock.

uniform vec4 uDisc;   // centre x, y and radius in logical px; device pixel ratio
uniform vec3 uEast;   // the view's axes on the unit sphere
uniform vec3 uNorth;
uniform vec3 uFront;
uniform vec4 uMode;   // x: 1 dark, 0 light; y: zoom detail 0..1
uniform sampler2D uTerrain;
uniform sampler2D uDay;

out vec4 fragColor;

const float PI = 3.14159265;
const float TAU = 6.28318531;

vec3 rgb(float r, float g, float b) { return vec3(r, g, b) / 255.0; }

vec4 fields(vec2 uv) {
  return texture(uTerrain, vec2(fract(uv.x), clamp(uv.y, 0.0, 1.0)));
}

vec2 lonLatOf(vec3 w) {
  return vec2(atan(w.y, w.x), asin(clamp(w.z, -1.0, 1.0)));
}

vec2 uvOf(vec2 ll) { return vec2(ll.x / TAU + 0.5, 0.5 - ll.y / PI); }

float metresOf(float r) {
  float c = r * 255.0;
  float land = max(c - 128.0, 0.0) / 127.0;
  float sea = max(127.0 - c, 0.0) / 127.0;
  return land * land * 6400.0 - sea * sea * 8000.0;
}

// Signed distance to the coast in degrees, positive on land.
float coastOf(float g) { return (g * 255.0 - 128.0) / 127.0 * 2.5; }

// The sphere's normal tilted by the land's relief, from four elevation taps.
vec3 relief(vec3 w, vec2 ll, vec2 uv, float k) {
  vec2 du = vec2(1.0 / 4096.0, 0.0);
  vec2 dv = vec2(0.0, 1.0 / 2048.0);
  float e = max(metresOf(fields(uv + du).r), 0.0);
  float o = max(metresOf(fields(uv - du).r), 0.0);
  float n = max(metresOf(fields(uv - dv).r), 0.0);
  float s = max(metresOf(fields(uv + dv).r), 0.0);
  float cell = 6371000.0 * TAU / 4096.0;
  float gx = (e - o) / (2.0 * cell * max(cos(ll.y), 0.05));
  float gy = (n - s) / (2.0 * cell);
  vec3 east = vec3(-sin(ll.x), cos(ll.x), 0.0);
  vec3 north = vec3(-sin(ll.y) * cos(ll.x), -sin(ll.y) * sin(ll.x), cos(ll.y));
  return normalize(w - k * (gx * east + gy * north));
}

float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

float grain(vec2 p) {
  vec3 h = fract(vec3(p.xyx) * 0.1031);
  h += dot(h, h.yzx + 33.33);
  return fract((h.x + h.y) * h.z) - 0.5;
}

void main() {
  float dark = uMode.x;
  float detail = uMode.y;
  vec2 frag = FlutterFragCoord().xy;
  float radius = uDisc.z;
  vec2 q = (frag - uDisc.xy) / radius;
  q.y = -q.y;
  float d = length(q);
  float px = 1.0 / (radius * uDisc.w);
  float cover = 1.0 - smoothstep(1.0 - px * 1.2, 1.0 + px * 0.6, d);

  vec2 qs = d > 0.999 ? q / d * 0.999 : q;
  float z = sqrt(max(1.0 - dot(qs, qs), 0.0));
  vec3 sphere = vec3(qs, z);
  vec3 w = qs.x * uEast + qs.y * uNorth + z * uFront;
  vec2 ll = lonLatOf(w);
  vec2 uv = uvOf(ll);
  vec4 f = fields(uv);
  float metres = metresOf(f.r);
  float footprint = px * 57.29578 / sqrt(max(z, 0.06));
  float coast = coastOf(f.g);
  float land = smoothstep(-footprint * 0.7, footprint * 0.7, coast);
  float depth = clamp(-metres / 6000.0, 0.0, 1.0);
  float offshore = max(-coast, 0.0);

  // The studio key light, in view space: upper left, towards the viewer.
  vec3 key = normalize(vec3(-0.46, 0.52, 0.72));
  float wrap = clamp((dot(sphere, key) + 0.35) / 1.35, 0.0, 1.0);
  float lit = clamp(dot(normalize(qs + 1e-5), key.xy) * 0.9 + 0.4, 0.0, 1.0);

  // Relief, lit by the key: the land's own shape over the sphere's.
  vec3 n = relief(w, ll, uv, mix(6.0, 14.0, detail));
  vec3 nv = vec3(dot(n, uEast), dot(n, uNorth), dot(n, uFront));
  float hill = dot(nv, key) - dot(sphere, key);

  vec3 photo = texture(uDay, vec2(fract(uv.x), clamp(uv.y, 0.0, 1.0))).rgb;
  float y = luma(photo);

  vec3 color;
  if (dark < 0.5) {
    // Daylight. The photograph lifted and opened, its oceans leaning towards
    // the lilac blue of the page, its land warmed a little towards rose.
    vec3 sea = mix(pow(photo, vec3(0.78)), rgb(120.0, 150.0, 214.0), 0.18);
    vec3 ground = pow(photo, vec3(0.86));
    ground = mix(vec3(luma(ground)), ground, 0.92) * rgb(255.0, 248.0, 246.0) * 1.04;
    color = mix(sea, ground, land);
    color *= mix(0.78, 1.06, wrap);
    color *= 1.0 + hill * 1.1 * land;
    // A broad soft sheen on open water, quieter as the camera closes in.
    vec3 halfway = normalize(key + vec3(0.0, 0.0, 1.0));
    float sheen = pow(max(dot(sphere, halfway), 0.0), mix(90.0, 200.0, detail));
    color += (1.0 - land) * sheen * mix(0.16, 0.05, detail);
    // The air at the limb, brighter towards the key.
    float limb = pow(1.0 - z, 3.0);
    color = mix(color, rgb(214.0, 226.0, 255.0), limb * 0.8 * (0.65 + 0.35 * lit));
  } else {
    // Night. Seas of ink-blue, deepest over the abyss; the shelves hold a
    // faint glow along every coast.
    vec3 sea = mix(rgb(30.0, 44.0, 82.0), rgb(6.0, 9.0, 24.0), smoothstep(0.0, 0.6, sqrt(depth)));
    sea += exp(-offshore / mix(0.55, 0.25, detail)) * rgb(70.0, 84.0, 150.0) * 0.30;
    // Land from the photograph's tones: forest and rock dark, desert and
    // ice lighter, in slate and mauve; relief lit by the key.
    vec3 ground = mix(rgb(22.0, 19.0, 32.0), rgb(112.0, 100.0, 136.0), smoothstep(0.03, 0.7, y));
    ground = mix(ground, rgb(190.0, 180.0, 214.0), smoothstep(0.55, 0.95, y) * 0.6);
    ground *= 1.0 + hill * 2.2;
    color = mix(sea, ground, land);
    color *= mix(0.5, 1.0, wrap);
    // City lights from Black Marble, geographically as imaged: a warm core
    // and a softer bloom from the neighbouring texels.
    float r = max(footprint * 2.4, 0.3);
    float du = r / 360.0 / max(cos(ll.y), 0.2);
    float dv = r / 180.0;
    float around = (fields(uv + vec2(du, 0.0)).b + fields(uv - vec2(du, 0.0)).b
                  + fields(uv + vec2(0.0, dv)).b + fields(uv - vec2(0.0, dv)).b) * 0.25;
    float core = smoothstep(0.05, 0.75, f.b);
    float bloom = smoothstep(0.03, 0.5, around);
    vec3 lights = core * rgb(255.0, 204.0, 140.0) * 1.3 + bloom * rgb(255.0, 140.0, 84.0) * 0.32;
    color += lights * smoothstep(0.0, 0.25, z);
    // The air at the limb: violet, warming towards Red Horizon away from
    // the key.
    float limb = pow(1.0 - z, 2.4);
    vec3 air = mix(rgb(214.0, 92.0, 110.0), rgb(88.0, 86.0, 176.0), 0.65 + 0.35 * lit);
    color = mix(color, air, limb * (0.5 + 0.3 * lit));
  }

  color += grain(frag * uDisc.w) / 255.0;

  // Beyond the limb: a thin shell of air, then a wide soft glow.
  float outside = max(d - 1.0, 0.0);
  float side = 0.55 + 0.45 * lit;
  float shell = exp(-outside * radius / mix(4.0, 5.5, dark)) * side;
  float wide = exp(-outside * 8.0) * mix(0.2, 0.3, dark) * side;
  float airAlpha = clamp(shell * mix(0.7, 0.5, dark) + wide, 0.0, 1.0);
  float wideShare = wide / (shell * 0.5 + wide + 1e-4);
  vec3 air = mix(mix(rgb(205.0, 218.0, 255.0), rgb(124.0, 128.0, 230.0), dark),
                 mix(rgb(222.0, 208.0, 246.0), rgb(196.0, 84.0, 108.0), dark),
                 wideShare);

  // In the light, a faint shadow where the planet rests on the page.
  vec2 below = q - vec2(0.02, -0.07);
  float rest = exp(-pow(max(length(below) - 0.94, 0.0) / 0.09, 2.0)) * 0.14 * (1.0 - dark);
  vec3 restColor = rgb(70.0, 50.0, 90.0);

  float outAlpha = clamp(airAlpha + rest, 0.0, 1.0);
  vec3 outColor = air * airAlpha + restColor * rest;

  vec4 planet = vec4(clamp(color, 0.0, 1.0), 1.0) * cover;
  fragColor = planet + vec4(outColor, outAlpha) * (1.0 - planet.a);
}
