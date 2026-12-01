import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../shared/application/providers.dart';
import '../domain/release_history.dart';
import 'widgets/settings_app_bar.dart';
import 'widgets/settings_information.dart';
import 'widgets/settings_primer_text.dart';

/// The release history shown by [WhatsNewScreen]. Overridable in tests.
final Provider<List<ReleaseNote>> releaseHistoryProvider =
    Provider<List<ReleaseNote>>((Ref ref) => releaseHistory);

/// The release history (`/settings/whats-new`): newest first, entirely offline,
/// read from the repository-owned [releaseHistory].
///
/// Type, spacing and one hairline between releases; no cards or timeline.
/// Only published releases are listed. A drafted upcoming entry appears
/// outside production only, labelled as a draft, so a build under review can
/// show it but a store build never announces a release that has not shipped.
class WhatsNewScreen extends ConsumerWidget {
  const WhatsNewScreen({super.key});

  /// One release's block. Test-visible only.
  static Key releaseKey(int index) => ValueKey<String>('whats-new-$index');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<ReleaseNote> releases = ref.watch(releaseHistoryProvider);
    final bool showsDrafts = !ref.watch(appEnvironmentProvider).isProduction;
    final List<ReleaseNote> visible = <ReleaseNote>[
      for (final ReleaseNote note in releases)
        if (note.status == ReleaseStatus.published || showsDrafts) note,
    ];

    return SettingsPrimerScaffold(
      title: l10n.settingsWhatsNew,
      body: (BuildContext context, double bottomPadding) =>
          SingleChildScrollView(
            padding: EdgeInsets.only(
              top: settingsInformationTop,
              bottom: bottomPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < visible.length; i++)
                  _Release(key: releaseKey(i), note: visible[i], first: i == 0),
              ],
            ),
          ),
    );
  }
}

class _Release extends StatelessWidget {
  const _Release({super.key, required this.note, required this.first});

  final ReleaseNote note;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;

    final DateTime? date = note.parsedDate;
    final String? dateLabel = date == null
        ? null
        : DateFormat.yMMMMd(locale.toString()).format(date);
    final String heading = note.version ?? l10n.whatsNewUpcoming;
    final String? caption = note.status == ReleaseStatus.upcoming
        ? l10n.whatsNewDraft
        : dateLabel;
    final String? title = note.title?.resolve(locale);

    return Padding(
      padding: EdgeInsets.only(top: first ? 0 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!first)
            Padding(
              padding: const EdgeInsets.only(bottom: 28),
              child: SizedBox(
                height: 1,
                child: ColoredBox(color: roles.line.subtle),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: GvPrimerLayout.gutter,
            ),
            child: MergeSemantics(
              child: Semantics(
                header: true,
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 12,
                  runSpacing: 2,
                  children: <Widget>[
                    Text(
                      heading,
                      style: SettingsType.sourceName.style().copyWith(
                        color: roles.text.primary,
                      ),
                    ),
                    if (caption != null)
                      Text(
                        caption,
                        style: SettingsType.factLabel.style().copyWith(
                          color: roles.text.secondary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (title != null) SettingsProse(title, top: 8),
          for (final ReleaseText change in note.changes)
            _Bullet(text: change.resolve(locale)),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final TextStyle style = SettingsType.reading.style().copyWith(
      color: roles.text.primary,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        GvPrimerLayout.gutter,
        10,
        GvPrimerLayout.gutter,
        0,
      ),
      child: SettingsMeasure(
        size: SettingsType.reading.size,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ExcludeSemantics(
              child: SizedBox(width: 18, child: Text('•', style: style)),
            ),
            Expanded(child: Text(text, style: style)),
          ],
        ),
      ),
    );
  }
}
