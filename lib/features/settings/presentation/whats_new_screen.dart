import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/red_horizon/red_horizon.dart';
import '../../../l10n/app_localizations.dart';
import '../../shared/application/providers.dart';
import '../domain/release_history.dart';
import 'red_horizon/settings_horizon.dart';

/// The release history shown by [WhatsNewScreen]. Overridable in tests.
final Provider<List<ReleaseNote>> releaseHistoryProvider =
    Provider<List<ReleaseNote>>((Ref ref) => releaseHistory);

/// The release history (`/settings/whats-new`) in the Settings appearance:
/// newest first, entirely offline, read from the repository-owned
/// [releaseHistory].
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

    // Built eagerly, as before: the history is short, and every release stays
    // in the semantics tree at large text sizes.
    return SettingsHorizonScaffold.box(
      title: l10n.settingsWhatsNew,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizonGutter,
          20,
          horizonGutter,
          28 + MediaQuery.paddingOf(context).bottom,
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
    final MeridianPalette p = context.palette;

    final DateTime? date = note.parsedDate;
    final String? dateLabel = date == null
        ? null
        : DateFormat.yMMMMd(locale.toString()).format(date);
    final String heading = note.version ?? l10n.whatsNewUpcoming;
    final String? caption = note.status == ReleaseStatus.upcoming
        ? l10n.whatsNewDraft
        : dateLabel;
    final String? title = note.title?.resolve(locale);

    return DecoratedBox(
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: p.line)),
      ),
      child: Padding(
        padding: EdgeInsets.only(top: first ? 0 : 22, bottom: 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            MergeSemantics(
              child: Semantics(
                header: true,
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 10,
                  runSpacing: 2,
                  children: <Widget>[
                    Text(heading, style: context.type.body(17, bold: true)),
                    if (caption != null)
                      Text(
                        caption,
                        style: context.type.body(12, color: p.muted),
                      ),
                  ],
                ),
              ),
            ),
            if (title != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(title, style: context.type.body(14, bold: true)),
              ),
            for (final ReleaseText change in note.changes)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    ExcludeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 7, right: 10),
                        child: SizedBox(
                          width: 5,
                          height: 5,
                          child: ColoredBox(color: p.accent),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        change.resolve(locale),
                        style: context.type.body(14),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
