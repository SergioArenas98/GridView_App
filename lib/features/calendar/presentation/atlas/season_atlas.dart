import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart' show RenderProxyBox;
import 'package:flutter/services.dart';

import '../../../../core/theme/red_horizon/blade_border.dart';
import '../../../../core/theme/red_horizon/red_horizon.dart';
import 'atlas_facts.dart';
import 'atlas_link.dart';
import 'calendar/season_calendar.dart';
import 'geo/geo_data.dart';
import 'geo/projection.dart';
import 'grand_prix_names.dart';
import 'kit.dart';
import 'panel/grand_prix_panel.dart';
import 'world/globe_painter.dart';
import 'world/globe_surface.dart';

/// How the Atlas shows the season: where, on the globe, or when, by month
/// and week.
enum AtlasView { atlas, calendar }

/// Season Atlas: World Atlas's globe and Race Calendar's season grid, two
/// readings of one season under one header and above one round panel.
///
/// The globe fills the screen. Turn it, pinch it, tap a round; it flies to
/// whatever is selected, from the panel's steps and season scale or from
/// Home's Race Strip. The calendar replaces it in the same room and selects
/// rounds for the panel; a round chosen there is flown to on the way back.
class SeasonAtlas extends StatefulWidget {
  const SeasonAtlas({
    super.key,
    required this.link,
    required this.onRefresh,
    this.notice,
  });

  final AtlasLink link;
  final Widget? notice;
  final VoidCallback onRefresh;

  @override
  State<SeasonAtlas> createState() => SeasonAtlasState();
}

