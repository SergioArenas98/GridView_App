import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/external_links.dart';
import '../../domain/data_source_attribution.dart';
import 'settings_external_link_row.dart';
import 'settings_information.dart';
import 'settings_primer_text.dart';
import 'settings_snackbar.dart';

/// The attribution one data source is owed (GridView_Provider_Evaluation.md
/// §7.6.2), in two sentences and one link.
///
/// 1. "Data from {source}, adapted by GridView under the {licence} licence."
///    The source name and the licence name are inline links to the record's
///    project and licence URLs.
/// 2. "{source} does not endorse this application or guarantee data uptime,
///    availability or accuracy."
///
/// Then any notice the licensor supplied (creator designation, copyright),
/// retained verbatim (CC BY-NC-SA 4.0 §3(a)(1)(A)), and a compact Terms of use
/// link when the record has one.
///
/// Every name, link and supplied notice comes from the repository-owned record
/// unchanged; only the two sentences are GridView's own, localized copy. The
/// record keeps the licensor's original English warranty notice
/// (`warrantyDisclaimerNotice`): sentence 2 is its localized rendering, so the
/// notice is not shown a second time. How or when data arrives is deliberately
/// not described.
///
/// Inline links are underlined as well as weighted, so they never rely on
/// colour alone, and each is a separate accessibility link.
class DataSourceAttributionCard extends ConsumerStatefulWidget {
  const DataSourceAttributionCard({super.key, required this.source});

  final DataSourceAttribution source;

  /// The language of the record's free text (supplied notices), for
  /// screen-reader pronunciation only (SF-13).
  ///
  /// The record is repository-owned and bundled (ADR 0019): it has a single,
  /// unlocalized value per field, written in English. It carries no language
  /// tag, so a localized record would need this revisited.
  static const Locale recordTextLocale = Locale('en');

  @override
  ConsumerState<DataSourceAttributionCard> createState() =>
      _DataSourceAttributionCardState();
}

class _DataSourceAttributionCardState
    extends ConsumerState<DataSourceAttributionCard> {
  // Stand-ins for the two links while the localized sentence is split. They
  // are private-use code points, so they cannot occur in real copy.
  static const String _sourceMark = '';
  static const String _licenseMark = '';

  late TapGestureRecognizer _sourceTap;
  late TapGestureRecognizer _licenseTap;

  @override
  void initState() {
    super.initState();
    _sourceTap = _recognizer(() => widget.source.sourceLink);
    _licenseTap = _recognizer(() => widget.source.licenseLink);
  }

  TapGestureRecognizer _recognizer(ExternalLink Function() link) =>
      TapGestureRecognizer()
        ..onTap = () => openSettingsExternalLink(context, ref, link());

  @override
  void dispose() {
    _sourceTap.dispose();
    _licenseTap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DataSourceAttribution source = widget.source;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ExternalLink? terms = source.termsLink;
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    final TextStyle base = SettingsType.reading.style().copyWith(
      color: roles.text.primary,
    );
    final TextStyle link = base.copyWith(
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
      decorationColor: roles.text.primary,
    );
    return Padding(
      key: ValueKey<String>('data-source-${source.sourceId}'),
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _Sentence(
            key: ValueKey<String>('data-source-${source.sourceId}-credit'),
            child: Text.rich(
              TextSpan(
                style: base,
                children: _split(
                  l10n.settingsAboutDataCredit(_sourceMark, _licenseMark),
                  link,
                  <String, (String, TapGestureRecognizer)>{
                    _sourceMark: (source.name, _sourceTap),
                    _licenseMark: (source.licenseName, _licenseTap),
                  },
                ),
              ),
            ),
          ),
          SettingsProse(l10n.settingsAboutDataDisclaimer(source.name), top: 12),
          // Licensor-supplied notices, retained verbatim when present. An
          // absent notice renders as nothing, and with none the list renders
          // nothing at all.
          Padding(
            padding: EdgeInsets.only(top: _hasSuppliedNotice ? 12 : 0),
            child: SettingsFactList(
              leadingRule: SettingsFactRule.hairline,
              facts: <SettingsFact>[
                SettingsFact(
                  label: l10n.settingsSourceCredit,
                  value: source.creatorDesignation,
                  kind: SettingsFactKind.prose,
                  valueLocale: DataSourceAttributionCard.recordTextLocale,
                ),
                SettingsFact(
                  label: l10n.settingsSourceCopyright,
                  value: source.copyrightNotice,
                  kind: SettingsFactKind.prose,
                  valueLocale: DataSourceAttributionCard.recordTextLocale,
                ),
              ],
            ),
          ),
          if (terms != null) ...<Widget>[
            const SizedBox(height: 8),
            SettingsExternalLinkRow(
              key: ValueKey<String>('data-source-${source.sourceId}-terms'),
              title: l10n.settingsSourceTerms,
              divider: true,
              onActivate: () => openSettingsExternalLink(context, ref, terms),
            ),
          ],
        ],
      ),
    );
  }

  bool get _hasSuppliedNotice => <String?>[
    widget.source.creatorDesignation,
    widget.source.copyrightNotice,
  ].any((String? notice) => notice != null && notice.isNotEmpty);

  /// Splits [text] at each mark in [links], turning every mark into its linked
  /// label, and leaves the rest as plain text.
  List<InlineSpan> _split(
    String text,
    TextStyle linkStyle,
    Map<String, (String, TapGestureRecognizer)> links,
  ) {
    final List<InlineSpan> spans = <InlineSpan>[];
    final StringBuffer plain = StringBuffer();
    void flush() {
      if (plain.isEmpty) return;
      spans.add(TextSpan(text: plain.toString()));
      plain.clear();
    }

    for (final String character in text.split('')) {
      final (String, TapGestureRecognizer)? target = links[character];
      if (target == null) {
        plain.write(character);
        continue;
      }
      flush();
      spans.add(
        TextSpan(
          text: target.$1,
          style: linkStyle,
          recognizer: target.$2,
          // Spoken as the label alone; the recognizer makes it a link.
          semanticsLabel: target.$1,
        ),
      );
    }
    flush();
    return spans;
  }
}

/// A reading-measure block on the gutter.
class _Sentence extends StatelessWidget {
  const _Sentence({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: GvPrimerLayout.gutter),
    child: SettingsMeasure(size: SettingsType.reading.size, child: child),
  );
}
