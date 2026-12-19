import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/red_horizon/adaptive_capsule.dart';
import '../../core/theme/red_horizon/red_horizon.dart';
import 'shell_branch_resets.dart';

/// The floating bar and shared atmosphere for the three primary routes.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
    required this.branchResets,
  });

  final StatefulNavigationShell navigationShell;
  final ShellBranchResets branchResets;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  @override
  void didUpdateWidget(AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final index = widget.navigationShell.currentIndex;
    // A branch activated by a deep link or an in-app go already has its
    // requested location. A later Capsule tap should restore that location.
    if (oldWidget.navigationShell.currentIndex != index) {
      widget.branchResets.discard(index);
    }
  }

  void _onSelect(Destination destination) {
    final index = destination.index;
    final reset = widget.branchResets.shouldReset(index);
    if (index == widget.navigationShell.currentIndex && !reset) return;
    widget.navigationShell.goBranch(index, initialLocation: reset);
  }

  bool get _onHome =>
      widget.navigationShell.currentIndex == Destination.home.index;

  /// System Back at the root of another primary destination returns to Home,
  /// as the Home destination in the Capsule would. Back at Home leaves the
  /// app. Screens opened above the shell pop before this is consulted.
  void _onBack(bool didPop, Object? _) {
    if (didPop || _onHome) return;
    _onSelect(Destination.home);
  }

  /// A branch navigator at its root reports that it cannot handle Back, and
  /// the root navigator passes that on unchanged, so Android would close the
  /// app without asking Flutter. Away from Home the shell handles that Back,
  /// so the report is replaced, as a Navigator does for a route it can pop.
  bool _onNavigation(NavigationNotification notification) {
    if (notification.canHandlePop || _onHome) return false;
    const NavigationNotification(canHandlePop: true).dispatch(context);
    return true;
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: _onHome,
    onPopInvokedWithResult: _onBack,
    child: RedHorizon(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: NotificationListener<NavigationNotification>(
          onNotification: _onNavigation,
          child: widget.navigationShell,
        ),
        bottomNavigationBar: AdaptiveCapsule(
          selected: Destination.values[widget.navigationShell.currentIndex],
          onSelect: _onSelect,
        ),
      ),
    ),
  );
}

/// Applies the Lab transition while keeping each go_router Navigator mounted.
class PrimaryNavigatorStack extends StatefulWidget {
  const PrimaryNavigatorStack({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<PrimaryNavigatorStack> createState() => _PrimaryNavigatorStackState();
}

class _PrimaryNavigatorStackState extends State<PrimaryNavigatorStack>
    with TickerProviderStateMixin {
  late final List<AnimationController> _animations;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _animations = [
      for (var index = 0; index < widget.children.length; index++)
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 240),
          value: index == widget.index ? 1 : 0,
        ),
    ];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) _settle();
  }

  @override
  void didUpdateWidget(PrimaryNavigatorStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index == oldWidget.index) return;
    if (_reduceMotion) {
      _settle();
    } else {
      _animations[oldWidget.index].reverse();
      _animations[widget.index].forward();
    }
  }

  void _settle() {
    for (final (index, animation) in _animations.indexed) {
      animation.value = index == widget.index ? 1 : 0;
    }
  }

  @override
  void dispose() {
    for (final animation in _animations) {
      animation.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      for (var index = 0; index < widget.children.length; index++)
        if (index != widget.index) _branch(index),
      _branch(widget.index),
    ],
  );

  Widget _branch(int index) {
    final active = widget.index == index;
    final animation = _animations[index];
    return AnimatedBuilder(
      key: ValueKey(index),
      animation: animation,
      child: ExcludeSemantics(
        excluding: !active,
        child: ExcludeFocus(
          excluding: !active,
          child: IgnorePointer(
            ignoring: !active,
            child: TickerMode(
              enabled: active,
              child: DestinationTransition(
                animation: animation,
                child: widget.children[index],
              ),
            ),
          ),
        ),
      ),
      builder: (context, child) =>
          Offstage(offstage: !active && animation.isDismissed, child: child),
    );
  }
}
