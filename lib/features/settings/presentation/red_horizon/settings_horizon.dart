import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../shared/application/providers.dart';

/// The approved Settings header height (Red Horizon Lab `SettingsPage`).
const double settingsBarHeight = 54;

/// Applies the approved Red Horizon Settings appearance: the Lab's Exo 2
/// theme, colour scheme and Angular button shapes over the Red Horizon light
/// or dark palette.
///
/// Settings is a flat, opaque page, so unlike [RedHorizon] it paints no
/// atmosphere backdrop. Dialog pages use the same theme over the modal barrier.
/// The production extensions of the incoming theme are kept, so shared
/// production widgets inside Settings still resolve their own roles.
class SettingsHorizon extends StatelessWidget {
  const SettingsHorizon({super.key, required this.child});

  final Widget child;

  static final Expando<ThemeData> _themes = Expando<ThemeData>(
    'Settings Red Horizon theme',
  );

  /// The Settings theme derived from the app theme [base].
  static ThemeData themeFor(ThemeData base) =>
      _themes[base] ??= _buildTheme(base);

  static ThemeData _buildTheme(ThemeData base) {
    final MeridianPalette p = base.brightness == Brightness.dark
        ? redHorizonDark
        : redHorizonLight;
    final RoundedRectangleBorder buttonShape = RoundedRectangleBorder(
      borderRadius: SurfaceCorner.button.circular,
    );
    final ThemeData theme = ThemeData(
      brightness: p.brightness,
      fontFamily: PerformanceTypography.family,
      scaffoldBackgroundColor: p.backdrop,
      colorScheme: ColorScheme.fromSeed(
        seedColor: p.sea,
        brightness: p.brightness,
        surface: p.surface,
      ).copyWith(primary: p.sea, onSurface: p.ink, outlineVariant: p.line),
      dividerColor: p.line,
      splashFactory: InkRipple.splashFactory,
      pageTransitionsTheme: base.pageTransitionsTheme,
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(shape: buttonShape),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(shape: buttonShape),
      ),
    );
    final Iterable<Object> kept = base.extensions.values.where(
      (Object extension) =>
          extension is! MeridianPalette && extension is! PerformanceTypography,
    );
    return theme.copyWith(
      extensions: [
        ...kept.cast<ThemeExtension<dynamic>>(),
        p,
        PerformanceTypography(ink: p.ink, muted: p.muted),
      ],
    );
  }

  @override
  Widget build(BuildContext context) =>
      Theme(data: themeFor(Theme.of(context)), child: child);
}

/// The build identity shown in the Settings header outside production and in
/// debug builds, matching the other Red Horizon contextual bars.
String? settingsBuildLabel(WidgetRef ref) {
  final environment = ref.watch(appEnvironmentProvider);
  final List<String> parts = <String>[
    if (!environment.isProduction) environment.label,
    if (kDebugMode) 'DEBUG',
  ];
  return parts.isEmpty ? null : parts.join(' / ');
}

/// A Settings page: the 54 dp contextual header with Back, the title and the
/// build identity, a hairline, and a body constrained to the Lab's 560 dp.
///
/// The body is either [slivers] or, through [SettingsHorizonScaffold.box], one
/// eagerly built child whose whole content stays in the semantics tree, as a
/// long reading page needs at large text sizes.
class SettingsHorizonScaffold extends ConsumerWidget {
  const SettingsHorizonScaffold({
    super.key,
    required this.title,
    required List<Widget> this.slivers,
    this.backKey,
  }) : child = null;

  const SettingsHorizonScaffold.box({
    super.key,
    required this.title,
    required Widget this.child,
    this.backKey,
  }) : slivers = null;