class SeasonAtlasState extends State<SeasonAtlas>
    with TickerProviderStateMixin {
  /// The framings the former Round and Season views flew to.
  static const roundZoom = 1.75, seasonZoom = 1.0;

  /// Pinch limits: the whole globe with a margin, to a little past the round
  /// framing, where the 1:50m coastlines, lakes and borders come in.
  static const minZoom = .95, maxZoom = 2.4;

  late GeoPoint centre;
  double zoom = roundZoom;
  AtlasView view = AtlasView.atlas;

  /// The stale-data notice's measured height, 0 until first laid out.
  double _noticeHeight = 0;

  /// The camera is not on the selected round: it was chosen in the calendar.
  /// The globe flies to it when it comes back.
  bool behind = false;

  late final AnimationController flight = AnimationController(vsync: this)
    ..addListener(_fly)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) remember();
    });
  late final AnimationController inertia = AnimationController.unbounded(
    vsync: this,
  )..addListener(_coast);
  late final AnimationController reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
    value: 1,
  );
  late final AnimationController pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  /// 0 on the globe, 1 on the calendar.
  late final AnimationController swap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  /// The swap in one eased value, for what travels (the slight scale and
  /// slide) and for the pointer and semantics hand-over.
  late final Animation<double> toCalendar = CurvedAnimation(
    parent: swap,
    curve: Curves.easeInOutCubic,
  );

  /// The two views change places rather than cross-fade: the one leaving is
  /// gone by the middle, the one arriving begins as it goes, so there is no
  /// moment of both at half strength.
  late final Animation<double> globeShown = ReverseAnimation(
    CurvedAnimation(
      parent: swap,
      curve: const Interval(0, .55, curve: Curves.easeIn),
    ),
  );
  late final Animation<double> calendarShown = CurvedAnimation(
    parent: swap,
    curve: const Interval(.35, 1, curve: Curves.easeOut),
  );

  GeoPoint? _from, _to;
  double _zFrom = 1, _zTo = 1, _dip = 0;

  /// A flight that interrupts another keeps the momentum: it sets off at
  /// speed instead of easing in from a standstill.
  Curve _curve = Curves.easeInOutCubic;
  Offset _coastDirection = Offset.zero;
  double _coasted = 0, _scaleStart = 1, _radius = 1;
  bool placed = false;

  AtlasFacts get facts => widget.link.facts;
  GlobeLayers get layers => GlobeLayers.of(widget.link.geo);
  bool get still => MediaQuery.disableAnimationsOf(context);

  /// Zoomed out, a flight keeps the zoom; otherwise it comes in at least to
  /// the round framing, as the former Round and Season views did. A flight
  /// dips the zoom on its way, so one that is interrupted by another is judged
  /// by the zoom it was heading for, not the dip it was in.
  double get selectionZoom {
    final resting = flight.isAnimating ? _zTo : zoom;
    return resting < 1.3 ? resting : math.max(resting, roundZoom);
  }

  @override
  void initState() {
    super.initState();
    centre = widget.link.round.where ?? const GeoPoint(0, 0);
    if (GlobeSurface.ready == null) {
      GlobeSurface.load().then((surface) {
        if (surface != null && mounted) setState(() {});
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (placed) return;
    placed = true;
    final stored = PageStorage.maybeOf(
      context,
    )?.readState(context, identifier: _storageKey);
    if (stored case (
      final int kept,
      final double lon,
      final double lat,
      final double z,
      final int v,
    )) {
      view = AtlasView.values[v];
      swap.value = view == AtlasView.calendar ? 1 : 0;
      final onRound = kept == widget.link.round.round;
      if (onRound || view == AtlasView.calendar) {
        centre = GeoPoint(lon, lat);
        zoom = z;
        behind = !onRound;
        _syncPulse();
        return;
      }
    }
    _syncPulse();
    if (still) return;
    // The entrance: from the opener, the route runs to the selected round.
    centre =
        facts.rounds.where((round) => round.where != null).firstOrNull?.where ??
        centre;
    zoom = 1.15;
    reveal.forward(from: 0);
    if (widget.link.round.where case final target?) {
      flyTo(target, toZoom: roundZoom, minimum: 1300);
    }
  }

  @override
  void didUpdateWidget(SeasonAtlas oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.link.round;
    final after = widget.link.round;
    if (before.round == after.round &&
        before.where?.lat == after.where?.lat &&
        before.where?.lon == after.where?.lon) {
      _syncPulse();
      return;
    }
    _syncPulse();
    if (view == AtlasView.atlas) {
      if (after.where case final target?) {
        flyTo(target, toZoom: selectionZoom);
      } else {
        flight.stop();
        remember();
      }
    } else {
      behind = after.where != null;
      remember();
    }
  }

  @override
  void dispose() {
    flight.dispose();
    inertia.dispose();
    reveal.dispose();
    pulse.dispose();
    swap.dispose();
    super.dispose();
  }

  /// Keeps the camera and the view for the way back from a weekend or
  /// another destination. A camera left behind is stored against no round.
  Object get _storageKey => ('atlas', widget.link.round.entry.season);

  void remember() {
    if (!mounted) return;
    PageStorage.maybeOf(context)?.writeState(context, (
      behind ? -1 : widget.link.round.round,
      centre.lon,
      centre.lat,
      zoom,
      view.index,
    ), identifier: _storageKey);
  }

  /// The next race's pulse runs only while the globe is showing.
  void _syncPulse() {
    if (view == AtlasView.atlas && !still && facts.focus != null) {
      if (!pulse.isAnimating) pulse.repeat();
    } else {
      pulse.stop();
    }
  }

  void flyTo(GeoPoint target, {double? toZoom, int minimum = 0}) {
    inertia.stop();
    final angle = centralAngle(centre, target);
    if (still || angle < 1e-5 && toZoom == zoom) {
      setState(() {
        centre = target;
        zoom = toZoom ?? zoom;
      });
      remember();
      return;
    }
    final interrupting = flight.isAnimating;
    _curve = interrupting ? Curves.easeOutCubic : Curves.easeInOutCubic;
    _from = centre;
    _to = target;
    _zFrom = zoom;
    _zTo = toZoom ?? (interrupting ? _zTo : zoom);
    _dip = (angle / math.pi * .7).clamp(0.0, .48);
    flight.duration = Duration(
      milliseconds: math.max(minimum, (460 + 760 * angle / math.pi).round()),
    );
    flight.forward(from: 0);
  }

  void _fly() {
    final from = _from, to = _to;
    if (from == null || to == null) return;
    final t = _curve.transform(flight.value);
    setState(() {
      centre = slerp(from, to, t);
      zoom = lerpDouble(_zFrom, _zTo, t)! * (1 - _dip * math.sin(math.pi * t));
    });
  }

  void _turn(Offset delta) {
    final k = 180 / math.pi / _radius;
    final lat = (centre.lat + delta.dy * k).clamp(-70.0, 78.0);
    final scale = math.max(.3, math.cos(centre.lat * math.pi / 180));
    var lon = centre.lon - delta.dx * k / scale;
    lon = (lon + 540) % 360 - 180;
    centre = GeoPoint(lon, lat);
  }

  void _coast() {
    final step = inertia.value - _coasted;
    _coasted = inertia.value;
    setState(() => _turn(_coastDirection * step));
  }

  /// Past a limit the pinch meets resistance, and springs back on release.
  static double resist(double raw) {
    if (raw < minZoom) return minZoom * math.pow(raw / minZoom, .3).toDouble();
    if (raw > maxZoom) return maxZoom * math.pow(raw / maxZoom, .3).toDouble();
    return raw;
  }

  void _onScaleStart(ScaleStartDetails details) {
    flight.stop();
    inertia.stop();
    _scaleStart = zoom;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    setState(() {
      _turn(details.focalPointDelta);
      if (details.pointerCount > 1) zoom = resist(_scaleStart * details.scale);
    });
  }

  void _onScaleEnd(ScaleEndDetails details) {
    if (zoom < minZoom || zoom > maxZoom) {
      flyTo(centre, toZoom: zoom.clamp(minZoom, maxZoom));
      return;
    }
    final velocity = details.velocity.pixelsPerSecond;
    final speed = velocity.distance;
    if (details.pointerCount == 0 && speed > 250 && !still) {
      _coastDirection = velocity / speed;
      _coasted = 0;
      inertia
          .animateWith(FrictionSimulation(.08, 0, speed * .9))
          .whenCompleteOrCancel(remember);
    } else {
      remember();
    }
  }

  void _onTap(Offset at, Globe globe) {
    AtlasRound? hit;
    var best = 30.0;
    for (final round in facts.rounds) {
      final where = round.where;
      if (where == null || globe.facing(where) <= .05) continue;
      final p = globe.project(where);
      if (p == null) continue;
      final d = (p - at).distance;
      if (d < best) {
        best = d;
        hit = round;
      }
    }
    if (hit case final round?) {
      HapticFeedback.selectionClick();
      if (round.round == widget.link.round.round) {
        // The selected round again: back to the round framing.
        flyTo(round.where!, toZoom: math.max(zoom, roundZoom));
      } else {
        widget.link.selectRound(round);
      }
    }
  }

  void _setView(AtlasView next) {
    if (next == view) return;
    HapticFeedback.selectionClick();
    if (next == AtlasView.calendar) {
      // A flight cut short is finished on the way back; a coast just stops.
      if (flight.isAnimating) behind = true;
      flight.stop();
      inertia.stop();
    }
    setState(() => view = next);
    final target = next == AtlasView.calendar ? 1.0 : 0.0;
    if (still) {
      swap.value = target;
    } else {
      swap.animateTo(target).whenCompleteOrCancel(() {
        if (mounted) _syncPulse();
      });
    }
    if (next == AtlasView.atlas) {
      _syncPulse();
      if (behind) {
        behind = false;
        if (widget.link.round.where case final target?) {
          flyTo(target, toZoom: selectionZoom);
        }
      }
    }
    remember();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final padding = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final dockTop =
            size.height - padding.bottom - 10 - GrandPrixPanel.height;
        final header = AtlasHeaderMetrics.of(
          context,
          width: size.width,
          link: widget.link,
        );
        final headerBottom = padding.top + header.extent;
        // The notice's measured height: at the default text size it fits the
        // approved 52 dp band, and with large text it grows, so the globe and
        // the calendar start below it instead of under it.
        final noticeBand = widget.notice == null
            ? 0.0
            : math.max(52.0, _noticeHeight);
        final contentTop = headerBottom + noticeBand;
        _radius = size.width * .47 * zoom;
        final globe = Globe(
          centre: centre,
          radius: _radius,
          origin: Offset(size.width / 2, (headerBottom + dockTop) / 2 + 6),
        );
        final round = widget.link.round;
        final onAtlas = view == AtlasView.atlas;
        return Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              ignoring: !onAtlas,
              child: ExcludeSemantics(
                excluding: !onAtlas,
                child: FadeTransition(
                  opacity: globeShown,
                  child: ScaleTransition(
                    scale: Tween(begin: 1.0, end: .97).animate(toCalendar),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _globe(globe, size, contentTop, dockTop, p, round),
                        ..._markTargets(
                          globe,
                          Rect.fromLTRB(0, contentTop, size.width, dockTop),
                        ),
                        _Veil(top: headerBottom + 40),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              ignoring: onAtlas,
              child: ExcludeSemantics(
                excluding: onAtlas,
                child: FadeTransition(
                  opacity: calendarShown,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, .012),
                      end: Offset.zero,
                    ).animate(toCalendar),
                    child: SeasonCalendar(
                      link: widget.link,
                      visible: !onAtlas,
                      area: Rect.fromLTRB(
                        0,
                        headerBottom + noticeBand + 8,
                        size.width,
                        dockTop - 18,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: AtlasHeaderMetrics.left,
              right: AtlasHeaderMetrics.right,
              top: padding.top,
              child: _Header(
                link: widget.link,
                metrics: header,
                view: view,
                onView: _setView,
                onRefresh: widget.onRefresh,
              ),
            ),
            if (onAtlas && round.where == null)
              Positioned(
                left: 20,
                right: 20,
                bottom: size.height - dockTop + 12,
                child: Text(
                  'Venue location unavailable',
                  textAlign: TextAlign.center,
                  style: context.type.label(9, color: p.ink),
                ),
              ),
            if (widget.notice case final notice?)
              Positioned(
                left: 12,
                right: 12,
                top: headerBottom,
                child: _SizeReport(
                  onSize: (size) {
                    if ((size.height - _noticeHeight).abs() < .5) return;
                    setState(() => _noticeHeight = size.height);
                  },
                  child: notice,
                ),
              ),
            Positioned(
              left: 12,
              right: 12,
              top: dockTop,
              height: GrandPrixPanel.height,
              child: GrandPrixPanel(link: widget.link),
            ),
          ],
        );
      },
    );
  }

  Widget _globe(
    Globe globe,
    Size size,
    double headerBottom,
    double dockTop,
    MeridianPalette p,
    AtlasRound round,
  ) {
    final surface = GlobeSurface.ready;
    final density = MediaQuery.devicePixelRatioOf(context);
    final location = round.where == null
        ? 'The selected venue is unavailable on the globe.'
        : 'Globe selected round ${round.round}, ${round.race.name}.';
    return Semantics(
      label:
          '$location Drag to turn it, pinch to zoom, tap a round to select it.',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onScaleStart: _onScaleStart,
        onScaleUpdate: _onScaleUpdate,
        onScaleEnd: _onScaleEnd,
        onTapUp: (d) => _onTap(d.localPosition, globe),
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: reveal,
                builder: (context, _) => CustomPaint(
                  painter: GlobePainter(
                    layer: GlobeLayer.base,
                    facts: facts,
                    layers: layers,
                    globe: globe,
                    palette: p,
                    selected: round,
                    reveal: Curves.easeInOutCubic.transform(reveal.value),
                    surface: surface,
                    density: density,
                  ),
                ),
              ),
            ),
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: pulse,
                builder: (context, _) => CustomPaint(
                  painter: GlobePainter(
                    layer: GlobeLayer.marks,
                    facts: facts,
                    layers: layers,
                    globe: globe,
                    palette: p,
                    selected: round,
                    reveal: 1,
                    pulse: Curves.easeOut.transform(pulse.value),
                    reserved: [
                      Rect.fromLTRB(0, 0, size.width, headerBottom + 6),
                      Rect.fromLTRB(0, dockTop - 4, size.width, size.height),
                    ],
                    density: density,
                    language:
                        Localizations.maybeLocaleOf(context)?.languageCode ??
                        atlasLanguage(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Rounds visible between the header and the panel, for assistive
  /// technology and tests.
  List<Widget> _markTargets(Globe globe, Rect open) => [
    for (final round in facts.rounds)
      if (round.where case final where? when globe.facing(where) > .18)
        if (globe.project(where) case final at? when open.contains(at))
          Positioned(
            left: at.dx - 12,
            top: at.dy - 12,
            width: 24,
            height: 24,
            child: Semantics(
              container: true,
              button: true,
              selected: round.round == widget.link.round.round,
              label: spokenRound(facts, round),
              onTap: () => widget.link.selectRound(round),
              child: const SizedBox.expand(),
            ),
          ),
  ];
}

/// Keeps the header legible over the globe.
class _Veil extends StatelessWidget {
  const _Veil({required this.top});
  final double top;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      height: top,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                p.backdrop.withValues(alpha: .96),
                p.backdrop.withValues(alpha: .88),
                p.backdrop.withValues(alpha: .46),
                p.backdrop.withValues(alpha: 0),
              ],
              stops: const [0, .5, .78, 1],
            ),
          ),
        ),
      ),
    );
  }
}

