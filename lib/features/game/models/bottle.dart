import 'dart:math';
import '../../../core/constants/app_constants.dart';

/// Representation of a single bottle with water layers
class Bottle {
  final int capacity;
  final List<int> layers; // Ordered from bottom (index 0) to top (last index)
  final Set<int> hiddenIndices; // Set of layer indices that are blind/hidden until exposed
  final bool isTallMulticolor; // Special tall collector bottle that stacks multiple target colors
  final List<int> targetColors; // Bottom-to-top expected color per 4-layer band

  Bottle({
    this.capacity = AppConstants.maxBottleCapacity,
    List<int>? layers,
    Set<int>? hiddenIndices,
    this.isTallMulticolor = false,
    List<int>? targetColors,
  })  : layers = layers != null ? List<int>.from(layers) : <int>[],
        hiddenIndices = hiddenIndices != null ? Set<int>.from(hiddenIndices) : <int>{},
        targetColors = List<int>.unmodifiable(targetColors ?? const <int>[]);

  bool get isEmpty => layers.isEmpty;
  bool get isNotEmpty => layers.isNotEmpty;
  bool get isFull => layers.length >= capacity;
  int get availableSpace => capacity - layers.length;

  int? get topColor => layers.isNotEmpty ? layers.last : null;

  /// True if all target bands on this tall bottle share the same color (e.g. Crystal Water).
  bool get isUniformTallWater =>
      isTallMulticolor &&
      targetColors.isNotEmpty &&
      targetColors.every((c) => c == targetColors.first);

  /// Next expected color for a tall multicolor collector bottle based on current fill band.
  int? get nextExpectedTargetColor {
    if (!isTallMulticolor || isFull) return null;
    final bandSize = AppConstants.maxBottleCapacity;
    final bandIndex = layers.length ~/ bandSize;
    if (bandIndex < 0 || bandIndex >= targetColors.length) return null;
    return targetColors[bandIndex];
  }

  /// Color IDs still expected by unfilled 4-layer bands of this tall collector bottle.
  Set<int> get pendingTargetColors {
    if (!isTallMulticolor || isFull) return const <int>{};
    final bandSize = AppConstants.maxBottleCapacity;
    final filledBands = layers.length ~/ bandSize;
    final pending = <int>{};
    for (var b = filledBands; b < targetColors.length; b++) {
      pending.add(targetColors[b]);
    }
    return pending;
  }

  /// Returns all colors still needed by any unfilled tall collector bottle on the board.
  static Set<int> tallPendingColorsForBoard(Iterable<Bottle> bottles) {
    final pending = <int>{};
    for (final bottle in bottles) {
      if (bottle.isTallMulticolor && !bottle.isFull) {
        pending.addAll(bottle.pendingTargetColors);
      }
    }
    return pending;
  }

  /// Remaining capacity inside the current 4-layer color band (or contiguous matching bands)
  /// for tall collector bottles.
  int get currentBandRemainingSpace {
    if (!isTallMulticolor) return availableSpace;
    if (isFull) return 0;
    final bandSize = AppConstants.maxBottleCapacity;
    final bandIndex = layers.length ~/ bandSize;
    if (bandIndex < 0 || bandIndex >= targetColors.length) return 0;
    final expected = targetColors[bandIndex];
    var endBand = bandIndex;
    while (endBand + 1 < targetColors.length &&
        targetColors[endBand + 1] == expected) {
      endBand++;
    }
    final contiguousLimit = min(capacity, (endBand + 1) * bandSize);
    return max(0, contiguousLimit - layers.length);
  }

  /// Returns true if layer at [index] is currently hidden/blind.
  /// Top exposed layer is never hidden (it gets revealed automatically).
  bool isLayerHidden(int index) {
    if (index < 0 || index >= layers.length) return false;
    return hiddenIndices.contains(index) && index < layers.length - 1;
  }

  /// Automatically reveals top layer if it was hidden. Returns true if a layer was just revealed.
  bool checkAndRevealTop() {
    if (layers.isEmpty) return false;
    final topIndex = layers.length - 1;
    if (hiddenIndices.contains(topIndex)) {
      hiddenIndices.remove(topIndex);
      return true;
    }
    return false;
  }

  /// Number of contiguous layers of the same color at the top
  int get topColorCount {
    if (isEmpty) return 0;
    final top = layers.last;
    var count = 0;
    for (var i = layers.length - 1; i >= 0; i--) {
      if (layers[i] == top && !isLayerHidden(i)) {
        count++;
      } else {
        break;
      }
    }
    return count;
  }

  /// A bottle is completed if it is empty, full with one pure color,
  /// or (for tall multicolor bottles) full with all target bands.
  bool get isCompleted {
    if (isTallMulticolor) {
      return isFull && hiddenIndices.isEmpty;
    }
    if (isEmpty) return true;
    if (layers.length != capacity) return false;
    if (hiddenIndices.isNotEmpty) return false;
    final firstColor = layers.first;
    return layers.every((c) => c == firstColor);
  }

  /// True if all liquid currently in bottle has the same color and no hidden layers
  bool get isPure {
    if (isTallMulticolor) return false;
    if (isEmpty) return false;
    if (hiddenIndices.isNotEmpty) return false;
    final firstColor = layers.first;
    return layers.every((c) => c == firstColor);
  }

  /// Can we pour from this bottle into [target]?
  bool canPourInto(Bottle target) {
    if (isEmpty || isTallMulticolor) return false;
    if (target.isFull) return false;
    if (target.isTallMulticolor) {
      final expected = target.nextExpectedTargetColor;
      return expected != null && topColor == expected;
    }
    if (target.isEmpty) return true;
    return target.topColor == topColor;
  }

  /// Calculates how many layers will be transferred in a pour to [target]
  int calculatePourAmount(Bottle target) {
    if (!canPourInto(target)) return 0;
    if (target.isTallMulticolor) {
      return min(topColorCount, target.currentBandRemainingSpace);
    }
    return min(topColorCount, target.availableSpace);
  }

  /// Pours matching top liquid from this bottle into [target].
  /// Returns the number of layers poured.
  int pourInto(Bottle target) {
    final amount = calculatePourAmount(target);
    if (amount == 0) return 0;

    for (var i = 0; i < amount; i++) {
      final color = layers.removeLast();
      hiddenIndices.remove(layers.length); // Clear hidden state at old index
      target.layers.add(color);
    }
    checkAndRevealTop();
    target.checkAndRevealTop();
    return amount;
  }

  Bottle clone() {
    return Bottle(
      capacity: capacity,
      layers: List<int>.from(layers),
      hiddenIndices: Set<int>.from(hiddenIndices),
      isTallMulticolor: isTallMulticolor,
      targetColors: targetColors,
    );
  }

  @override
  String toString() =>
      'Bottle(${layers.join(',')}, hidden: ${hiddenIndices.join(',')}${isTallMulticolor ? ', tallTarget: $targetColors' : ''})';
}

