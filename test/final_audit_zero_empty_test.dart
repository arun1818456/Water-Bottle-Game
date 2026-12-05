import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_bottle_ais/core/constants/app_constants.dart';
import 'package:water_bottle_ais/features/game/logic/procedural_level_generator.dart';
import 'package:water_bottle_ais/features/game/logic/water_sort_solver.dart';
import 'package:water_bottle_ais/features/game/models/bottle.dart';

void main() {
  test('Audit all 600 handcrafted levels (zero empty bottles & color match for 401-600)', () {
    final issues = <String>[];

    for (var i = 1; i <= AppConstants.totalHandcraftedLevels; i++) {
      final padded = i.toString().padLeft(3, '0');
      final file = File('assets/levels/level_$padded.json');
      if (!file.existsSync()) {
        issues.add('Level $i: File assets/levels/level_$padded.json missing');
        continue;
      }

      try {
        final content = file.readAsStringSync();
        final jsonMap = jsonDecode(content) as Map<String, dynamic>;
        final levelData = LevelData.fromJson(jsonMap);

        if (levelData.bottles.length != levelData.bottleCount) {
          issues.add(
            'Level $i: bottleCount (${levelData.bottleCount}) != bottles.length (${levelData.bottles.length})',
          );
        }

        // Strict zero-empty & color-to-bottle checks for all levels > 400 and 180, 246, 366
        if (i > 400 || i == 180 || i == 246 || i == 366) {
          if (levelData.emptyBottles != 0) {
            issues.add('Level $i: emptyBottles is ${levelData.emptyBottles} (expected 0)');
          }
          for (var bIdx = 0; bIdx < levelData.bottles.length; bIdx++) {
            if (levelData.bottles[bIdx].isEmpty) {
              issues.add('Level $i: Bottle $bIdx is empty [] (expected colored layers)');
            }
          }
        }

        // Check bottle capacities and color counts (each color must appear exact 4 times)
        final colorCounts = <int, int>{};
        for (var bIdx = 0; bIdx < levelData.bottles.length; bIdx++) {
          final b = levelData.bottles[bIdx];
          if (b.length > AppConstants.maxBottleCapacity) {
            issues.add('Level $i: Bottle $bIdx exceeds capacity (${b.length})');
          }
          for (final c in b) {
            if (c < 1 || c > 16) {
              issues.add('Level $i: Invalid color ID $c in bottle $bIdx');
            }
            colorCounts[c] = (colorCounts[c] ?? 0) + 1;
          }

          final hidden = levelData.hiddenLayers?[bIdx];
          if (hidden != null && b.isNotEmpty) {
            for (final hIdx in hidden) {
              if (hIdx < 0 || hIdx >= b.length - 1) {
                issues.add('Level $i: Bottle $bIdx has invalid hidden index $hIdx for length ${b.length}');
              }
            }
          }
        }

        for (final entry in colorCounts.entries) {
          if (entry.value != AppConstants.maxBottleCapacity) {
            issues.add('Level $i: Color ${entry.key} appears ${entry.value} times (expected 4)');
          }
        }

        if (i > 400) {
          final expectedColors = levelData.bottleCount - 2;
          if (colorCounts.length != expectedColors) {
            issues.add(
              'Level $i: Distinct colors (${colorCounts.length}) != bottleCount - 2 ($expectedColors)',
            );
          }
        }

        final bottles = List<Bottle>.generate(
          levelData.bottles.length,
          (idx) => Bottle(
            layers: List<int>.from(levelData.bottles[idx]),
            hiddenIndices: levelData.hiddenLayers != null
                ? Set<int>.from(levelData.hiddenLayers![idx])
                : <int>{},
          ),
        );

        if (WaterSortSolver.isSolved(bottles)) {
          issues.add('Level $i: Already solved at start');
        }
        if (!WaterSortSolver.hasAnyValidMove(bottles)) {
          issues.add('Level $i: Deadlocked at start (no valid initial moves)');
        }
        if (i > 400) {
          for (var bIdx = 0; bIdx < bottles.length; bIdx++) {
            if (bottles[bIdx].isPure) {
              issues.add('Level $i: Bottle $bIdx starts already pure (${bottles[bIdx].layers})');
            }
          }
        }
      } catch (e) {
        issues.add('Level $i: Error parsing or auditing - $e');
      }
    }

    expect(issues, isEmpty, reason: 'Found ${issues.length} issues:\n${issues.take(20).join('\n')}');
  });

  test('Audit procedural levels 601-650 for zero empty bottles and valid color distribution', () {
    final issues = <String>[];

    for (var id = 601; id <= 650; id++) {
      final levelData = ProceduralLevelGenerator.generateLevel(id);
      if (levelData.emptyBottles != 0) {
        issues.add('Level $id: emptyBottles is ${levelData.emptyBottles} (expected 0)');
      }
      if (levelData.bottles.length != levelData.bottleCount) {
        issues.add('Level $id: bottleCount mismatch');
      }

      final colorCounts = <int, int>{};
      for (var bIdx = 0; bIdx < levelData.bottles.length; bIdx++) {
        final b = levelData.bottles[bIdx];
        if (b.isEmpty) {
          issues.add('Level $id: Bottle $bIdx is empty []');
        }
        if (b.length > AppConstants.maxBottleCapacity) {
          issues.add('Level $id: Bottle $bIdx exceeds capacity');
        }
        for (final c in b) {
          if (c < 1 || c > 16) {
            issues.add('Level $id: Invalid color ID $c');
          }
          colorCounts[c] = (colorCounts[c] ?? 0) + 1;
        }
      }

      for (final entry in colorCounts.entries) {
        if (entry.value != AppConstants.maxBottleCapacity) {
          issues.add('Level $id: Color ${entry.key} appears ${entry.value} times');
        }
      }

      if (colorCounts.length != levelData.bottleCount - 2) {
        issues.add('Level $id: Distinct colors (${colorCounts.length}) != bottleCount - 2');
      }

      final bottles = levelData.bottles
          .map((b) => Bottle(layers: List<int>.from(b)))
          .toList();
      if (!WaterSortSolver.hasAnyValidMove(bottles)) {
        issues.add('Level $id: No valid initial move');
      }
    }

    expect(issues, isEmpty, reason: 'Found ${issues.length} procedural issues:\n${issues.take(20).join('\n')}');
  });
}
