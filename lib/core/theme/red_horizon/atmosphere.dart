import 'dart:ui' as ui;

import 'package:flutter/material.dart';

enum MaterialTexture { print, telemetry, engraving, silver, airflow }

class Atmosphere {
  const Atmosphere({
    required this.a,
    required this.b,
    required this.c,
    required this.wells,
    required this.texture,
    required this.textureStrength,
    this.warp = .08,
    this.grain = .022,
  });

  final Color a, b, c;
  final MeshWells wells;
  final MaterialTexture texture;
  final double textureStrength;
  final double warp, grain;

  List<Color> get lights => [a, b, c];
}

class MeshWells {
  const MeshWells(this.a, this.b, this.c);

  /// Normalized center and horizontal and vertical radii.
  final Rect a, b, c;
  List<Rect> get all => [a, b, c];
}

class AtmosphereProgram extends ThemeExtension<AtmosphereProgram> {
  const AtmosphereProgram(this.program);

  final ui.FragmentProgram? program;

  @override
  AtmosphereProgram copyWith() => this;

  @override
  AtmosphereProgram lerp(covariant AtmosphereProgram? other, double t) =>
      other ?? this;
}

class AtmosphereSurface extends StatefulWidget {
  const AtmosphereSurface({
    super.key,
    required this.ground,
    required this.mesh,
    required this.program,
  });

  final Color ground;
  final Atmosphere mesh;
  final ui.FragmentProgram? program;

  @override
  State<AtmosphereSurface> createState() => _AtmosphereSurfaceState();
}

class _AtmosphereSurfaceState extends State<AtmosphereSurface>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entry;
  late final Animation<double> _light;
  ui.FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    _entry = AnimationController(
      vsync: this,
      value: 1,
      duration: const Duration(milliseconds: 720),
    );
    _light = _entry.drive(CurveTween(curve: Curves.easeOutCubic));
    _shader = widget.program?.fragmentShader();
  }

  @override
  void didUpdateWidget(AtmosphereSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.program != oldWidget.program) {
      _shader?.dispose();
      _shader = widget.program?.fragmentShader();
    }
    if (widget.mesh != oldWidget.mesh &&
        _shader != null &&
        !MediaQuery.disableAnimationsOf(context)) {
      _entry.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _entry.value = 1;
  }

  @override
  void dispose() {
    _entry.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shader = _shader;
    return RepaintBoundary(
      child: CustomPaint(
        isComplex: true,
        painter: shader == null
            ? RadialAtmosphere(widget.ground, widget.mesh)
            : _ShaderAtmosphere(
                shader,
                widget.ground,
                widget.mesh,
                MediaQuery.devicePixelRatioOf(context),
                _light,
              ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class RadialAtmosphere extends CustomPainter {
  const RadialAtmosphere(this.ground, this.mesh);

  final Color ground;
  final Atmosphere mesh;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = ground);
    final lights = mesh.lights;
    final wells = mesh.wells.all;
    for (var i = 0; i < wells.length; i++) {
      final well = wells[i];
      final focus = Offset(well.left * size.width, well.top * size.height);
      canvas.save();
      canvas.translate(focus.dx, focus.dy);
      canvas.scale(well.width * size.width, well.height * size.height);
      final shader = ui.Gradient.radial(Offset.zero, 1.25, [
        lights[i].withValues(alpha: .75),
        lights[i].withValues(alpha: 0),
      ]);
      canvas.drawCircle(Offset.zero, 1.25, Paint()..shader = shader);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(RadialAtmosphere oldDelegate) =>
      ground != oldDelegate.ground || mesh != oldDelegate.mesh;
}

class _ShaderAtmosphere extends CustomPainter {
  _ShaderAtmosphere(
    this.shader,
    this.ground,
    this.mesh,
    this.density,
    this.light,
  ) : super(repaint: light);

  final ui.FragmentShader shader;
  final Color ground;
  final Atmosphere mesh;
  final double density;
  final Animation<double> light;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    var index = 0;
    for (final value in [
      size.width,
      size.height,
      density,
      light.value,
      mesh.warp,
      mesh.grain,
      mesh.texture.index.toDouble(),
      mesh.textureStrength,
    ]) {
      shader.setFloat(index++, value);
    }
    for (final color in [ground, ...mesh.lights]) {
      shader
        ..setFloat(index++, color.r)
        ..setFloat(index++, color.g)
        ..setFloat(index++, color.b);
    }
    for (final well in mesh.wells.all) {
      shader
        ..setFloat(index++, well.left)
        ..setFloat(index++, well.top)
        ..setFloat(index++, well.width)
        ..setFloat(index++, well.height);
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_ShaderAtmosphere oldDelegate) =>
      ground != oldDelegate.ground ||
      mesh != oldDelegate.mesh ||
      shader != oldDelegate.shader ||
      density != oldDelegate.density;
}
