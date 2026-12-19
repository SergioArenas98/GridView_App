import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The active round in the calendar branch. Home can change it without
/// replacing the branch navigator or any of its stored view state.
final atlasSelectionProvider =
    NotifierProvider<AtlasSelection, ({int season, int round})?>(
      AtlasSelection.new,
    );

class AtlasSelection extends Notifier<({int season, int round})?> {
  @override
  ({int season, int round})? build() => null;

  void select(int season, int round) => state = (season: season, round: round);
}