/// The Atlas header's extent at the current text size.
///
/// At default text it is the approved single 64 dp row. Larger text grows
/// the row to fit the title and facts lines, and once the Atlas/Calendar
/// switch would leave the title less than its own width, the switch moves to
/// a second row under the title.
@immutable
class AtlasHeaderMetrics {
  const AtlasHeaderMetrics({required this.row, required this.stacked});

  /// The approved header row height at default text.
  static const minimumRow = 64.0;

  /// The second row that holds the switch when it is stacked.
  static const switchRow = 48.0;

  static const left = 16.0, right = 10.0;
  static const _control = 48.0, _gap = 4.0, _factsPadding = 8.0;

  static const _default = AtlasHeaderMetrics(row: minimumRow, stacked: false);

  /// Height of the title, facts and control row.
  final double row;

  /// Whether the Atlas/Calendar switch sits on its own row.
  final bool stacked;

  /// The whole header: the row, plus the switch row when stacked.
  double get extent => row + (stacked ? switchRow : 0);

  factory AtlasHeaderMetrics.of(
    BuildContext context, {
    required double width,
    required AtlasLink link,
  }) {
    final scaler = MediaQuery.textScalerOf(context);
    // Default and smaller text keep the approved layout untouched.
    if (scaler.scale(_titleSize) <= _titleSize) return _default;

    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    );
    Size measure(String text, TextStyle style) {
      painter.text = TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
      );
      painter.layout();
      return painter.size;
    }

    final title = measure(_title, _Header.titleStyle(context));
    final facts = measure(_Header.factsText(link), _Header.factsStyle(context));
    painter.dispose();

    final content = (title.height + facts.height + _factsPadding)
        .ceilToDouble();
    final available = width - left - right;
    final beside = available - _ViewToggle.widthOf(context) - _gap - _control;
    return AtlasHeaderMetrics(
      row: math.max(minimumRow, content),
      stacked: beside < title.width,
    );
  }

  static const _title = 'Season atlas';
  static const _titleSize = 18.0;

  @override
  bool operator ==(Object other) =>
      other is AtlasHeaderMetrics &&
      other.row == row &&
      other.stacked == stacked;

  @override
  int get hashCode => Object.hash(row, stacked);
}

