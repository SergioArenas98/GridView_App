import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/preferences/preferences_repository.dart';
import '../../../core/theme/red_horizon/red_horizon.dart';
import '../../../l10n/app_localizations.dart';
import 'red_horizon/settings_horizon.dart';

/// One selectable preference value, already reduced to localized copy.
class PreferenceChoice<T> {
  const PreferenceChoice({
    required this.value,
    required this.label,
    this.description,
  });

  final T value;
  final String label;
  final String? description;
}

/// The approved Red Horizon preference dialog for a single preference.
///
/// One dialog serves appearance, language and time display, so the three
/// cannot drift apart in behaviour or accessibility. It is presented by the
/// preserved `/settings/{theme,language,time}` routes over Settings.
///
/// Selecting applies immediately through the production preference
/// repository. The dialog stays open so the new selection can be read in
/// place, and an appearance or language change re-renders it in place.
///
/// A failed write is reported with a localized, non-technical message. The
/// repository has already reverted the visible value, so what the reader sees
/// always matches what is stored. A superseded write (a newer selection won)
/// is silent.
class PreferenceChoiceScreen<T> extends ConsumerWidget {
  const PreferenceChoiceScreen({
    super.key,
    required this.title,
    required this.choices,
    required this.selected,
    required this.onSelected,
  });

  final String title;
  final List<PreferenceChoice<T>> choices;
  final T selected;
  final Future<PreferenceWriteOutcome> Function(T value) onSelected;

  /// The Close action's key.
  static const Key closeKey = ValueKey<String>('settings-dialog-close');

  /// The key of the option for [value].
  static Key optionKey(Object? value) =>
      ValueKey<Object?>('preference-option-$value');

  @override
  Widget build(BuildContext context, WidgetRef ref) => SettingsHorizonDialog(
    title: title,
    contentPadding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
    content: Builder(
      builder: (BuildContext context) {
        final MeridianPalette p = context.palette;
        return RadioGroup<T>(
          groupValue: selected,
          onChanged: (T? value) {
            if (value == null || value == selected) return;
            unawaited(_select(context, value));
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final PreferenceChoice<T> choice in choices)
                RadioListTile<T>(
                  key: optionKey(choice.value),
                  value: choice.value,
                  activeColor: p.accent,
                  title: Text(choice.label),
                  subtitle: choice.description == null
                      ? null
                      : Text(choice.description!),
                ),
            ],
          ),
        );
      },
    ),
  );

  Future<void> _select(BuildContext context, T value) async {
    // Captured before the write: the messenger and the message stay valid even
    // if an appearance or language change rebuilds this dialog meanwhile.
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String failed = AppLocalizations.of(context).settingsSaveFailed;
    unawaited(HapticFeedback.selectionClick());
    final PreferenceWriteOutcome outcome = await onSelected(value);
    if (outcome != PreferenceWriteOutcome.failed || !messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failed)));
  }
}
