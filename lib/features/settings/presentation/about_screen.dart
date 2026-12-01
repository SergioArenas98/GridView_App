import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../shared/application/providers.dart';
import '../../shared/domain/entities/media.dart';
import '../../shared/presentation/domain_status.dart';
import '../application/app_info.dart';
import '../application/data_source_attributions.dart';
import '../domain/data_source_attribution.dart';
import 'widgets/data_source_attribution_card.dart';
import 'widgets/settings_app_bar.dart';
import 'widgets/settings_group.dart';
import 'widgets/settings_information.dart';
import 'widgets/settings_primer_text.dart';

/// App information: what GridView is, the installed version, and the credits it
/// owes.
///
/// One short screen in three parts:
///
/// 1. Identity: the name, the real installed version and the independence
///    statement.
/// 2. Data sources: one compact block per source, from the repository-owned
///    attribution record (ADR 0019 decision 5), never a second hard-coded copy.
/// 3. Images: media credits, only when there are any.
///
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

/// A pure read that issues no request, so it works offline. The credits are
/// deduplicated by the provider that feeds them; an asset with no attribution
/// text never appears, and one withdrawn upstream stops appearing once the
/// local metadata no longer holds it.
class AboutSettingsScreen extends ConsumerWidget {
  const AboutSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppInfo info = ref.watch(appInfoProvider).value ?? AppInfo.unknown;
    final AsyncValue<DataSourceAttributions> sources = ref.watch(
      dataSourceAttributionsProvider,
    );
    // Credits are shown only once known and non-empty. Until then, and for an
    // empty or unreadable result, the section is simply absent: a missing
    // section makes no claim about what is credited.
    final List<MediaAttribution> credits = visibleMediaCredits(
      ref
          .watch(mediaAttributionsProvider)
          .maybeWhen(
            data: (List<MediaAttribution> value) => value,
            orElse: () => const <MediaAttribution>[],
          ),
      isProduction: ref.watch(appEnvironmentProvider).isProduction,
    );

    return SettingsPrimerScaffold(
      title: l10n.settingsAppInformation,
      body: (BuildContext context, double bottomPadding) =>
          SingleChildScrollView(
            padding: EdgeInsets.only(
              top: settingsInformationTop,
              bottom: bottomPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _Identity(info: info),
                SettingsProse(l10n.settingsAboutUnofficial, top: 16),
                ?_sources(l10n, sources),
                if (credits.isNotEmpty) _credits(l10n, credits),
              ],
            ),
          ),
    );
  }

  /// The data-source section, one block per source, 40px apart.
  ///
  /// The record is bundled, so it resolves almost at once; until then a neutral
  /// skeleton is shown rather than a claim about which sources exist. A record
  /// that cannot be read says so plainly, never "no sources". An empty record
  /// renders no section.
  Widget? _sources(
    AppLocalizations l10n,
    AsyncValue<DataSourceAttributions> sources,
  ) {
    final Widget content;
    if (sources.hasValue) {
      final List<DataSourceAttribution> resolved = sources.requireValue.sources;
      if (resolved.isEmpty) return null;
      content = Column(
        key: sourcesKey,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < resolved.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 40),
            DataSourceAttributionCard(source: resolved[i]),
          ],
        ],
      );
    } else if (sources.hasError) {
      content = SettingsInfoNotice(
        l10n.settingsSourcesUnavailable,
        key: sourcesUnavailableKey,
      );
    } else {
      content = SettingsInfoLoading(
        key: sourcesResolvingKey,
        semanticLabel: l10n.a11yLoading,
      );
    }
    return SettingsGroup.information(
      title: l10n.settingsAboutDataSources,
      children: <Widget>[content],
    );
  }

  /// Media credits: the subject, localized, and the rights holder's own text
  /// and licence. Never the media id, owner id, URL or wire category token.
  Widget _credits(AppLocalizations l10n, List<MediaAttribution> credits) =>
      SettingsGroup.information(
        title: l10n.settingsAcknowledgementsMedia,
        children: <Widget>[
          SettingsFactList(
            key: creditsKey,
            facts: <SettingsFact>[
              for (final MediaAttribution credit in credits)
                SettingsFact(
                  label: mediaCategoryLabel(l10n, credit.category),
                  value: <String>[
                    credit.attribution,
                    ?credit.license,
                  ].join(' · '),
                ),
            ],
          ),
        ],
      );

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
}

/// The application's name and installed version, as one block.
///
/// Spoken as one node ("GridView, version 2.0.0"). The version is the real
/// package metadata and is omitted, never guessed, until it resolves.
class _Identity extends StatelessWidget {
  const _Identity({required this.info});

  final AppInfo info;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final String? version = info.version.isEmpty
        ? null
        : l10n.settingsAboutVersion(info.version);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: GvPrimerLayout.gutter),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              info.appName,
              style: SettingsType.sourceName.style().copyWith(
                color: roles.text.primary,
              ),
            ),
            if (version != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  version,
                  style: SettingsType.note.style().copyWith(
                    color: roles.text.secondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
