import 'dart:math';
import '../../../core/constants/app_colors.dart';
import '../models/bottle.dart';
import 'water_sort_solver.dart';

/// Level configuration model
class LevelData {
  final int id;
  final String difficulty;
  final int bottleCount;
  final int emptyBottles;
  final List<List<int>> bottles;
  final List<Set<int>>? hiddenLayers;
  final List<int>? tallBottleTargetColors;

  LevelData({
    required this.id,
    required this.difficulty,
    required this.bottleCount,
    required this.emptyBottles,
    required this.bottles,
    this.hiddenLayers,
    this.tallBottleTargetColors,
  });

  bool get hasTallBottle =>
      tallBottleTargetColors != null && tallBottleTargetColors!.isNotEmpty;

  factory LevelData.fromJson(Map<String, dynamic> json) {
    final rawBottles = json['bottles'] as List;
    final parsedBottles = <List<int>>[];
    final parsedHidden = <Set<int>>[];

    for (var b in rawBottles) {
      if (b is Map<String, dynamic>) {
        parsedBottles.add(List<int>.from(b['layers'] as List));
        if (b.containsKey('hidden')) {
          parsedHidden.add(Set<int>.from((b['hidden'] as List).cast<int>()));
        } else {
          parsedHidden.add(<int>{});
        }
      } else if (b is List) {
        parsedBottles.add(List<int>.from(b));
        parsedHidden.add(<int>{});
      }
    }

    // Auto-enrich levels with mystery layers if not explicitly defined
    if (!parsedHidden.any((s) => s.isNotEmpty)) {
      final levelId = json['id'] as int? ?? 1;
      final diff = json['difficulty'] as String? ?? 'Custom';
      final isHard = diff == 'Hard' ||
          diff == 'Expert' ||
          diff == 'Very Hard' ||
          diff == 'Master+' ||
          diff == 'Grandmaster' ||
          diff == 'Aqua Legend';

      // Show mystery layers on ALL hard levels, and periodically on medium/easy levels >= 5
      final isPeriodic = levelId >= 5 && (levelId % 2 == 0 || levelId % 3 == 0);

      if (isHard || isPeriodic) {
        final rand = Random(levelId * 7919);
        final eligibleIndices = <int>[];
        for (var i = 0; i < parsedBottles.length; i++) {
          if (parsedBottles[i].length >= 3) {
            eligibleIndices.add(i);
          }
        }

        if (eligibleIndices.isNotEmpty) {
          eligibleIndices.shuffle(rand);
          final countToHide = isHard
              ? min(eligibleIndices.length, 3)
              : min(eligibleIndices.length, 2);

          for (var k = 0; k < countToHide; k++) {
            final idx = eligibleIndices[k];
            parsedHidden[idx].add(0); // Hide bottom layer
            if (parsedBottles[idx].length >= 4 && (isHard || k == 0 || levelId % 4 == 0)) {
              parsedHidden[idx].add(1); // Hide second layer
            }
          }
        }
      }
    }

    List<int>? tallTargets;
    final rawTall = json['tallBottle'];
    if (rawTall is Map<String, dynamic> && rawTall['targetColors'] is List) {
      tallTargets = List<int>.from((rawTall['targetColors'] as List).cast<int>());
    }

    return LevelData(
      id: json['id'] as int,
      difficulty: json['difficulty'] as String? ?? 'Custom',
      bottleCount: json['bottleCount'] as int? ?? parsedBottles.length,
      emptyBottles: json['emptyBottles'] as int? ??
          parsedBottles.where((b) => b.isEmpty).length,
      bottles: parsedBottles,
      hiddenLayers: parsedHidden.any((s) => s.isNotEmpty) ? parsedHidden : null,
      tallBottleTargetColors: tallTargets,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'difficulty': difficulty,
        'bottleCount': bottleCount,
        'emptyBottles': emptyBottles,
        'bottles': List.generate(bottles.length, (i) {
          final hidden = (hiddenLayers != null && i < hiddenLayers!.length)
              ? hiddenLayers![i].toList()
              : <int>[];
          if (hidden.isNotEmpty) {
            return {'layers': bottles[i], 'hidden': hidden};
          }
          return bottles[i];
        }),
        if (tallBottleTargetColors != null && tallBottleTargetColors!.isNotEmpty)
          'tallBottle': {
            'capacity': tallBottleTargetColors!.length * 4,
            'targetColors': tallBottleTargetColors,
          },
      };
}

/// Procedural level generator for infinite levels beyond handcrafted levels
class ProceduralLevelGenerator {
  ProceduralLevelGenerator._();

