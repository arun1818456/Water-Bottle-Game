import 'dart:collection';
import 'dart:math';
import '../models/bottle.dart';

class HintMove {
  final int fromIndex;
  final int toIndex;
  final int color;
  final int amount;

  const HintMove({
    required this.fromIndex,
    required this.toIndex,
    required this.color,
    required this.amount,
  });

  @override
  String toString() => 'Hint(from: $fromIndex, to: $toIndex, color: $color)';
}

/// Advanced BFS Solver that finds optimal moves for hints and detects deadlocks
class WaterSortSolver {
  WaterSortSolver._();

  /// Checks if the board has reached the winning state
  static bool isSolved(List<Bottle> bottles) {
    for (final bottle in bottles) {
      if (bottle.isTallMulticolor && !bottle.isFull) return false;
      if (!bottle.isCompleted) return false;
    }
    return true;
  }

  /// Checks if any valid pour is possible on the current board
  static bool hasAnyValidMove(List<Bottle> bottles) {
    final tallPending = Bottle.tallPendingColorsForBoard(bottles);
    for (var from = 0; from < bottles.length; from++) {
      final src = bottles[from];
      if (src.isEmpty || src.isTallMulticolor) continue;
      // Don't count pouring from an already completed bottle unless a tall bottle still needs its color
      final isLockedComplete = src.isCompleted &&
          src.isFull &&
          (src.topColor == null || !tallPending.contains(src.topColor));
      if (isLockedComplete) continue;

      for (var to = 0; to < bottles.length; to++) {
        if (from == to) continue;
        final dst = bottles[to];
        if (dst.isFull) continue;

        if (src.canPourInto(dst)) {
          // Moving a pure bottle to an empty normal bottle is redundant,
          // but pouring into a tall collector bottle (even when empty) IS progress.
          if (!dst.isTallMulticolor && dst.isEmpty && src.isPure) {
            continue;
          }
          return true;
        }
      }
    }
    return false;
  }

  /// Finds the next optimal move using BFS. Returns null if unsolvable or already solved.
  static HintMove? findNextHint(List<Bottle> bottles, {int maxSearchNodes = 15000}) {
    if (isSolved(bottles)) return null;

    final queue = Queue<_SolverNode>();
    final visited = <String>{};

    // Deep copy initial state preserving capacities, hidden indices, and tall bottle rules
    final capacities = bottles.map((b) => b.capacity).toList();
    final isTall = bottles.map((b) => b.isTallMulticolor).toList();
    final targetColors = bottles.map((b) => b.targetColors).toList();
    final initialLayers = bottles.map((b) => List<int>.from(b.layers)).toList();
    final initialHidden = bottles.map((b) => Set<int>.from(b.hiddenIndices)).toList();
    final startNode = _SolverNode(
      state: initialLayers,
      hidden: initialHidden,
      firstMove: null,
    );

    queue.add(startNode);
    visited.add(_canonicalHash(initialLayers, initialHidden, isTall, targetColors));

    var nodesSearched = 0;

    while (queue.isNotEmpty && nodesSearched < maxSearchNodes) {
      nodesSearched++;
      final current = queue.removeFirst();

      // Check if current state is solved
      if (_isStateSolved(current.state, current.hidden, capacities, isTall)) {
        return current.firstMove;
      }

      final tallPending =
          _pendingTallColors(current.state, capacities, isTall, targetColors);

      // Generate next valid moves
      for (var from = 0; from < current.state.length; from++) {
        if (isTall[from]) continue;
        final fromLayers = current.state[from];
        final fromHidden = current.hidden[from];
        final fromCap = capacities[from];
        if (fromLayers.isEmpty) continue;

        // Skip full completed bottles unless a tall bottle still needs this color
        final isPureFull = fromLayers.length == fromCap &&
            fromHidden.isEmpty &&
            fromLayers.every((c) => c == fromLayers.first);
        if (isPureFull && !tallPending.contains(fromLayers.first)) {
          continue;
        }

        final topColor = fromLayers.last;
        final topCount = _countTopColor(fromLayers, fromHidden);

        for (var to = 0; to < current.state.length; to++) {
          if (from == to) continue;
          final toLayers = current.state[to];
          final toCap = capacities[to];
          if (toLayers.length >= toCap) continue;

          int space;
          if (isTall[to]) {
            final bandIndex = toLayers.length ~/ 4;
            final targets = targetColors[to];
            if (bandIndex >= targets.length || topColor != targets[bandIndex]) {
              continue;
            }
            var endBand = bandIndex;
            while (endBand + 1 < targets.length &&
                targets[endBand + 1] == topColor) {
              endBand++;
            }
            space = min(toCap, (endBand + 1) * 4) - toLayers.length;
          } else {
            // Pour rules for normal bottles
            if (toLayers.isEmpty) {
              // Avoid moving a pure exposed stack to an empty bottle (wasted symmetric move)
              if (fromHidden.isEmpty && fromLayers.every((c) => c == topColor)) {
                continue;
              }
            } else if (toLayers.last != topColor) {
              continue;
            }
            space = toCap - toLayers.length;
          }

          final pourAmount = min(topCount, space);
          if (pourAmount <= 0) continue;

          // Apply move matching Bottle.pourInto behavior
          final nextState = current.state.map((l) => List<int>.from(l)).toList();
          final nextHidden = current.hidden.map((h) => Set<int>.from(h)).toList();
          for (var k = 0; k < pourAmount; k++) {
            final color = nextState[from].removeLast();
            nextHidden[from].remove(nextState[from].length);
            nextState[to].add(color);
          }
          if (nextState[from].isNotEmpty) {
            nextHidden[from].remove(nextState[from].length - 1);
          }
          if (nextState[to].isNotEmpty) {
            nextHidden[to].remove(nextState[to].length - 1);
          }

          final hash = _canonicalHash(nextState, nextHidden, isTall, targetColors);
          if (!visited.contains(hash)) {
            visited.add(hash);

            final firstMove = current.firstMove ??
                HintMove(
                  fromIndex: from,
                  toIndex: to,
                  color: topColor,
                  amount: pourAmount,
                );

            queue.add(_SolverNode(
              state: nextState,
              hidden: nextHidden,
              firstMove: firstMove,
            ));
          }
        }
      }
    }

    // Fallback: If BFS reached node limit, return any immediate valid move
    final tallPendingFallback = Bottle.tallPendingColorsForBoard(bottles);
    for (var from = 0; from < bottles.length; from++) {
      final src = bottles[from];
      final isLockedComplete = src.isCompleted &&
          src.isFull &&
          (src.topColor == null || !tallPendingFallback.contains(src.topColor));
      if (src.isEmpty || src.isTallMulticolor || isLockedComplete) continue;
      for (var to = 0; to < bottles.length; to++) {
        if (from == to || bottles[to].isFull) continue;
        if (src.canPourInto(bottles[to])) {
          if (!bottles[to].isTallMulticolor && bottles[to].isEmpty && src.isPure) {
            continue;
          }
          return HintMove(
            fromIndex: from,
            toIndex: to,
            color: src.topColor!,
            amount: src.calculatePourAmount(bottles[to]),
          );
        }
      }
    }

    return null;
  }

