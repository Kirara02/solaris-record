import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'domain/pool_type.dart';

part 'pool_selection.g.dart';

/// What the Convene screen shows: one pull type, or `null` for the global
/// overview. Shared so the wide layout's navigation rail, the phone's
/// Overview / Convene tabs and the screen's own selector stay in sync.
///
/// The URL decides it: the UI navigates to a pool's path and the router
/// selects it from there, so links, reloads and back agree with the screen.
@Riverpod(keepAlive: true)
class SelectedPool extends _$SelectedPool {
  @override
  PoolType? build() => null;

  /// The last pull type shown, so the phone's Convene tab reopens it after a
  /// visit to the Overview tab.
  PoolType _lastPool = PoolType.values.first;

  PoolType get lastPool => _lastPool;

  void select(PoolType? pool) {
    if (pool != null) _lastPool = pool;
    state = pool;
  }
}
