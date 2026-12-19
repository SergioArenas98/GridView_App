import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/external_links.dart';
import '../../domain/data_source_attribution.dart';

/// One acknowledgements line in the Lab's 12 sp muted body type.
class SettingsCreditLine extends StatelessWidget {
  const SettingsCreditLine(this.text, {super.key, this.locale});

  final String text;

  /// The language of [text] when it is not the app language, for
  /// screen-reader pronunciation only.
  final Locale? locale;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      locale: locale,
      style: context.type.body(12, color: context.palette.muted),
    ),
  );
}

/// The attribution one data source is owed (GridView_Provider_Evaluation.md
/// §7.6.2), in the acknowledgements type:
///
/// 1. "Data from {source}, adapted by GridView under the {licence} licence."
///    The source and licence names link to the record's project and licence
///    URLs.
/// 2. "{source} does not endorse this application or guarantee data uptime,
///    availability or accuracy."
///
/// Then any notice the licensor supplied (creator designation, copyright),
/// retained verbatim (CC BY-NC-SA 4.0 §3(a)(1)(A)), and a Terms of use link
/// when the record has one.
///
/// Every name, link and supplied notice comes from the repository-owned record
/// unchanged; only the two sentences are GridView's own, localized copy. Links
/// are underlined and weighted as well as coloured, so they never rely on
/// colour alone, and each is a separate accessibility link.
class SettingsSourceCredit extends ConsumerStatefulWidget {
  const SettingsSourceCredit({super.key, required this.source});

  final DataSourceAttribution source;

  /// The language of the record's free text (supplied notices). The record is
  /// bundled with a single English value per field.
  static const Locale recordTextLocale = Locale('en');

  @override
  ConsumerState<SettingsSourceCredit> createState() =>
      _SettingsSourceCreditState();
}

class _SettingsSourceCreditState extends ConsumerState<SettingsSourceCredit> {
  // Stand-ins for the two links while the localized sentence is split. They
  // are private-use code points, so they cannot occur in real copy.
  static const String _sourceMark = '\uE000';
  static const String _licenseMark = '\uE001';

  late final TapGestureRecognizer _sourceTap = _recognizer(
    () => widget.source.sourceLink,
  );
  late final TapGestureRecognizer _licenseTap = _recognizer(
    () => widget.source.licenseLink,
  );
  late final TapGestureRecognizer _termsTap = _recognizer(
    () => widget.source.termsLink!,
  );

  TapGestureRecognizer _recognizer(ExternalLink Function() link) =>
      TapGestureRecognizer()..onTap = () => _open(link());

  Future<void> _open(ExternalLink link) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String failed = AppLocalizations.of(context).settingsOpenFailed;
    final bool opened = await ref.read(externalLinkLauncherProvider).open(link);
    if (opened || !messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failed)));
  }

  @override
  void dispose() {
    _sourceTap.dispose();
    _licenseTap.dispose();
    _termsTap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DataSourceAttribution source = widget.source;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final MeridianPalette p = context.palette;
    final TextStyle base = context.type.body(12, color: p.muted);
    final TextStyle link = base.copyWith(
      color: p.ink,
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
      decorationColor: p.ink,
    );
    final List<(String, String?)> notices = <(String, String?)>[
      (l10n.settingsSourceCredit, source.creatorDesignation),
      (l10n.settingsSourceCopyright, source.copyrightNotice),
    ];
    return Column(
      key: ValueKey<String>('data-source-${source.sourceId}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          key: ValueKey<String>('data-source-${source.sourceId}-credit'),
          padding: const EdgeInsets.only(bottom: 6),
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
        SettingsCreditLine(l10n.settingsAboutDataDisclaimer(source.name)),
        // Licensor-supplied notices, retained verbatim when present.
        for (final (String label, String? notice) in notices)
          if (notice != null && notice.trim().isNotEmpty)
            SettingsCreditLine(
              '$label · $notice',
              locale: SettingsSourceCredit.recordTextLocale,
            ),
        if (source.termsLink != null)
          Padding(
            key: ValueKey<String>('data-source-${source.sourceId}-terms'),
            padding: const EdgeInsets.only(bottom: 6),
            child: Text.rich(
              TextSpan(
                text: l10n.settingsSourceTerms,
                style: link,
                recognizer: _termsTap,
                semanticsLabel: l10n.settingsSourceTerms,
              ),
            ),
          ),
      ],
    );
  }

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
          semanticsLabel: target.$1,
        ),
      );
    }
    flush();
    return spans;
  }
}
