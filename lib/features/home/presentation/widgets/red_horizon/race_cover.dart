import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/media/media_image_loader.dart';
import '../../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../../../l10n/app_localizations.dart';
import 'cover_kit.dart';
import 'cover_readout.dart';

/// A scroll view led by the [RaceCover], followed by [slivers]. It measures
/// how far the page can scroll and hands that to the cover, so the race bar
/// forms within the scroll the content provides and nothing is padded.
class CoverScrollView extends StatefulWidget {
  const CoverScrollView({
    super.key,
    required this.facts,
    required this.onOpen,
    required this.onSettings,
    this.artwork,
    this.environment,
    required this.slivers,
    required this.controller,
    this.bottomInset = 0,
  });

  final CoverFacts facts;
  final VoidCallback onOpen, onSettings;
  final MediaImageRequest? artwork;
  final String? environment;
  final List<Widget> slivers;
  final ScrollController controller;

  /// Height at the bottom of the viewport that content runs beneath, such as
  /// the floating navigation. The cover is sized from the viewport above it.
  final double bottomInset;

  @override
  State<CoverScrollView> createState() => _CoverScrollViewState();
}

class _CoverScrollViewState extends State<CoverScrollView> {
  double? scrollExtent;

  bool _measure(ScrollMetricsNotification notification) {
    final extent = notification.metrics.maxScrollExtent;
    if (notification.depth == 0 && extent != scrollExtent) {
      setState(() => scrollExtent = extent);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // Android can lay out an empty first frame before the window has size.
      if (constraints.maxWidth <= 0 || constraints.maxHeight <= 0) {
        return const SizedBox.shrink();
      }
      return NotificationListener<ScrollMetricsNotification>(
        onNotification: _measure,
        child: CustomScrollView(
          controller: widget.controller,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            RaceCover(
              facts: widget.facts,
              viewport: constraints.maxHeight - widget.bottomInset,
              scrollExtent: scrollExtent,
              onOpen: widget.onOpen,
              onSettings: widget.onSettings,
              artwork: widget.artwork,
              environment: widget.environment,
            ),
            ...widget.slivers,
          ],
        ),
      );
    },
  );
}

/// The Dynamic Home race cover. Edge-to-edge race artwork from behind the
/// status bar, about half the usable screen tall, led by the race
/// name. Scrolling compresses it into a pinned race bar: the title travels
/// into the bar and the photo slides to keep the car in view.
///
/// The transformation completes over the scroll Home naturally has, given as
/// [scrollExtent]. When Home is longer than the cover's travel, that is the
/// full distance to the bar. On a shorter Home the summary forms within the
/// available scroll and the cover keeps the rest of its height, so no empty
/// space is added below the last section.
class RaceCover extends StatelessWidget {
  const RaceCover({
    super.key,
    required this.facts,
    required this.viewport,
    required this.scrollExtent,
    required this.onOpen,
    required this.onSettings,
    this.artwork,
    this.environment,
  });

  final CoverFacts facts;

  /// Height of the Home scroll viewport.
  final double viewport;

  /// The Home scroll view's maximum scroll extent, once laid out.
  final double? scrollExtent;
  final VoidCallback onOpen, onSettings;
  final MediaImageRequest? artwork;
  final String? environment;

  @override
  Widget build(BuildContext context) {
    final m = CoverMetrics.of(context, facts, viewport);
    return SliverPersistentHeader(
      pinned: true,
      delegate: _CoverDelegate(
        facts: facts,
        metrics: m,
        scrollExtent: scrollExtent,
        onOpen: onOpen,
        onSettings: onSettings,
        artwork: artwork,
        environment: environment,
      ),
    );
  }
}

/// Extents and type sizes of the cover. The expanded cover takes half of the
/// usable height below the status bar, and grows only when larger text needs
/// more room.
class CoverMetrics {
  const CoverMetrics({
    required this.top,
    required this.bar,
    required this.expanded,
    required this.name,
    required this.nameStyle,
    required this.textScale,
    required this.readout,
    required this.lift,
  });

