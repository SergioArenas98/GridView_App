import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../core/theme/red_horizon/adaptive_capsule.dart';
import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../home/presentation/widgets/red_horizon/cover_kit.dart'
    show coverSoft, coverWhite;
import '../../application/standings_ui_state.dart';
import '../standings_row_view.dart';
import 'standings_kit.dart';

part 'standings_leader.dart';
part 'standings_rows.dart';

/// The approved Tower layout with one externally owned scroll position per
/// season and championship. The pinned controls share the page background.
class StandingsPage extends StatelessWidget {
  const StandingsPage({
    super.key,
    required this.link,
    required this.controller,
    required this.mode,
    required this.onMode,
    this.table,
    this.status,
    this.placeholder,
  });

  final StandingsLink link;
  final ScrollController controller;
  final StandingsMode mode;
  final ValueChanged<StandingsMode> onMode;
  final StandingsClassification? table;
  final Widget? status, placeholder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        _buildPage(context, constraints.maxWidth),
  );

  Widget _buildPage(BuildContext context, double width) {
    final padding = MediaQuery.paddingOf(context);
    final top = padding.top;
    final table = this.table;
    final c = link.championship;
    final columns = table == null
        ? null
        : _Columns.measure(context, table, link.format, width);
    final heading = _Head(
      top: top,
      link: link,
      mode: mode,
      onMode: onMode,
      showModes: table != null,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        RefreshIndicator(
          onRefresh: link.onRefresh,
          edgeOffset: heading.minExtent,
          child: CustomScrollView(
            key: ValueKey((link.season, c)),
            controller: controller,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPersistentHeader(pinned: true, delegate: heading),
              if (status != null)
                SliverToBoxAdapter(
                  child: _ClipBelow(
                    controller: controller,
                    top: top,
                    controls: heading.modeHeight,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                      child: status,
                    ),
                  ),
                ),
              if (placeholder != null)
                SliverToBoxAdapter(
                  child: _ClipBelow(
                    controller: controller,
                    top: top,
                    controls: heading.modeHeight,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                      child: placeholder,
                    ),
                  ),
                ),
              if (table?.featured != null)
                SliverToBoxAdapter(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(('leader', c)),
                    tween: Tween(begin: 0, end: 1),
                    duration: duration(context, 720),
                    builder: (context, t, child) => Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                      child: _ClipBelow(
                        controller: controller,
                        top: top,
                        controls: heading.modeHeight,
                        child: _Wipe(t: phase(t, 0, .42), child: child!),
                      ),
                    ),
                    child: _LeaderSlab(link: link, table: table!),
                  ),
                ),
              if (table != null && table.classification.isNotEmpty) ...[
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _ColumnHead(
                    link: link,
                    mode: mode,
                    columns: columns!,
                    ink: context.palette.ink,
                  ),
                ),
                SliverToBoxAdapter(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(('list', c)),
                    tween: Tween(begin: 0, end: 1),
                    duration: duration(context, 720),
                    builder: (context, t, _) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: _ClipBelow(
                        controller: controller,
                        top: top,
                        controls: heading.modeHeight,
                        extra: _ColumnHead.height,
                        child: _Classification(
                          link: link,
                          mode: mode,
                          table: table,
                          columns: columns,
                          t: t,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              SliverToBoxAdapter(child: SizedBox(height: padding.bottom + 20)),
            ],
          ),
        ),
        const CapsuleVeil(),
      ],
    );
  }
}

/// The title moves into the pinned display modes as the upper controls leave.
class _Head extends SliverPersistentHeaderDelegate {
  _Head({
    required this.top,
    required this.link,
    required this.mode,
    required this.onMode,
    required this.showModes,
  });

  final double top;
  final StandingsLink link;
  final StandingsMode mode;
  final ValueChanged<StandingsMode> onMode;
  final bool showModes;

  static const controls = 46.0;
  double get modeHeight => showModes ? controls : 0;

  @override
  double get maxExtent => top + StandingsHeader.height + modeHeight;

