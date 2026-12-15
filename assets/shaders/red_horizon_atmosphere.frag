#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uDensity;
uniform float uProgress;
uniform float uWarp;
uniform float uGrain;
uniform float uTexture;
uniform float uTextureStrength;
uniform vec3 uGround;
uniform vec3 uA;
uniform vec3 uB;
uniform vec3 uC;
uniform vec4 uWellA;
uniform vec4 uWellB;
uniform vec4 uWellC;

out vec4 fragColor;

float influence(vec2 position, vec4 well) {
  vec2 distance = (position - well.xy) / well.zw;
  return exp(-1.5 * dot(distance, distance));
}

float pixelGrain(vec2 pixel) {
  vec3 hash = fract(vec3(pixel.xyx) * 0.1031);
  hash += dot(hash, hash.yzx + 33.33);
  return fract((hash.x + hash.y) * hash.z) - 0.5;
}

// The marks sit in an edge of the light field. Core reading surfaces are
// quiet, and the pattern is anchored to the viewport during a scroll.
float materialMark(vec2 pixel, vec2 uv, float a, float b, float c) {
  if (uTexture < 0.5) {
    vec2 printCell = fract(mat2(0.94, -0.34, 0.34, 0.94) * pixel / 4.8) - 0.5;
    float dotInk = 1.0 - smoothstep(0.14, 0.35, length(printCell));
    return -dotInk * a * smoothstep(0.48, 0.96, uv.x);
  }
  if (uTexture < 1.5) {
    float trace = 1.0 - smoothstep(0.04, 0.20, abs(fract(pixel.y / 5.2) - 0.5));
    return trace * a * smoothstep(0.52, 1.0, uv.x);
  }
  if (uTexture < 2.5) {
    float curve = uv.x * 7.7 + 4.2 * uv.y * uv.y + sin(uv.y * 5.0) * 0.48;
    float etched = smoothstep(0.88, 0.985, cos(6.28318 * curve));
    return etched * b * (1.0 - smoothstep(0.1, 0.37, uv.x));
  }
  if (uTexture < 3.5) {
    float diagonal = uv.x - 0.52 - pow(uv.y - 0.18, 2.0) * 0.74;
    return exp(-28.0 * diagonal * diagonal) * a;
  }
  float airflow = uv.y * 22.0 + 1.3 * sin(uv.x * 2.8 - uv.y * 0.7);
  float polished = pow(max(0.0, sin(airflow)), 8.0);
  return polished * max(a, c) * smoothstep(0.46, 1.0, uv.x);
}

void main() {
  vec2 coordinate = FlutterFragCoord().xy;
  vec2 uv = coordinate / uSize;
  float entering = 1.0 - uProgress;
  vec2 field = uv + uWarp * vec2(
    sin(3.2 * uv.y + 0.55 * uv.x),
    sin(2.4 * uv.x - 1.2 * uv.y)
  );
  float a = influence(field + vec2(0.055, -0.02) * entering, uWellA);
  float b = influence(field - vec2(0.035, 0.035) * entering, uWellB);
  float c = influence(field + vec2(0.007, 0.043) * entering, uWellC);

  vec3 color = (uGround * 0.56 + uA * a + uB * b + uC * c) / (0.56 + a + b + c);
  float texture = materialMark(coordinate, uv, a, b, c) * uTextureStrength;
  float grain = pixelGrain(floor(coordinate * uDensity)) * uGrain;
  fragColor = vec4(clamp(color + texture + grain, 0.0, 1.0), 1.0);
}