  factory CoverMetrics.of(
    BuildContext context,
    CoverFacts facts,
    double viewport,
  ) {
    final top = MediaQuery.paddingOf(context).top;
    final width = MediaQuery.sizeOf(context).width;
    final scaler = MediaQuery.textScalerOf(context);
    double line(double size, double height) => scaler.scale(size) * height;
    final nameStyle = context.type
        .display(DisplayRole.hero, color: coverWhite)
        .copyWith(
          fontSize: nameSize,
          height: .9,
          letterSpacing: -nameSize * .03,
        );
    final name = fitText(context, facts.place, nameStyle, width - 50);
    final place = TextPainter(
      text: TextSpan(
        text: facts.details,
        style: context.type.body(12, color: coverSoft),
      ),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout(maxWidth: width - 38);
    final placeHeight = place.height;
    place.dispose();
    // The "Grand Prix" line under the name: one line at the default size, but
    // a wider face or larger text can wrap it, and then it is measured.
    var suffixHeight = 0.0;
    if (facts.hasGrandPrixSuffix) {
      final suffix = TextPainter(
        text: TextSpan(
          text: 'Grand Prix',
          style: context.type
              .display(DisplayRole.grandPrix, color: coverWhite)
              .copyWith(fontSize: 24),
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(maxWidth: width - 38);
      suffixHeight = suffix.computeLineMetrics().length > 1
          ? suffix.height
          : line(24, 1.06);
      suffix.dispose();
    }
    // The round line beside the settings button: one line at
    // the default size, but large text wraps it, and every extra line pushes
    // the name down.
    final headline = TextPainter(
      text: TextSpan(
        text: facts.headline,
        style: context.type.label(
          9.5,
          color: context.palette.filmAccent,
          tracking: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout(maxWidth: width - 32 - 48 - 44);
    final headlineHeight = headline.computeLineMetrics().length > 1
        ? headline.height
        : line(10.15, 1.2);
    headline.dispose();
    // The note that times are the reader's own, shown under the circuit when
    // the track's time zone is unknown; it pushes the name up, so the cover
    // grows by its height.
    var noteHeight = 0.0;
    if (facts.trackTimeUnavailable) {
      final note = TextPainter(
        text: TextSpan(
          text: AppLocalizations.of(context).timeTrackUnavailableLabel,
          style: context.type.body(11, color: coverSoft),
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(maxWidth: width - 38);
      noteHeight = 6 + note.height;
      note.dispose();
    }
    final bar = math.max(60.0, line(9.65, 1.2) + line(13.65, 1.2) + 26);
    final readout = math.max(48.0, line(10.15, 1.2) + 4 + line(20.65, 1.2));
    // Free height the cover keeps around the race name when the weekend has a
    // programme. It is part of the cover's fixed height.
    final breathing = facts.sessions.isEmpty
        ? 0.0
        : 42 + line(9.65, 1.2) + line(10.15, 1.2);
    final content =
        4 +
        math.max(48, 9 + line(19, 1.25) + 6 + headlineHeight) +
        16 +
        name.size.height +
        suffixHeight +
        4 +
        placeHeight +
        breathing +
        noteHeight +
        12 +
        readout +
        16;
    final expanded = math.max(top + (viewport - top) * .5, top + content);
    return CoverMetrics(
      top: top,
      bar: bar,
      expanded: expanded,
      name: name.size,
      nameStyle: nameStyle,
      textScale: scaler.scale(1),
      readout: readout,
      lift: breathing * .4,
    );
  }

  static const nameSize = 92.0;

  final double top, bar, expanded, textScale, readout;

  /// How far the name and circuit sit above the readout beyond the usual gap,
  /// so the cover's free height is shared above and below them.
  final double lift;
  final Size name;
  final TextStyle nameStyle;

  double get compact => math.max(120, top + bar);
  double get travel => expanded - compact;

  /// The scale that sets the race name at [size] pt in the race bar.
  double compactScale(double size) =>
      (size * textScale * .95 / name.height).clamp(.12, 1.0);
}

class _CoverDelegate extends SliverPersistentHeaderDelegate {
  const _CoverDelegate({
    required this.facts,
    required this.metrics,
    required this.scrollExtent,
    required this.onOpen,
    required this.onSettings,
    this.artwork,
    this.environment,
  });

  final CoverFacts facts;
  final CoverMetrics metrics;
  final double? scrollExtent;
  final VoidCallback onOpen, onSettings;
  final MediaImageRequest? artwork;
  final String? environment;

  /// Scroll over which the summary forms: the full travel to the bar, or less
  /// when Home cannot scroll that far.
  double get range => math.min(metrics.travel, scrollExtent ?? metrics.travel);

  /// Where the scroll alone leaves the cover at the end of [range]: the race
  /// bar when Home can scroll the full travel, otherwise taller. The summary's
  /// type is sized from this height, as before.
  double get reach => metrics.expanded - range;

  /// Height of the resting race bar, status bar included. The cover shrinks
  /// to it within the scroll Home has, faster than the page scrolls, so the
  /// bar is no taller than this even when [reach] is.
  double get end => metrics.compact;

  /// The resting bar below the status bar, and how much larger than the
  /// minimum bar the type is sized for, from 0 to 1.
  double get band => end - metrics.top;
  double get roomy =>
      ((reach - metrics.top - metrics.bar) / 70).clamp(0.0, 1.0);

  /// Size of the race name in the resting bar, in pt.
  double get nameSize => 26 + 12 * Curves.easeOut.transform(roomy);

  @override
  double get maxExtent => metrics.expanded;

  @override
  double get minExtent => metrics.compact;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final progress = range <= 0 ? 0.0 : (shrinkOffset / range).clamp(0.0, 1.0);
    final frame = _CoverFrame(delegate: this, progress: progress);
    // The page scrolls 1:1 but the cover reaches its bar sooner: it is drawn
    // shorter than the space the header holds, and the page shows through.
    final height = lerpDouble(metrics.expanded, end, progress)!;
    return shrinkOffset <= 0 || height >= metrics.expanded - shrinkOffset
        ? frame
        : Align(
            alignment: Alignment.topCenter,
            child: SizedBox(height: height, child: frame),
          );
  }

  @override
  bool shouldRebuild(_CoverDelegate oldDelegate) =>
      facts != oldDelegate.facts ||
      artwork != oldDelegate.artwork ||
      environment != oldDelegate.environment ||
      onOpen != oldDelegate.onOpen ||
      onSettings != oldDelegate.onSettings ||
      scrollExtent != oldDelegate.scrollExtent ||
      metrics.top != oldDelegate.metrics.top ||
      metrics.bar != oldDelegate.metrics.bar ||
      metrics.expanded != oldDelegate.metrics.expanded ||
      metrics.name != oldDelegate.metrics.name ||
      metrics.nameStyle != oldDelegate.metrics.nameStyle ||
      metrics.textScale != oldDelegate.metrics.textScale ||
      metrics.readout != oldDelegate.metrics.readout ||
      metrics.lift != oldDelegate.metrics.lift;
}

enum _Slot {
  top,
  name,
  below,
  compact,
  compactName,
  upper,
  label,
  time,
  action,
}

double _fade(double t, double from, double to) =>
    ((t - from) / (to - from)).clamp(0.0, 1.0);

/// One frame of the cover. [progress] drives the type, the photograph and the
/// fades together, and reaches 1 at the end of the available scroll, where the
/// cover is the resting race bar.
class _CoverFrame extends StatelessWidget {
  const _CoverFrame({required this.delegate, required this.progress});

  final _CoverDelegate delegate;
  final double progress;

  /// Vertical centre of the car in the artwork.
  static const _car = .62;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final m = delegate.metrics;
    final facts = delegate.facts;
    final motion = !MediaQuery.disableAnimationsOf(context);
    final eased = Curves.easeInOutCubic.transform(progress);
    final settled = eased;
    final compactScale = m.compactScale(delegate.nameSize);
    final topFade = 1 - _fade(progress, 0, .2);
    final belowFade = 1 - _fade(progress, 0, motion ? .22 : .24);
    final compactFade = _fade(progress, .7, 1);
    // With the readout travelling the whole way, the veil that keeps the bar
    // legible over the picture forms with it, not at the end.
    final veil = motion ? _fade(progress, .2, .8) : compactFade;
    final readout = ReadoutMotion(progress: progress, roomy: delegate.roomy);
    final scaler = MediaQuery.textScalerOf(context);
    final scale = motion ? lerpDouble(1, compactScale, eased)! : 1.0;
    const alignment = Alignment(.9, 0);
    final backdrop = CoverPhoto(
      miami: facts.race.circuitId == 'miami',
      alignment: alignment,
      artwork: delegate.artwork,
    );
    final photo = motion
        ? Positioned(
            left: 0,
            right: 0,
            // Slide the car towards the middle of the race bar.
            top: (m.top + delegate.band / 2 - m.expanded * _car) * progress,
            height: m.expanded,
            child: Transform.scale(scale: 1 + .07 * settled, child: backdrop),
          )
        : Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: m.expanded,
            child: backdrop,
          );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Material(
        key: const ValueKey<String>('home-dynamic-cover'),
        color: p.film,
        child: Stack(
          fit: StackFit.expand,
          children: [
            photo,
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    p.film.withValues(alpha: .64 + .12 * eased),
                    p.film.withValues(alpha: .06 + .4 * settled),
                    p.film.withValues(alpha: .18 + .36 * settled),
                    p.film.withValues(alpha: .92),
                  ],
                  stops: const [0, .24, .46, 1],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    p.film.withValues(alpha: .5 * (1 - eased)),
                    p.film.withValues(alpha: 0),
                  ],
                  stops: const [0, .62],
                ),
              ),
            ),
            // Keeps the pinned summary legible over the picture.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: m.compact + 28,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      p.film.withValues(alpha: .4 * veil),
                      p.film.withValues(alpha: .3 * veil),
                      p.film.withValues(alpha: 0),
                    ],
                    stops: const [0, .7, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 1,
              child: ColoredBox(
                color: p.filmAccent.withValues(alpha: .4 * compactFade),
              ),
            ),
            CustomMultiChildLayout(
              delegate: motion
                  ? _MotionLayout(
                      top: m.top,
                      band: delegate.band,
                      eased: eased,
                      name: m.name,
                      compactScale: compactScale,
                      readout: m.readout,
                      lift: m.lift,
                      barBlock: readout.barBlock(scaler),
                      counting: facts.countdown.isNotEmpty,
                    )
                  : _CoverLayout(
                      top: m.top,
                      bar: delegate.band,
                      eased: eased,
                      name: m.name,
                      compactScale: compactScale,
                      motion: false,
                    ),
              children: [
                LayoutId(
                  id: _Slot.top,
                  child: _Faded(
                    opacity: topFade,
                    child: _TopRow(
                      facts: facts,
                      onSettings: delegate.onSettings,
                      environment: delegate.environment,
                    ),
                  ),
                ),
                LayoutId(
                  id: _Slot.name,
                  child: Opacity(
                    opacity: motion ? 1 : belowFade,
                    child: Semantics(
                      header: true,
                      label: facts.race.name,
                      child: ExcludeSemantics(
                        child: Transform.scale(
                          scale: scale,
                          alignment: Alignment.topLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(facts.place, style: m.nameStyle),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (motion) ...[
                  LayoutId(
                    id: _Slot.upper,
                    child: _Faded(
                      opacity: belowFade,
                      child: _Upper(facts: facts),
                    ),
                  ),
                  LayoutId(
                    id: _Slot.label,
                    child: ReadoutCountdown(facts: facts, motion: readout),
                  ),
                  LayoutId(
                    id: _Slot.time,
                    child: _SessionLink(
                      facts: facts,
                      motion: readout,
                      onOpen: delegate.onOpen,
                    ),
                  ),
                  LayoutId(
                    id: _Slot.action,
                    child: WeekendAction(
                      onOpen: delegate.onOpen,
                      motion: readout,
                    ),
                  ),
                ] else ...[
                  LayoutId(
                    id: _Slot.below,
                    child: _Faded(
                      opacity: belowFade,
                      child: _Below(
                        facts: facts,
                        metrics: m,
                        onOpen: delegate.onOpen,
                      ),
                    ),
                  ),
                  LayoutId(
                    id: _Slot.compact,
                    child: _Faded(
                      opacity: compactFade,
                      child: _CompactRow(
                        facts: facts,
                        onOpen: delegate.onOpen,
                        roomy: delegate.roomy,
                      ),
                    ),
                  ),
                  LayoutId(
                    id: _Slot.compactName,
                    child: _Faded(
                      opacity: compactFade,
                      child: Text(
                        facts.place,
                        style: m.nameStyle.copyWith(
                          fontSize: delegate.nameSize,
                          letterSpacing: -delegate.nameSize * .025,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Hides content from touch and accessibility once it has mostly faded.
class _Faded extends StatelessWidget {
  const _Faded({required this.opacity, required this.child});

  final double opacity;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: opacity < .5,
    child: ExcludeSemantics(
      excluding: opacity < .5,
      child: Opacity(opacity: opacity, child: child),
    ),
  );
}

/// The layout while the cover moves. The race name, the readout and the
/// Weekend action each travel from the foot of the expanded cover (anchored
/// to its bottom edge as the cover shrinks) to their place in the race bar,
/// on the same eased progress.
class _MotionLayout extends MultiChildLayoutDelegate {
  _MotionLayout({
    required this.top,
    required this.band,
    required this.eased,
    required this.name,
    required this.compactScale,
    required this.readout,
    required this.lift,
    required this.barBlock,
    required this.counting,
  });

  final double top, band, eased, compactScale, readout, lift, barBlock;

  /// Whether a countdown sits above the session time in the expanded cover.
  final bool counting;
  final Size name;

  @override
  void performLayout(Size size) {
    const margin = 19.0;
    final inner = size.width - margin * 2;
    layoutChild(_Slot.top, BoxConstraints.tightFor(width: size.width - 32));
    positionChild(_Slot.top, Offset(margin, top + 4));

    final upper = layoutChild(
      _Slot.upper,
      BoxConstraints.tightFor(width: inner),
    );
    final upperY = size.height - 16 - readout - 12 - lift - upper.height;
    positionChild(_Slot.upper, Offset(margin, upperY));
    layoutChild(_Slot.name, BoxConstraints.tight(name));
    final compactY = top + (band - name.height * compactScale) / 2;
    positionChild(
      _Slot.name,
      Offset(margin - 3, lerpDouble(upperY - name.height, compactY, eased)!),
    );

    // The readout: bottom-anchored and left-aligned when expanded, centred in
    // the bar and right-aligned against the action when resting. Resting, it
    // keeps clear of the compact name: with large text both grow, and the
    // readout (which scales down to fit its slot) gives way.
    final rightEdge = size.width - margin - 42;
    final nameRight = margin - 3 + name.width * compactScale;
    final restingRoom = math.max(40.0, rightEdge - nameRight - 10);
    final slot = BoxConstraints.loose(
      Size(
        lerpDouble(inner - 56, math.min(inner - 56, restingRoom), eased)!,
        double.infinity,
      ),
    );
    final label = layoutChild(_Slot.label, slot);
    final time = layoutChild(_Slot.time, slot);
    final action = layoutChild(
      _Slot.action,
      BoxConstraints.loose(Size(inner, 48)),
    );
    // Alone, the time is centred on the action instead of hanging below it.
    final alone = !counting ? (readout - time.height) / 2 : 0;
    final timeBottom = lerpDouble(
      size.height - 16 - alone,
      top + (band + barBlock) / 2,
      eased,
    )!;
    final timeY = timeBottom - time.height;
    final labelY = timeY - lerpDouble(4, 3, eased)! - label.height;
    positionChild(
      _Slot.label,
      Offset(lerpDouble(margin, rightEdge - label.width, eased)!, labelY),
    );
    positionChild(
      _Slot.time,
      Offset(lerpDouble(margin, rightEdge - time.width, eased)!, timeY),
    );
    final right = lerpDouble(
      size.width - margin,
      size.width - margin + 8,
      eased,
    )!;
    final centre = lerpDouble(size.height - 16 - 24, top + band / 2, eased)!;
    positionChild(
      _Slot.action,
      Offset(right - action.width, centre - action.height / 2),
    );
  }

  @override
  bool shouldRelayout(_MotionLayout oldDelegate) =>
      top != oldDelegate.top ||
      band != oldDelegate.band ||
      eased != oldDelegate.eased ||
      name != oldDelegate.name ||
      compactScale != oldDelegate.compactScale ||
      readout != oldDelegate.readout ||
      lift != oldDelegate.lift ||
      barBlock != oldDelegate.barBlock ||
      counting != oldDelegate.counting;
}

class _CoverLayout extends MultiChildLayoutDelegate {
  _CoverLayout({
    required this.top,
    required this.bar,
    required this.eased,
    required this.name,
    required this.compactScale,
    required this.motion,
  });

  final double top, bar, eased, compactScale;
  final Size name;
  final bool motion;

  @override
  void performLayout(Size size) {
    const margin = 19.0;
    final inner = size.width - margin * 2;
    layoutChild(_Slot.top, BoxConstraints.tightFor(width: size.width - 32));
    positionChild(_Slot.top, Offset(margin, top + 4));
    final below = layoutChild(
      _Slot.below,
      BoxConstraints.tightFor(width: inner),
    );
    layoutChild(_Slot.name, BoxConstraints.tight(name));
    final belowY = size.height - 16 - below.height;
    positionChild(_Slot.below, Offset(margin, belowY));
    final nameY = belowY - name.height;
    final compactName = motion ? name.width * compactScale : 0.0;
    final compact = layoutChild(
      _Slot.compact,
      BoxConstraints(maxWidth: math.max(0, inner - compactName - 8)),
    );
    positionChild(
      _Slot.compact,
      Offset(
        size.width - margin - compact.width + 8,
        top + (bar - compact.height) / 2,
      ),
    );
    final compactY = top + (bar - name.height * compactScale) / 2;
    positionChild(
      _Slot.name,
      Offset(margin - 3, motion ? lerpDouble(nameY, compactY, eased)! : nameY),
    );
    if (hasChild(_Slot.compactName)) {
      final small = layoutChild(
        _Slot.compactName,
        BoxConstraints(maxWidth: inner),
      );
      positionChild(
        _Slot.compactName,
        Offset(margin, top + (bar - small.height) / 2),
      );
    }
  }

  @override
  bool shouldRelayout(_CoverLayout oldDelegate) =>
      top != oldDelegate.top ||
      bar != oldDelegate.bar ||
      eased != oldDelegate.eased ||
      name != oldDelegate.name ||
      compactScale != oldDelegate.compactScale ||
      motion != oldDelegate.motion;
}

/// The wordmark with the round and weekend type, and the settings button.
class _TopRow extends StatelessWidget {
  const _TopRow({
    required this.facts,
    required this.onSettings,
    this.environment,
  });

  final CoverFacts facts;
  final VoidCallback onSettings;
  final String? environment;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CoverBrand(environment: environment),
                const SizedBox(height: 6),
                Text(
                  facts.headline,
                  style: context.type.label(
                    9.5,
                    color: context.palette.filmAccent,
                    tracking: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          key: const ValueKey('home-settings'),
          tooltip: AppLocalizations.of(context).settingsOpen,
          onPressed: onSettings,
          style: IconButton.styleFrom(minimumSize: const Size.square(48)),
          icon: const Icon(
            Icons.settings_outlined,
            size: 20,
            color: coverWhite,
          ),
        ),
      ],
    );
  }
}

/// The expanded cover's Grand Prix line, circuit and dates.
class _Upper extends StatelessWidget {
  const _Upper({required this.facts});

  final CoverFacts facts;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (facts.hasGrandPrixSuffix)
          ExcludeSemantics(
            child: Text(
              'Grand Prix',
              style: context.type
                  .display(DisplayRole.grandPrix, color: coverWhite)
                  .copyWith(fontSize: 24),
            ),
          ),
        const SizedBox(height: 4),
        Text(facts.details, style: context.type.body(12, color: coverSoft)),
        if (facts.trackTimeUnavailable) ...[
          const SizedBox(height: 6),
          ExcludeSemantics(
            child: Text(
              AppLocalizations.of(context).timeTrackUnavailableLabel,
              key: const ValueKey<String>('cover-track-time-unavailable'),
              style: context.type.body(11, color: coverSoft),
            ),
          ),
        ],
      ],
    );
  }
}

/// The expanded details with the readout and the Weekend action, for the
/// reduced-motion cover, which crossfades them with the race bar's summary.
class _Below extends StatelessWidget {
  const _Below({
    required this.facts,
    required this.metrics,
    required this.onOpen,
  });

  final CoverFacts facts;
  final CoverMetrics metrics;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    const motion = ReadoutMotion(progress: 0, roomy: 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _Upper(facts: facts),
        SizedBox(height: 12 + metrics.lift),
        SizedBox(
          height: metrics.readout,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (facts.countdown.isNotEmpty) ...[
                      ReadoutCountdown(facts: facts, motion: motion),
                      const SizedBox(height: 4),
                    ],
                    _SessionLink(facts: facts, motion: motion, onOpen: onOpen),
                  ],
                ),
              ),
              WeekendLink(onOpen: onOpen),
            ],
          ),
        ),
      ],
    );
  }
}

/// The pinned race summary: the focus session and the route to the weekend.
class _SessionLink extends StatelessWidget {
  const _SessionLink({
    required this.facts,
    required this.motion,
    required this.onOpen,
  });

  final CoverFacts facts;
  final ReadoutMotion motion;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => GestureDetector(
    key: const ValueKey<String>('home-session-focus'),
    behavior: HitTestBehavior.opaque,
    onTap: onOpen,
    child: ReadoutTime(facts: facts, motion: motion),
  );
}

class _CompactRow extends StatelessWidget {
  const _CompactRow({
    required this.facts,
    required this.onOpen,
    this.roomy = 0,
  });

  final CoverFacts facts;
  final VoidCallback onOpen;

  /// 0 in the minimum bar, up to 1 in the roomiest resting bar.
  final double roomy;

  @override
  Widget build(BuildContext context) {
    final focus = facts.focus;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            facts.when(focus),
            semanticsLabel: [
              if (focus != null) facts.name(focus),
              facts.when(focus),
            ].join(', '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.type.timing(13 + 3 * roomy, color: coverWhite),
          ),
        ),
        const SizedBox(width: 2),
        IconButton(
          key: const ValueKey<String>('home-compact-weekend'),
          tooltip: 'Race weekend',
          onPressed: onOpen,
          icon: const Icon(Icons.arrow_forward_rounded, color: coverWhite),
        ),
      ],
    );
  }
}
