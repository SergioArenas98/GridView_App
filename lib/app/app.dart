import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/media/media_cache.dart';
import '../core/media/media_image_loader.dart';
import '../core/media/media_loader_scope.dart';
import '../core/preferences/locale_resolution.dart';
import '../core/preferences/preference_values.dart';
import '../core/preferences/preferences_providers.dart';
import '../core/theme/gridview_theme.dart';
import '../core/theme/gv_primer_system_overlay.dart';
import '../features/shared/presentation/widgets/environment_badge.dart';
import '../l10n/app_localizations.dart';
import 'router/app_router.dart';
import 'router/route_paths.dart';

/// Root widget of the GridView application.
///
/// Owns the [GoRouter] for the app's lifetime (built once, never rebuilt) and
/// applies the persisted theme and language preferences.
///
/// Preferences resolve **synchronously** from the repository the bootstrap
/// installed, so the very first frame already uses the correct theme and
/// language: there is no loading state here and therefore no window in which the
/// wrong theme or language could flash. A preference change rebuilds only this
/// widget — the router, the database and the synchronization owner below it are
/// untouched, so navigation, scroll position and cached content all survive, and
/// no remote request is issued.
class GridViewApp extends ConsumerStatefulWidget {
  const GridViewApp({super.key, this.router});

  /// Optional router override for tests / deep-link entry. When null, the
  /// default GridView router is built.
  final GoRouter? router;

  @override
  ConsumerState<GridViewApp> createState() => _GridViewAppState();
}

class _GridViewAppState extends ConsumerState<GridViewApp> {
  late final GoRouter _router = widget.router ?? buildGridViewRouter();

  late final ValueNotifier<bool> _inlineBuildIdentity = ValueNotifier(
    _routeHasInlineBuildIdentity,
  );

  bool get _routeHasInlineBuildIdentity {
    final path = _router.routerDelegate.currentConfiguration.isNotEmpty
        ? _router.state.uri.path
        : _router.routeInformationProvider.value.uri.path;
    return path == RoutePaths.home ||
        path == RoutePaths.calendar ||
        RegExp(
          r'^/(?:drivers|constructors|circuits)/[a-z0-9]+(?:-[a-z0-9]+)*$',
        ).hasMatch(path) ||
        RegExp(r'^/calendar/\d{4}/\d+$').hasMatch(path) ||
        path == RoutePaths.standings ||
        path.startsWith('${RoutePaths.standings}/') ||
        path == RoutePaths.settings ||
        path.startsWith('${RoutePaths.settings}/');
  }

  @override
  void initState() {
    super.initState();
    _router.routerDelegate.addListener(_updateRouteChrome);
  }

  void _updateRouteChrome() {
    // The delegate can also notify during Router's first build/restoration.
    // Apply the resolved route after that build has finished.
    scheduleMicrotask(() {
      if (mounted) _inlineBuildIdentity.value = _routeHasInlineBuildIdentity;
    });
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_updateRouteChrome);
    _inlineBuildIdentity.dispose();
    super.dispose();
  }

  /// The one media loader for the application's lifetime, over the one shared
  /// disk cache. Built here rather than per screen so there is exactly one cache
  /// owner, and built lazily so no image work happens before the first frame:
  /// nothing about Home's first useful render waits on this.
  late final MediaImageLoader _mediaLoader = CachedMediaImageLoader(
    FlutterCacheManagerMediaCache(),
  );

  @override
  Widget build(BuildContext context) {
    final AppLanguagePreference language = ref.watch(
      appPreferencesProvider.select((AppPreferences p) => p.language),
    );
    final ThemeMode themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      onGenerateTitle: (BuildContext context) =>
          AppLocalizations.of(context).appTitle,
      theme: buildGridViewLightTheme(),
      darkTheme: buildGridViewDarkTheme(),
      themeMode: themeMode,
      // A pinned language wins outright; `null` means "follow the platform", and
      // the resolution callback below decides what a platform locale maps to.
      locale: language.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // Resolves a locale list only, never the preference. Flutter runs this
      // callback once at start-up and caches the result as the platform
      // locale; a callback that honoured a pinned language cached the pin, so
      // returning to System default kept it until the next cold start.
      localeListResolutionCallback: _resolvePlatformLocale,
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
      // The system bars follow the Primer theme in every environment and on
      // every route (XS-35); the region sits above the environment strip.
      builder: (BuildContext context, Widget? child) => GvPrimerSystemOverlay(
        child: MediaLoaderScope(
          loader: _mediaLoader,
          child: ValueListenableBuilder<bool>(
            valueListenable: _inlineBuildIdentity,
            child: child ?? const SizedBox.shrink(),
            builder: (context, inline, child) =>
                EnvironmentBadgeOverlay(inlineIdentity: inline, child: child!),
          ),
        ),
      ),
    );
  }
}

/// Maps a locale list to a supported locale as System default would.
///
/// Flutter calls it with the platform locales, and with a pinned locale as a
/// one-element list; the pin itself is applied through `MaterialApp.locale`.
/// A top-level function, so the callback is identical across rebuilds.
Locale _resolvePlatformLocale(
  List<Locale>? locales,
  Iterable<Locale> supported,
) => resolveAppLocale(
  preference: AppLanguagePreference.system,
  platformLocales: locales,
  supportedLocales: supported,
);