class _Header extends StatelessWidget {
  const _Header({
    required this.link,
    required this.metrics,
    required this.view,
    required this.onView,
    required this.onRefresh,
  });

  final AtlasLink link;
  final AtlasHeaderMetrics metrics;
  final AtlasView view;
  final ValueChanged<AtlasView> onView;
  final VoidCallback onRefresh;

  static TextStyle titleStyle(BuildContext context) => context.type
      .display(DisplayRole.section)
      .copyWith(
        fontSize: AtlasHeaderMetrics._titleSize,
        height: 1.1,
        letterSpacing: -.3,
      );

  static TextStyle factsStyle(BuildContext context) => context.type.label(
    7.5,
    color: context.palette.ink.withValues(alpha: .8),
    tracking: 1.1,
  );

  static String factsText(AtlasLink link) =>
      [link.facts.headerFacts, ?link.buildLabel].join('  ·  ');

  @override
  Widget build(BuildContext context) {
    final toggle = _ViewToggle(view: view, onView: onView);
    final row = SizedBox(
      height: metrics.row,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    AtlasHeaderMetrics._title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle(context),
                  ),
                ),
                Tooltip(
                  message: 'Refresh calendar',
                  child: InkWell(
                    onTap: onRefresh,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        factsText(link),
                        style: factsStyle(context),
                        maxLines: 1,
                        overflow: TextOverflow.fade,
                        softWrap: false,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!metrics.stacked) ...[toggle, const SizedBox(width: 4)],
          AtlasControl(onTheme: link.onTheme),
        ],
      ),
    );
    if (!metrics.stacked) return row;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row,
        SizedBox(
          height: AtlasHeaderMetrics.switchRow,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FittedBox(fit: BoxFit.scaleDown, child: toggle),
          ),
        ),
      ],
    );
  }
}