  /// Special Tall Collector Bottle levels appear periodically after level 200.
  static bool isTallBottleLevel(int levelId) =>
      levelId > 200 && levelId % 15 == 0;

  /// Half of tall bottle levels use Crystal Transparent Water (colorId 17) across
  /// the entire tall bottle; the other half use 3 distinct target colors.
  static bool isTransparentTallBottleLevel(int levelId) =>
      isTallBottleLevel(levelId) && (levelId ~/ 15).isEven;

  static LevelData generateLevel(int levelId) {
    // Determine difficulty parameters based on level number.
    // All generated levels use zero completely empty bottles (`emptyBottles: 0`)
    // and match `colorCount = bottleCount - 2` (or 4 regular colors + 12 crystal
    // water units across 9 bottles for Crystal Bottle tall levels).
    final bool isTallLevel = isTallBottleLevel(levelId);
    final bool isTransparentTall = isTransparentTallBottleLevel(levelId);
    final int colorCount = isTransparentTall
        ? 4
        : (isTallLevel ? 7 : _getColorCountForLevel(levelId));
    final String difficultyTitle = isTransparentTall
        ? 'Crystal Bottle'
        : (isTallLevel ? 'Mega Bottle' : _getDifficultyTitle(levelId));

    final bottleCount = isTallLevel ? 9 : (colorCount + 2);
    final seed = 50000 + levelId * 101;
    final maxAttempts = isTallLevel ? 320 : 80;

    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final rand = Random(seed + attempt * 7919);

      // Pick `colorCount` distinct colors from the 16-color palette
      final palette = List<int>.generate(AppColors.maxStandardColorId, (i) => i + 1)
        ..shuffle(rand);
      final chosenColors = palette.sublist(0, colorCount);

      final List<int>? tallTargets = isTransparentTall
          ? List<int>.filled(3, AppColors.transparentWaterColorId)
          : (isTallLevel
              ? (List<int>.from(chosenColors)..shuffle(rand)).sublist(0, 3)
              : null);

      // Create pool of 4 units per regular color, plus 12 units of transparent water if Crystal Bottle
      final colorPool = <int>[];
      for (final c in chosenColors) {
        for (var k = 0; k < 4; k++) {
          colorPool.add(c);
        }
      }
      if (isTransparentTall) {
        for (var k = 0; k < 12; k++) {
          colorPool.add(AppColors.transparentWaterColorId);
        }
      }
      colorPool.shuffle(rand);

      // Distribute all 28 (or colorCount * 4) units across `bottleCount` bottles
      // leaving 8 total free slots across partial bottles (0 empty bottles).
      final bottles = _distributeAcrossBottles(colorPool, bottleCount, rand);

      // Check that no bottle is already pure or has 3+ identical stacked layers
      if (_hasPureOrTripleRun(bottles)) continue;

      final hidden = _generateMysteryLayers(levelId, difficultyTitle, bottles, rand);
      final bottleModels = List<Bottle>.generate(
        bottleCount,
        (i) => Bottle(
          layers: List<int>.from(bottles[i]),
          hiddenIndices: hidden != null ? Set<int>.from(hidden[i]) : <int>{},
        ),
      );
      if (tallTargets != null) {
        bottleModels.add(
          Bottle(
            capacity: tallTargets.length * 4,
            isTallMulticolor: true,
            targetColors: tallTargets,
          ),
        );
      }

      if (WaterSortSolver.hasAnyValidMove(bottleModels) &&
          _canQuickSolve(bottleModels, maxNodes: isTallLevel ? 10000 : 4000)) {
        return LevelData(
          id: levelId,
          difficulty: difficultyTitle,
          bottleCount: bottleCount,
          emptyBottles: 0,
          bottles: bottles,
          hiddenLayers: hidden,
          tallBottleTargetColors: tallTargets,
        );
      }
    }

