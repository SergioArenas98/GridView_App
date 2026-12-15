part of 'red_horizon.dart';

const _redHorizonWells = MeshWells(
  Rect.fromLTWH(1.1, 0.1, 0.65, 0.36),
  Rect.fromLTWH(-0.25, 0.78, 0.88, 0.53),
  Rect.fromLTWH(1, 0.97, 0.94, 0.38),
);

const redHorizonLight = MeridianPalette(
  brightness: Brightness.light,
  canvas: Color(0xffe3dadd),
  // Keep the Atlas water blend anchored to the Round 2 canvas color.
  backdropGround: Color(0xffded5d8),
  surface: Color(0xffebe9ec),
  ink: Color(0xff241d25),
  muted: Color(0xff453b45),
  line: Color(0xffb6a2a9),
  accent: Color(0xff872733),
  tint: Color(0xfff1cbd2),
  sea: Color(0xff304459),
  raisedSurface: Color(0xffddd8df),
  film: Color(0xff160e14),
  filmAccent: Color(0xfff9c4be),
  rim: Color(0xfffff8f7),
  mapWater: Color(0xffe1d7de),
  mapLand: Color(0xffa98f9d),
  panelOpacity: .93,
  atmosphere: Atmosphere(
    a: Color(0xffe9abb8),
    b: Color(0xffbdc1c8),
    c: Color(0xffedd9d6),
    wells: _redHorizonWells,
    texture: MaterialTexture.print,
    warp: 0.074,
    grain: 0.02,
    textureStrength: 0.034,
  ),
);

const redHorizonDark = MeridianPalette(
  brightness: Brightness.dark,
  canvas: Color(0xff231e27),
  surface: Color(0xff242730),
  ink: Color(0xfff7f0f2),
  muted: Color(0xffe4d7df),
  line: Color(0xff675465),
  accent: Color(0xffffd0d6),
  tint: Color(0xff4c2b35),
  sea: Color(0xffdbe7fc),
  raisedSurface: Color(0xff433039),
  film: Color(0xff0c0b0c),
  filmAccent: Color(0xfff8b5b4),
  rim: Color(0xfff8c2c7),
  mapWater: Color(0xff35313f),
  mapLand: Color(0xff787884),
  panelOpacity: .90,
  atmosphere: Atmosphere(
    a: Color(0xffb24b54),
    b: Color(0xff1b2635),
    c: Color(0xff7a2621),
    wells: _redHorizonWells,
    texture: MaterialTexture.print,
    warp: 0.074,
    grain: 0.02,
    textureStrength: 0.034,
  ),
);
