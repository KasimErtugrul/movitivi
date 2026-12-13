import 'dart:math';

import '../models/media_summary.dart';
import '../models/media_type.dart';
import 'share_repository.dart';
import 'tmdb_repository.dart';

class DiscoveryRepository {
  DiscoveryRepository(this._tmdb, this._shares, {Random? random})
    : _rng = random ?? Random();

  final TmdbRepository _tmdb;
  final ShareRepository _shares;
  final Random _rng;

  Future<List<MediaSummary>> findUnshared(
    MediaType type, {
    int count = 10,
    int maxAttempts = 4,
    int minVotes = 10,
    int maxVotes = 300,
  }) async {
    final found = <MediaSummary>[];
    final seen = <int>{};

    for (var i = 0; i < maxAttempts && found.length < count; i++) {
      final candidates = type == MediaType.person
          ? await _tmdb.popularPeople(page: 20 + _rng.nextInt(180))
          : await _tmdb.discover(
              type,
              page: 1 + _rng.nextInt(60),
              minVotes: minVotes,
              maxVotes: maxVotes,
            );

      final fresh = candidates
          .where((c) => c.imagePath != null && seen.add(c.id))
          .toList();
      if (fresh.isEmpty) continue;

      final taken = await _shares.sharedIds(
        type,
        fresh.map((c) => c.id).toList(),
      );
      found.addAll(fresh.where((c) => !taken.contains(c.id)));
    }
    return found.take(count).toList();
  }
}