    // Solvable-by-construction reverse fallback with zero empty bottles
    return _generateReverseSolvable(
      levelId,
      colorCount,
      bottleCount,
      difficultyTitle,
      isTallLevel: isTallLevel,
      isTransparentTall: isTransparentTall,
    );
  }

  static int _getColorCountForLevel(int levelId) {
    if (levelId <= 140) return 8;
    if (levelId <= 170) return 9;
    if (levelId <= 200) return 10;
    if (levelId <= 250) return 11;
    if (levelId <= 400) return min(14, 12 + ((levelId - 250) ~/ 50));

    // Levels > 400: 12-level variety cycle matching levels 109-400
    // bottleCount = colorCount + 2 (so 5..13 colors => 7..15 bottles)
    final cyclePos = (levelId - 1) % 12;
    final cycleIndex = (levelId - 1) ~/ 12;

    switch (cyclePos) {
      case 0: // Easy (7 or 8 bottles)
        return (cycleIndex % 2 == 0) ? 5 : 6;
      case 1: // Easy (7 or 8 bottles)
        return (cycleIndex % 2 == 1) ? 5 : 6;
      case 2: // Easy (7 or 8 bottles)
        return ((cycleIndex + levelId) % 2 == 0) ? 5 : 6;
      case 3: // Hard (11 or 12 bottles)
        return (cycleIndex % 2 == 0) ? 9 : 10;
      case 4: // Hard (11 or 12 bottles)
        return (cycleIndex % 2 == 1) ? 9 : 10;
      case 5: // Expert (14 or 15 bottles)
        return (cycleIndex % 2 == 0) ? 12 : 13;
      case 6: // Medium (9 or 10 bottles)
      case 8:
      case 10:
        return (cycleIndex % 2 == 0) ? 7 : 8;
      case 7: // Medium (9 or 10 bottles)
      case 9:
        return (cycleIndex % 2 == 1) ? 7 : 8;
      case 11: // Hard (12 or 13 bottles)
      default:
        return (cycleIndex % 2 == 0) ? 10 : 11;
    }
  }

  static List<List<int>> _distributeAcrossBottles(
    List<int> colorPool,
    int bottleCount,
    Random rand,
  ) {
    // Distribute `colorCount * 4` units into `bottleCount` (= colorCount + 2)
    // non-empty bottles with varied 1..4 layers each (total capacity shortfall = 8 slots).
    final lengths = List<int>.filled(bottleCount, 4);
    var slotsToRemove = 8;
    final indices = List<int>.generate(bottleCount, (i) => i)..shuffle(rand);

    // Give ~2-3 bottles deeper free space (2 layers) so fill levels look varied like 1-400
    final twoLayerTargets = min(3, max(1, bottleCount ~/ 4));
    for (var i = 0; i < twoLayerTargets && slotsToRemove >= 2; i++) {
      final idx = indices[i];
      lengths[idx] -= 2;
      slotsToRemove -= 2;
    }

    // Spread remaining free slots across other bottles
    for (var i = twoLayerTargets; i < indices.length && slotsToRemove > 0; i++) {
      final idx = indices[i];
      if (lengths[idx] > 2) {
        lengths[idx]--;
        slotsToRemove--;
      }
    }

    // Fallback pass if small bottleCount still has slots to remove
    while (slotsToRemove > 0) {
      for (final idx in indices) {
        if (slotsToRemove <= 0) break;
        if (lengths[idx] > 1) {
          lengths[idx]--;
          slotsToRemove--;
        }
      }
    }
    lengths.shuffle(rand);

    final bottles = <List<int>>[];
    var offset = 0;
    for (var i = 0; i < bottleCount; i++) {
      final len = lengths[i];
      bottles.add(colorPool.sublist(offset, offset + len));
      offset += len;
    }
    return bottles;
  }

