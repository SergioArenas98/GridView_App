import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../standings_row_view.dart';

/// Space above the scrolling content (`.stand { padding-top: 8px }`) and below
/// it (24px; the shell already reserves the navigation's height and inset).
const EdgeInsets standingsContentPadding = EdgeInsets.only(top: 8, bottom: 24);

/// The championship table: the selected table's status block, then its rows in
/// their delivered order, as one lazy list with its own controller and
/// [PageStorageKey], so each table keeps its own position.
class StandingsList extends StatelessWidget {
  const StandingsList({
    super.key,
    required this.keyPrefix,
    required this.storageKey,
    required this.controller,
    required this.onRefresh,
    required this.status,
    required this.rows,
    required this.onOpen,
    required this.cardBuilder,
    this.gapBefore,
  });

  final String keyPrefix;
  final String storageKey;
  final ScrollController controller;
  final Future<void> Function() onRefresh;
  final Widget status;
  final List<StandingsRowView> rows;

  final void Function(String entityId) onOpen;
  final Widget Function(int index, StandingsRowView row, VoidCallback onOpen)
  cardBuilder;

  /// Space above row [index]; null keeps the standard card rhythm. The
  /// Drivers table uses it to join its classification rows into one panel.
  final double Function(int index)? gapBefore;

  /// List items before the first row: the status block.
  static const int _leading = 1;

  @override
  Widget build(BuildContext context) {
    return StandingsRefresh(
      onRefresh: onRefresh,
      child: ListView.builder(
        // Keeps this table's own position when the other one is shown and
        // this list is rebuilt.
        key: PageStorageKey<String>(storageKey),
        controller: controller,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: standingsContentPadding,
        itemCount: rows.length + _leading,
        itemBuilder: (BuildContext context, int item) {
          if (item < _leading) return status;
          final int index = item - _leading;
          final StandingsRowView row = rows[index];
          final Key key = ValueKey<String>('$keyPrefix-${row.entityId}');
          void open() => onOpen(row.entityId);
          return Padding(
            key: key,
            padding: EdgeInsets.fromLTRB(
              GvPrimerLayout.gutter,
              gapBefore?.call(index) ?? (index == 0 ? 2 : 12),
              GvPrimerLayout.gutter,
              0,
            ),
            child: cardBuilder(index, row, open),
          );
        },
      ),
    );
  }
}

/// A materialized table that legitimately has no rows. A real state — not a
/// loader and not an error — and still refreshable.
class StandingsEmptyTable extends StatelessWidget {
  const StandingsEmptyTable({
    super.key,
    required this.title,
    required this.message,
    required this.status,
    required this.onRefresh,
  });

  final String title;
  final String message;
  final Widget status;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return StandingsRefresh(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: standingsContentPadding,
        children: <Widget>[
          status,
          GvPrimerEmptyState(
            icon: Icons.emoji_events_outlined,
            title: title,
            message: message,
            size: GvPrimerEmptySize.list,
          ),
        ],
      ),
    );
  }
}

/// A section-level first-load error: the shell, the season context and the
/// selector all stay usable, and retry targets exactly this table's resource.
class StandingsErrorTable extends StatelessWidget {
  const StandingsErrorTable({
    super.key,
    required this.title,
    required this.message,
    required this.onRetry,
  });

  final String title;
  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: <Widget>[
        GvPrimerEmptyState(
          icon: Icons.emoji_events_outlined,
          title: title,
          message: message,
          size: GvPrimerEmptySize.list,
          action: GvPrimerButton(label: l10n.retry, onPressed: onRetry),
        ),
      ],
    );
  }
}

/// The structured loading placeholder, shown only while the selected table has
/// no materialized local representation: six static 56px blocks in the
/// theme's placeholder colours (`.skeleton`, LT-16), announced once.
class StandingsSkeleton extends StatelessWidget {
  const StandingsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: <Widget>[
        GvPrimerLoading(
          semanticLabel: AppLocalizations.of(context).a11yLoading,
          child: Padding(
            key: const ValueKey<String>('standings-skeleton'),
            padding: const EdgeInsets.symmetric(
              horizontal: GvPrimerLayout.gutter,
              vertical: 8,
            ),
            child: Column(
              children: <Widget>[
                for (int i = 0; i < 6; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: 4),
                  const GvPrimerSkeleton(height: 56),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Pull-to-refresh in Primer roles: the accent spinner on the band.
class StandingsRefresh extends StatelessWidget {
  const StandingsRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final GvPrimerRoles roles = GvPrimerSurface.of(context).roles;
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: roles.text.accent,
      backgroundColor: roles.surface.band,
      child: child,
    );
  }
}