/// Atlas or calendar: the season by place or by date. The former Round /
/// Season selector's leaning angles, on the same frosted glass as the
/// appearance control beside it, so the two read as one family over any part
/// of the globe.
class _ViewToggle extends StatelessWidget {
  const _ViewToggle({required this.view, required this.onView});
  final AtlasView view;
  final ValueChanged<AtlasView> onView;

  static const _tile = 44.0;
  static const _tileInset = 3.0, _bladeInset = 10.0, _glassInset = 8.0;
  static const _labels = ['ATLAS', 'CALENDAR'];

  static TextStyle _labelStyle(BuildContext context, {Color? color}) =>
      context.type.label(8, color: color, tracking: 1.1);

  /// The switch's natural width at the current text size.
  static double widthOf(BuildContext context) {
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    var width = 2 * _glassInset;
    for (final label in _labels) {
      painter.text = TextSpan(
        text: label,
        style: DefaultTextStyle.of(context).style.merge(_labelStyle(context)),
      );
      painter.layout();
      width += painter.width + 2 * (_tileInset + _bladeInset);
    }
    painter.dispose();
    return width.ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget option(String label, String spoken, AtlasView value) {
      final on = view == value;
      return Semantics(
        key: ValueKey(('atlas-view', value)),
        container: true,
        button: true,
        selected: on,
        onTap: on ? null : () => onView(value),
        label: spoken,
        excludeSemantics: true,
        child: InkWell(
          onTap: on ? null : () => onView(value),
          customBorder: const HorizonBladeBorder(lean: .3),
          child: Container(
            height: _tile,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: _tileInset),
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: _bladeInset),
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: on ? p.ink : Colors.transparent,
                shape: const HorizonBladeBorder(lean: .3),
              ),
              child: AnimatedDefaultTextStyle(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                style: _labelStyle(context, color: on ? p.surface : p.ink),
                child: Text(label),
              ),
            ),
          ),
        ),
      );
    }

    final glass = HorizonBladeBorder(
      lean: .3,
      side: BorderSide(color: p.line.withValues(alpha: .7), width: .8),
    );
    return SizedBox(
      height: 48,
      child: Center(
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: glass),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 13, sigmaY: 13),
            child: Material(
              color: p.surface.withValues(alpha: p.isDark ? .42 : .55),
              shape: glass,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: _glassInset),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    option(
                      _labels[0],
                      'Atlas, the season on the globe',
                      AtlasView.atlas,
                    ),
                    option(
                      _labels[1],
                      'Calendar, the season by month and week',
                      AtlasView.calendar,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reports its child's laid-out size after the frame, so a parent can place
/// other content below a box whose height depends on the reader's text size.
class _SizeReport extends SingleChildRenderObjectWidget {
  const _SizeReport({required this.onSize, required super.child});

  final ValueChanged<Size> onSize;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSizeReport(onSize);

  @override
  void updateRenderObject(BuildContext context, _RenderSizeReport render) {
    render.onSize = onSize;
  }
}

class _RenderSizeReport extends RenderProxyBox {
  _RenderSizeReport(this.onSize);

  ValueChanged<Size> onSize;
  Size? _reported;

  @override
  void performLayout() {
    super.performLayout();
    final measured = size;
    if (measured == _reported) return;
    _reported = measured;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (attached) onSize(measured);
    });
  }
}