  static bool _hasPureOrTripleRun(List<List<int>> bottles) {
    for (final b in bottles) {
      if (b.isEmpty) return true;
      if (b.every((c) => c == b.first)) return true;
      if (b.length >= 3 &&
          ((b[0] == b[1] && b[1] == b[2]) ||
              (b.length == 4 && b[1] == b[2] && b[2] == b[3]))) {
        return true;
      }
    }
    return false;
  }

  static bool _canQuickSolve(List<Bottle> initial, {int maxNodes = 4000}) {
    final visited = <String>{};
    var nodes = 0;

    bool dfs(List<Bottle> bs) {
      if (WaterSortSolver.isSolved(bs)) return true;
      if (nodes >= maxNodes) return false;

      final entries = <String>[];
      for (final b in bs) {
        final h = b.hiddenIndices.toList()..sort();
        final prefix = b.isTallMulticolor ? 'T${b.targetColors.join(',')}:' : '';
        entries.add('$prefix${b.layers.join(',')}:${h.join(',')}');
      }
      entries.sort();
      if (!visited.add(entries.join('|'))) return false;
      nodes++;

      final tallPending = Bottle.tallPendingColorsForBoard(bs);
      final moves = <(int score, int from, int to)>[];
      for (var from = 0; from < bs.length; from++) {
        final src = bs[from];
        final isLockedComplete = src.isCompleted &&
            src.isFull &&
            (src.topColor == null || !tallPending.contains(src.topColor));
        if (src.isEmpty || src.isTallMulticolor || isLockedComplete) {
          continue;
        }
        final topCnt = src.topColorCount;

        for (var to = 0; to < bs.length; to++) {
          if (from == to) continue;
          final dst = bs[to];
          if (!src.canPourInto(dst)) continue;
          if (dst.isEmpty && src.isPure) continue;

          final amount = src.calculatePourAmount(dst);
          if (amount <= 0) continue;

          var score = 0;
          if (dst.isTallMulticolor) {
            score += 900 + amount * 25;
            if (src.layers.length == amount) score += 200;
          } else if (dst.isNotEmpty) {
            if (dst.isPure && dst.layers.length + amount == dst.capacity) {
              score += 1000;
            } else if (dst.isPure) {
              score += 400 + amount * 20;
            } else {
              score += 150 + amount * 15;
            }
            if (src.layers.length == amount) score += 200;
          } else {
            score += (amount == topCnt && src.layers.length > amount) ? 80 : 10;
          }
          if (src.layers.length > amount &&
              src.hiddenIndices.contains(src.layers.length - amount - 1)) {
            score += 50;
          }
          moves.add((score, from, to));
        }
      }

      moves.sort((a, b) => b.$1.compareTo(a.$1));

      for (final m in moves) {
        final next = bs.map((b) => b.clone()).toList();
        next[m.$2].pourInto(next[m.$3]);
        if (dfs(next)) return true;
        if (nodes >= maxNodes) return false;
      }
      return false;
    }

    return dfs(initial.map((b) => b.clone()).toList());
  }

  static List<Set<int>>? _generateMysteryLayers(
    int levelId,
    String difficultyTitle,
    List<List<int>> bottles,
    Random rand,
  ) {
    if (levelId < 8) return null;

    // Match 1-400 pacing: breather levels on cycle positions 0, 6, 10 have no mystery layers
    if (levelId > 400) {
      final cyclePos = (levelId - 1) % 12;
      if (cyclePos == 0 || cyclePos == 6 || cyclePos == 10) {
        return null;
      }
    }

    final isHardOrExpert = difficultyTitle == 'Hard' ||
        difficultyTitle == 'Expert' ||
        difficultyTitle == 'Master+' ||
        difficultyTitle == 'Grandmaster' ||
        difficultyTitle == 'Aqua Legend';

    final hiddenLayers = List.generate(bottles.length, (_) => <int>{});
    final eligibleIndices = <int>[];

    for (var i = 0; i < bottles.length; i++) {
      if (bottles[i].length >= 3) {
        eligibleIndices.add(i);
      }
    }

    if (eligibleIndices.isNotEmpty) {
      eligibleIndices.shuffle(rand);
      final maxHide = isHardOrExpert ? 3 : 2;
      final countToHide = min(eligibleIndices.length, levelId >= 20 ? maxHide : 2);
      for (var k = 0; k < countToHide; k++) {
        final idx = eligibleIndices[k];
        hiddenLayers[idx].add(0); // Hide bottom layer
        if (bottles[idx].length >= 4 && (isHardOrExpert ? (k % 2 == 0 || levelId >= 25) : k == 0)) {
          hiddenLayers[idx].add(1); // Hide second layer too
        }
      }
    }

    return hiddenLayers.any((s) => s.isNotEmpty) ? hiddenLayers : null;
  }

