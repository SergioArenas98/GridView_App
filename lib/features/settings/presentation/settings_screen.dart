import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/environment/app_environment.dart';
import '../../../app/router/route_paths.dart';
import '../../../core/preferences/preference_values.dart';
import '../../../core/preferences/preferences_providers.dart';
import '../../../core/theme/red_horizon/red_horizon.dart';
import '../../../l10n/app_localizations.dart';
import '../../dev/catalogue/component_catalogue_screen.dart';
import '../../shared/application/providers.dart';
import '../application/app_info.dart';
import '../application/external_links.dart';
import '../domain/preference_labels.dart';
import 'red_horizon/settings_horizon.dart';

/// The Settings root in the approved Red Horizon presentation (Lab
/// `settings/settings_page.dart`).
///
/// A secondary screen: it lives on the root navigator, outside the Adaptive
/// Capsule, so opening it never changes the active branch and Back returns to
/// the exact origin, including its scroll position.
///
/// The Lab's flat rows, in its order, each backed by production:
///
/// - Appearance, Language and Time display show their current localized value
///   from the persisted preferences and open the approved dialog at the
///   preserved `/settings/{theme,language,time}` routes.
/// - Acknowledgements opens the credits and the offline licence viewer at the
///   preserved `/settings/about` route.
/// - Privacy policy opens the configured HTTPS policy in the browser. Without
///   one, production omits the row and other builds state the status.
/// - What's new takes the Lab's last slot, which held Feedback. Production has
///   no feedback destination, so Feedback is omitted rather than shown as an
///   unavailable control.
///
/// The footer reads the installed package name and version. Outside
/// production the header carries the build identity and a Developer row opens
/// the component catalogue, which stays unreachable in production builds.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, this.environmentOverride});

  /// Test seam only. Production builds pass nothing, so the developer row is
  /// gated on the real compile-time [AppEnvironment.current].
  final AppEnvironment? environmentOverride;

  /// The back action's key.
  static const Key backKey = ValueKey<String>('settings-back');

  /// The package-version footer. Test-visible only.
  static const Key footerKey = ValueKey<String>('settings-footer');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppEnvironment environment =
        environmentOverride ?? ref.watch(appEnvironmentProvider);
    final AppPreferences preferences = ref.watch(appPreferencesProvider);
    final ExternalLink? policy = ref
        .watch(externalLinkConfigProvider)
        .privacyPolicy;
    final AppInfo info = ref.watch(appInfoProvider).value ?? AppInfo.unknown;

    void open(String location) => context.push<void>(location);

    return SettingsHorizonScaffold(
      title: l10n.settingsTitle,
      backKey: backKey,
      slivers: <Widget>[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            horizonGutter,
            12,
            horizonGutter,
            0,
          ),
          sliver: SliverList.list(
            children: <Widget>[
              SettingsHorizonRow(
                key: const ValueKey<String>('settings-theme'),
                title: l10n.settingsAppearance,
                value: PreferenceLabels.theme(l10n, preferences.theme),
                icon: Icons.contrast,
                onTap: () => open(RoutePaths.settingsTheme),
              ),
              SettingsHorizonRow(
                key: const ValueKey<String>('settings-language'),
                title: l10n.settingsLanguage,
                value: PreferenceLabels.language(l10n, preferences.language),
                icon: Icons.language,
                onTap: () => open(RoutePaths.settingsLanguage),
              ),
              SettingsHorizonRow(
                key: const ValueKey<String>('settings-time'),
                title: l10n.settingsTimeDisplay,
                value: PreferenceLabels.timeDisplay(
                  l10n,
                  preferences.timeDisplay,
                ),
                icon: Icons.schedule,
                onTap: () => open(RoutePaths.settingsTime),
              ),
              SettingsHorizonRow(
                key: const ValueKey<String>('settings-about'),
                title: l10n.settingsAcknowledgements,
                icon: Icons.info_outline,
                onTap: () => open(RoutePaths.settingsAbout),
              ),
              if (policy != null)
                SettingsHorizonRow(
                  key: const ValueKey<String>('settings-privacy-policy'),
                  title: l10n.settingsPrivacyPolicy,
                  icon: Icons.shield_outlined,
                  external: true,
                  onTap: () => _openPrivacyPolicy(context, ref, policy),
                )
              else if (showsConfigurationStatus(environment))
                // A non-production build states the missing configuration;
                // production omits the row, because a row that explains its
                // own absence reads as a fault to a user who cannot act on it.
                SettingsHorizonRow(
                  key: const ValueKey<String>(
                    'settings-privacy-policy-unavailable',
                  ),
                  title: l10n.settingsPrivacyPolicy,
                  value: l10n.settingsPrivacyPolicyUnavailable,
                  icon: Icons.shield_outlined,
                ),
              const SizedBox(height: 16),
              SettingsHorizonRow(
                key: const ValueKey<String>('settings-whats-new'),
                title: l10n.settingsWhatsNew,
                icon: Icons.update,
                onTap: () => open(RoutePaths.settingsWhatsNew),
              ),
              if (!environment.isProduction)
                SettingsHorizonRow(
                  key: const ValueKey<String>('settings-catalogue'),
                  title: l10n.settingsComponentCatalogue,
                  value: l10n.settingsComponentCatalogueDescription,
                  icon: Icons.widgets_outlined,
                  onTap: () => ComponentCatalogueScreen.open(context),
                ),
            ],
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                horizonGutter,
                28,
                horizonGutter,
                22,
              ),
              // Built below the Settings theme, which the scaffold applies.
              child: Builder(
                builder: (BuildContext context) => Text(
                  info.version.isEmpty
                      ? info.appName
                      : '${info.appName}  ·  '
                            '${l10n.settingsAboutVersion(info.version)}',
                  key: footerKey,
                  textAlign: TextAlign.center,
                  style: context.type.body(12, color: context.palette.muted),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openPrivacyPolicy(
    BuildContext context,
    WidgetRef ref,
    ExternalLink policy,
  ) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String failed = AppLocalizations.of(context).settingsOpenFailed;
    final bool opened = await ref
        .read(externalLinkLauncherProvider)
        .open(policy);
    if (opened || !messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failed)));
  }
}