  @override
  double get minExtent => showModes ? top + controls : maxExtent;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final p = context.palette;
    final t = (shrinkOffset / StandingsHeader.height).clamp(0.0, 1.0);
    final captionOpacity = 1 - phase(t, .28, .58);
    final label = context.type.label(7.5, color: p.ink, tracking: 1);
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: 16,
            right: 10,
            top: (controls - StandingsHeader.height) / 2 * t,
            child: StandingsHeader(link: link, collapse: t),
          ),
          if (showModes)
            Positioned(
              left: 16,
              right: 14,
              bottom: 0,
              height: controls,
              child: Row(
                children: [
                  Expanded(
                    child: ExcludeSemantics(
                      excluding: captionOpacity <= .5,
                      child: Opacity(
                        opacity: captionOpacity,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: RollingText(
                            mode.caption,
                            alignment: Alignment.centerLeft,
                            style: label,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  MiniSwitch<StandingsMode>(
                    choices: [
                      for (final m in StandingsMode.values) (m, m.caps),
                    ],
                    selected: mode,
                    width: 48,
                    semanticsPrefix: 'Show ',
                    restColor: p.ink,
                    onSelect: onMode,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_Head old) =>
      old.top != top ||
      old.showModes != showModes ||
      old.mode != mode ||
      old.link != link;
}

/// The column headings, in flow above the list and pinned beneath the header
/// once the list scrolls under them. They sit on the same columns as the rows.
class _ColumnHead extends SliverPersistentHeaderDelegate {
  _ColumnHead({
    required this.link,
    required this.mode,
    required this.columns,
    required this.ink,
  });

  final StandingsLink link;
  final StandingsMode mode;
  final _Columns columns;
  final Color ink;

  static const height = 28.0;

  @override
  double get maxExtent => height;

  @override
  double get minExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final style = context.type.label(7.5, color: ink, tracking: 1);
    final teams = link.teams;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              12 + _Row.inset,
              0,
              12 + _Row.trailing,
              0,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: columns.lead,
                  child: Text('POS', style: style),
                ),
                Expanded(
                  child: Text(
                    teams ? 'CONSTRUCTOR' : 'DRIVER',
                    maxLines: 1,
                    style: style,
                  ),
                ),
                const SizedBox(width: _Row.beforeValue),
                _Swap(
                  id: mode,
                  child: _Values(
                    mode: mode,
                    columns: columns,
                    wins: Text('WINS', style: style),
                    points: Text('PTS', style: style),
                    diff: Text(mode.caps, style: style),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  bool shouldRebuild(_ColumnHead old) =>
      old.mode != mode ||
      old.columns != columns ||
      old.ink != ink ||
      old.link.championship != link.championship;
}

/// Reveals its child on the brand's lean, left to right.
class _Wipe extends StatelessWidget {
  const _Wipe({required this.t, required this.child});

  final double t;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (t >= 1) return child;
    return Opacity(
      opacity: (t * 1.6).clamp(0.0, 1.0),
      child: ClipPath(clipper: _LeanReveal(t), child: child),
    );
  }
}

class _LeanReveal extends CustomClipper<Path> {
  const _LeanReveal(this.t);

  final double t;

  @override
  Path getClip(Size size) {
    final run = size.height * .3;
    final edge = -run + (size.width + run * 2) * t;
    return Path()
      ..moveTo(0, 0)
      ..lineTo(edge + run, 0)
      ..lineTo(edge, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_LeanReveal old) => old.t != t;
}

/// Swaps a value area when the mode changes: the old rolls out, the new in.
class _Swap extends StatelessWidget {
  const _Swap({required this.id, required this.child});

  final Object id;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: duration(context, 220),
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: animation.drive(
          Tween(begin: const Offset(0, .45), end: Offset.zero),
        ),
        child: child,
      ),
    ),
    layoutBuilder: (current, previous) => Stack(
      alignment: Alignment.centerRight,
      children: [...previous, ?current],
    ),
    child: KeyedSubtree(key: ValueKey(id), child: child),
  );
}

/// Clips its child at the lower edge of the pinned header (and [extra], the
/// pinned column headings), so scrolled content never runs behind them. It
/// adds no surface: the page background stays continuous.
class _ClipBelow extends StatelessWidget {
  const _ClipBelow({
    required this.controller,
    required this.top,
    required this.child,
    this.extra = 0,
    required this.controls,
  });

  final ScrollController controller;
  final double top, extra, controls;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    child: child,
    builder: (context, child) {
      // While the championship switches the old and the new list both hold
      // the controller for a frame: the newest one is the one on screen.
      final offset = controller.positions.lastOrNull?.pixels ?? 0.0;
      final head = math.max(
        top + (controls == 0 ? StandingsHeader.height : controls),
        top + StandingsHeader.height + controls - offset,
      );
      return _ClipBox(limit: head + extra, child: child);
    },
  );
}

class _ClipBox extends SingleChildRenderObjectWidget {
  const _ClipBox({required this.limit, super.child});

  final double limit;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderClipBox(limit);

  @override
  void updateRenderObject(BuildContext context, _RenderClipBox render) =>
      render.limit = limit;
}

class _RenderClipBox extends RenderProxyBox {
  _RenderClipBox(this._limit);

  double _limit;
  set limit(double value) {
    if (value == _limit) return;
    _limit = value;
    markNeedsPaint();
  }

  /// The first visible local y, from the global limit.
  double get _cut {
    final y = localToGlobal(Offset.zero).dy;
    return (_limit - y).clamp(0.0, size.height);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final cut = _cut;
    if (cut <= 0) {
      super.paint(context, offset);
      return;
    }
    if (cut >= size.height) return;
    context.pushClipRect(
      needsCompositing,
      offset,
      Rect.fromLTRB(-24, cut, size.width + 24, size.height),
      super.paint,
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      position.dy >= _cut && super.hitTest(result, position: position);
}