  final String title;
  final List<Widget>? slivers;
  final Widget? child;
  final Key? backKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? badge = settingsBuildLabel(ref);
    return SettingsHorizon(
      child: Builder(
        builder: (BuildContext context) {
          final MeridianPalette p = context.palette;
          final double barHeight =
              (MediaQuery.textScalerOf(context).scale(20) * 1.2 + 24).clamp(
                settingsBarHeight,
                double.infinity,
              );
          final bool canGoBack =
              ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
          return Scaffold(
            appBar: AppBar(
              toolbarHeight: barHeight,
              backgroundColor: p.backdrop,
              foregroundColor: p.ink,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              systemOverlayStyle: p.isDark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
              automaticallyImplyLeading: false,
              leading: canGoBack ? BackButton(key: backKey) : null,
              // Without Back (Settings opened as the first route) the title
              // keeps the page gutter instead of touching the edge.
              titleSpacing: canGoBack ? 0 : horizonGutter,
              title: Semantics(
                namesRoute: true,
                header: true,
                child: Text(title, style: context.type.body(20, bold: true)),
              ),
              actions: <Widget>[
                if (badge != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: horizonGutter,
                    ),
                    child: Center(
                      child: Text(
                        badge,
                        key: const ValueKey<String>('settings-build-label'),
                        style: context.type.label(7, tracking: .7),
                      ),
                    ),
                  ),
              ],
              shape: Border(bottom: BorderSide(color: p.line)),
            ),
            body: SafeArea(
              top: false,
              // Top-aligned: a page shorter than the screen starts right under
              // the header instead of being centred in the space below it.
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: child != null
                      ? SingleChildScrollView(child: child)
                      : CustomScrollView(slivers: slivers!),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The approved flat Settings row: a muted leading icon, a bold title with an
/// optional current value, a trailing chevron or external-link mark and a
/// hairline beneath.
///
/// A row without [onTap] is informational: it has no trailing mark and is not
/// a button.
class SettingsHorizonRow extends StatelessWidget {
  const SettingsHorizonRow({
    super.key,
    required this.title,
    required this.icon,
    this.onTap,
    this.value,
    this.external = false,
  });

  final String title;
  final IconData icon;
  final VoidCallback? onTap;
  final String? value;
  final bool external;

  @override
  Widget build(BuildContext context) {
    final MeridianPalette p = context.palette;
    final String? subtitle = value;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.line)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        minTileHeight: 48,
        horizontalTitleGap: 12,
        minLeadingWidth: 24,
        leading: Icon(icon, size: 19, color: p.muted),
        title: Text(title, style: context.type.body(15, bold: true)),
        subtitle: subtitle == null
            ? null
            : Text(subtitle, style: context.type.body(12, color: p.muted)),
        trailing: onTap == null
            ? null
            : Icon(
                external
                    ? Icons.open_in_new_rounded
                    : Icons.chevron_right_rounded,
                size: 17,
                color: p.muted,
              ),
        onTap: onTap,
      ),
    );
  }
}

/// The approved Settings dialog surface: the Red Horizon surface, the sheet
/// corner, an Exo 2 title and a Close action.
class SettingsHorizonDialog extends StatelessWidget {
  const SettingsHorizonDialog({
    super.key,
    required this.title,
    required this.content,
    this.contentPadding,
  });

  final String title;
  final Widget content;
  final EdgeInsetsGeometry? contentPadding;

  @override
  Widget build(BuildContext context) => SettingsHorizon(
    child: Builder(
      builder: (BuildContext context) {
        final MeridianPalette p = context.palette;
        return AlertDialog(
          backgroundColor: p.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: SurfaceCorner.sheet.circular,
          ),
          title: Semantics(
            namesRoute: true,
            header: true,
            child: Text(title, style: context.type.body(20, bold: true)),
          ),
          contentPadding: contentPadding,
          scrollable: true,
          content: SizedBox(width: 360, child: content),
          actions: <Widget>[
            TextButton(
              key: const ValueKey<String>('settings-dialog-close'),
              onPressed: () => Navigator.maybePop(context),
              child: Text(MaterialLocalizations.of(context).closeButtonLabel),
            ),
          ],
        );
      },
    ),
  );
}

/// Presents a nested Settings route as the approved dialog over Settings.
///
/// The route and its URL are unchanged, so a deep link to `/settings/theme`
/// still works and Back or a barrier tap returns to Settings. Like the Lab,
/// the dialog appears without a transition.
class SettingsDialogPage<T> extends Page<T> {
  const SettingsDialogPage({super.key, super.name, required this.child});

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => DialogRoute<T>(
    context: context,
    settings: this,
    animationStyle: AnimationStyle.noAnimation,
    builder: (BuildContext context) => child,
  );
}
