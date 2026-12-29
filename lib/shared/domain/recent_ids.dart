/// Enough picks for a two-option comparison without pushing a picker's
/// grouped list off screen.
const maxRecentIds = 8;

/// [recents] with [id] first, without duplicates, cut to [maxRecentIds].
List<String> withRecent(List<String> recents, String id) => List.unmodifiable(
  [id, ...recents.where((other) => other != id)].take(maxRecentIds),
);
