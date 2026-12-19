import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/red_horizon/red_horizon.dart';
import '../../../l10n/app_localizations.dart';
import '../../shared/application/providers.dart';
import '../../shared/domain/entities/media.dart';
import '../../shared/presentation/domain_status.dart';
import '../application/app_info.dart';
import '../application/data_source_attributions.dart';
import '../domain/data_source_attribution.dart';
import 'red_horizon/settings_horizon.dart';
import 'red_horizon/source_credit.dart';

/// Credits that may be shown: in production, anything from a synthetic test
/// fixture is dropped, so a demo or staging media set can never be credited to
/// real users even if its rows reached a production database.
List<MediaAttribution> visibleMediaCredits(
  List<MediaAttribution> credits, {
  required bool isProduction,
}) {
  if (!isProduction) return credits;
  return <MediaAttribution>[
    for (final MediaAttribution credit in credits)
      if (!_isSynthetic(credit)) credit,
  ];
}

bool _isSynthetic(MediaAttribution credit) =>
    <String?>[credit.attribution, credit.license].any(
      (String? text) =>
          text != null && text.toLowerCase().contains('synthetic'),
    );

/// Acknowledgements, the approved Settings dialog at the preserved
/// `/settings/about` route (the retired `/settings/acknowledgements` link
/// redirects here).
///
/// In the Lab's order and type:
///
/// 1. Sporting data: the production data-source attribution from the bundled,
///    repository-owned record (ADR 0019), with its source, licence and terms
///    links. It replaces the Lab's replay-fixture credit.
/// 2. Maps and imagery, and circuit outlines: the bundled Season Atlas, Race
///    Weekend and Circuit Detail assets, whose full notices are registered
///    licence entries.
/// 3. Image credits, only when there are any.
/// 4. The independence statement.
/// 5. Licences and notices: the offline licence viewer.
///
/// Every read is local, so the dialog works offline from the first launch.
class AboutSettingsScreen extends ConsumerWidget {
  const AboutSettingsScreen({super.key});

  /// Which data-source state is rendered. Test-visible only.
  static const Key sourcesKey = ValueKey<String>('about-sources');
  static const Key sourcesResolvingKey = ValueKey<String>(
    'about-sources-resolving',
  );
  static const Key sourcesUnavailableKey = ValueKey<String>(
    'about-sources-unavailable',
  );

  /// The media credits, present only when there are some. Test-visible only.
  static const Key creditsKey = ValueKey<String>('about-credits');

  /// The bundled map and circuit credits. Test-visible only.
  static const Key assetCreditsKey = ValueKey<String>('about-asset-credits');

  /// The licence viewer action. Test-visible only.
  static const Key licencesKey = ValueKey<String>('settings-licences');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<DataSourceAttributions> sources = ref.watch(
      dataSourceAttributionsProvider,
    );
    // Credits are shown only once known and non-empty. Until then, and for an
    // empty or unreadable result, the lines are simply absent: a missing line
    // makes no claim about what is credited.
    final List<MediaAttribution> credits = visibleMediaCredits(
      ref
          .watch(mediaAttributionsProvider)
          .maybeWhen(
            data: (List<MediaAttribution> value) => value,
            orElse: () => const <MediaAttribution>[],
          ),
      isProduction: ref.watch(appEnvironmentProvider).isProduction,
    );

    return SettingsHorizonDialog(
      title: l10n.settingsAcknowledgements,
      content: Builder(
        builder: (BuildContext context) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ?_sources(context, l10n, sources),
            Column(
              key: assetCreditsKey,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SettingsCreditLine(l10n.settingsMapCredit),
                SettingsCreditLine(l10n.settingsCircuitCredit),
              ],
            ),
            if (credits.isNotEmpty)
              Column(
                key: creditsKey,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (final MediaAttribution credit in credits)
                    SettingsCreditLine(
                      <String>[
                        mediaCategoryLabel(l10n, credit.category),
                        credit.attribution,
                        ?credit.license,
                      ].join(' · '),
                    ),
                ],
              ),
            SettingsCreditLine(l10n.settingsAboutUnofficial),
            SettingsHorizonRow(
              key: licencesKey,
              title: l10n.settingsLicences,
              icon: Icons.description_outlined,
              onTap: () => openSettingsLicences(context, ref),
            ),
          ],
        ),
      ),
    );
  }

  /// The data-source credit. The record is bundled, so it resolves almost at
  /// once; until then a neutral indicator is shown rather than a claim about
  /// which sources exist. A record that cannot be read says so plainly, never
  /// "no sources". An empty record renders nothing.
  Widget? _sources(
    BuildContext context,
    AppLocalizations l10n,
    AsyncValue<DataSourceAttributions> sources,
  ) {
    if (sources.hasValue) {
      final List<DataSourceAttribution> resolved = sources.requireValue.sources;
      if (resolved.isEmpty) return null;
      return Column(
        key: sourcesKey,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final DataSourceAttribution source in resolved)
            SettingsSourceCredit(source: source),
        ],
      );
    }
    if (sources.hasError) {
      return SettingsCreditLine(
        l10n.settingsSourcesUnavailable,
        key: sourcesUnavailableKey,
      );
    }
    return Padding(
      key: sourcesResolvingKey,
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        label: l10n.a11yLoading,
        child: SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: context.palette.muted,
          ),
        ),
      ),
    );
  }
}

/// Opens the offline licence viewer in the Settings appearance. It lists the
/// registered notices (circuit outlines and map data, globe imagery, the
/// bundled fonts) next to the package licences Flutter collects.
Future<void> openSettingsLicences(BuildContext context, WidgetRef ref) async {
  final NavigatorState navigator = Navigator.of(context);
  AppInfo info;
  try {
    info = await ref.read(appInfoProvider.future);
  } on Object {
    info = AppInfo.unknown;
  }
  await navigator.push<void>(
    MaterialPageRoute<void>(
      builder: (BuildContext context) => SettingsHorizon(
        child: LicensePage(
          applicationName: info.appName,
          applicationVersion: info.version,
        ),
      ),
    ),
  );
}