  static LevelData _generateReverseSolvable(
    int levelId,
    int colorCount,
    int bottleCount,
    String difficultyTitle, {
    bool isTallLevel = false,
    bool isTransparentTall = false,
  }) {
    for (var retry = 0; retry < 30; retry++) {
      final rand = Random((levelId.hashCode ^ 87654321) + retry * 9973);

      final palette = List<int>.generate(AppColors.maxStandardColorId, (i) => i + 1)
        ..shuffle(rand);
      final chosenColors = palette.sublist(0, colorCount);
      final List<int>? tallTargets = isTransparentTall
          ? List<int>.filled(3, AppColors.transparentWaterColorId)
          : (isTallLevel
              ? (List<int>.from(chosenColors)..shuffle(rand)).sublist(0, 3)
              : null);

      final bottles = List.generate(
        colorCount,
        (i) => List<int>.filled(4, chosenColors[i], growable: true),
      );
      if (isTransparentTall) {
        for (var k = 0; k < 3; k++) {
          bottles.add(
            List<int>.filled(4, AppColors.transparentWaterColorId, growable: true),
          );
        }
      }
      while (bottles.length < bottleCount) {
        bottles.add(<int>[]);
      }

      final steps = 150 + min(200, levelId * 2);

      for (var s = 0; s < steps; s++) {
        final nonEmpties = <int>[];
        for (var i = 0; i < bottles.length; i++) {
          if (bottles[i].isNotEmpty) nonEmpties.add(i);
        }
        if (nonEmpties.isEmpty) break;

        final from = nonEmpties[rand.nextInt(nonEmpties.length)];
        final targets = <int>[];
        for (var j = 0; j < bottles.length; j++) {
          if (j != from && bottles[j].length < 4) {
            targets.add(j);
          }
        }
        if (targets.isEmpty) continue;

        final to = targets[rand.nextInt(targets.length)];
        bottles[to].add(bottles[from].removeLast());
      }

      // Ensure zero completely empty bottles remain
      for (var i = 0; i < bottles.length; i++) {
        if (bottles[i].isEmpty) {
          for (var j = 0; j < bottles.length; j++) {
            if (bottles[j].length > 2) {
              bottles[i].add(bottles[j].removeLast());
              bottles[i].add(bottles[j].removeLast());
              break;
            }
          }
        }
      }

      bottles.shuffle(rand);

      if (_hasPureOrTripleRun(bottles) && retry < 29) continue;

      final hidden = _generateMysteryLayers(levelId, difficultyTitle, bottles, rand);

      return LevelData(
        id: levelId,
        difficulty: difficultyTitle,
        bottleCount: bottles.length,
        emptyBottles: 0,
        bottles: bottles,
        hiddenLayers: hidden,
        tallBottleTargetColors: tallTargets,
      );
    }

    return LevelData(
      id: levelId,
      difficulty: difficultyTitle,
      bottleCount: bottleCount,
      emptyBottles: 0,
      bottles: const [],
    );
  }

  static String _getDifficultyTitle(int levelId) {
    if (levelId <= 140) return 'Master+';
    if (levelId <= 200) return 'Grandmaster';
    if (levelId <= 400) return 'Aqua Legend';

    final cyclePos = (levelId - 1) % 12;
    switch (cyclePos) {
      case 0:
      case 1:
      case 2:
        return 'Easy';
      case 3:
      case 4:
      case 11:
        return 'Hard';
      case 5:
        return 'Expert';
      case 6:
      case 7:
      case 8:
      case 9:
      case 10:
      default:
        return 'Medium';
    }
  }
}