  static Set<int> _pendingTallColors(
    List<List<int>> state,
    List<int> capacities,
    List<bool> isTall,
    List<List<int>> targetColors,
  ) {
    final pending = <int>{};
    for (var i = 0; i < state.length; i++) {
      if (!isTall[i] || state[i].length >= capacities[i]) continue;
      final filledBands = state[i].length ~/ 4;
      final targets = targetColors[i];
      for (var b = filledBands; b < targets.length; b++) {
        pending.add(targets[b]);
      }
    }
    return pending;
  }

  static int _countTopColor(List<int> list, Set<int> hidden) {
    if (list.isEmpty) return 0;
    final top = list.last;
    var count = 0;
    for (var i = list.length - 1; i >= 0; i--) {
      final isHidden = hidden.contains(i) && i < list.length - 1;
      if (list[i] == top && !isHidden) {
        count++;
      } else {
        break;
      }
    }
    return count;
  }

  static bool _isStateSolved(
    List<List<int>> state,
    List<Set<int>> hidden,
    List<int> capacities,
    List<bool> isTall,
  ) {
    for (var i = 0; i < state.length; i++) {
      final b = state[i];
      if (isTall[i]) {
        if (b.length != capacities[i] || hidden[i].isNotEmpty) return false;
        continue;
      }
      if (b.isEmpty) continue;
      if (b.length != capacities[i]) return false;
      if (hidden[i].isNotEmpty) return false;
      final first = b.first;
      if (!b.every((c) => c == first)) return false;
    }
    return true;
  }

  static String _canonicalHash(
    List<List<int>> state,
    List<Set<int>> hidden,
    List<bool> isTall,
    List<List<int>> targetColors,
  ) {
    final entries = <String>[];
    for (var i = 0; i < state.length; i++) {
      final h = hidden[i].toList()..sort();
      final prefix = isTall[i] ? 'T${targetColors[i].join(',')}:' : '';
      entries.add('$prefix${state[i].join(',')}:${h.join(',')}');
    }
    entries.sort();
    return entries.join('|');
  }
}

class _SolverNode {
  final List<List<int>> state;
  final List<Set<int>> hidden;
  final HintMove? firstMove;

  _SolverNode({
    required this.state,
    required this.hidden,
    required this.firstMove,
  });
}
