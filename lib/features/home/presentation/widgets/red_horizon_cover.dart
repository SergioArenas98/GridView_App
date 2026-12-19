import 'package:flutter/material.dart';

import '../../../../core/theme/red_horizon/red_horizon.dart';
import '../../../../l10n/app_localizations.dart';
import 'red_horizon/cover_kit.dart'
    show AppearanceControl, CoverBrand, coverWhite, coverSoft;

class HorizonHomeControls extends StatelessWidget {
  const HorizonHomeControls({
    super.key,
    this.subtitle,
    this.environment,
    required this.onSettings,
    required this.onAppearance,
  });

  final String? subtitle, environment;
  final VoidCallback onSettings, onAppearance;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CoverBrand(environment: environment),
              if (subtitle case final text?)
                Text(
                  text.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.type.label(10, color: coverSoft),
                ),
            ],
          ),
        ),
        IconButton(
          key: const ValueKey<String>('home-settings'),
          tooltip: l10n.settingsOpen,
          onPressed: onSettings,
          icon: const Icon(Icons.settings_outlined, color: coverWhite),
          style: IconButton.styleFrom(minimumSize: const Size.square(48)),
        ),
        AppearanceControl(onTheme: onAppearance),
      ],
    );
  }
}
