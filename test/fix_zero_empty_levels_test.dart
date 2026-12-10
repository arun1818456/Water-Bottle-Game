import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_bottle_ais/features/game/logic/procedural_level_generator.dart';
import 'package:water_bottle_ais/features/game/logic/water_sort_solver.dart';
import 'package:water_bottle_ais/features/game/models/bottle.dart';

void main() {
  test('Verify levels 180, 246, 366 exist with emptyBottles: 0 and valid playable state', () {
    for (final levelId in [180, 246, 366]) {
      final padded = levelId.toString().padLeft(3, '0');
      final file = File('assets/levels/level_$padded.json');
      expect(file.existsSync(), isTrue, reason: 'Missing level_$padded.json');

      final jsonMap = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final levelData = LevelData.fromJson(jsonMap);

      expect(levelData.id, equals(levelId));
      expect(levelData.emptyBottles, equals(0));
      expect(levelData.bottles.every((b) => b.isNotEmpty), isTrue);

      final bottles = levelData.bottles.map((b) => Bottle(layers: List<int>.from(b))).toList();
      expect(WaterSortSolver.hasAnyValidMove(bottles), isTrue);
    }
  });
}
