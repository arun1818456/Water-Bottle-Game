import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/utils/haptic_feedback_helper.dart';
import '../models/bottle.dart';
import 'bottle_completion_effects.dart';
import 'bottle_painter.dart';

/// Interactive bottle widget with lift-on-select, pour tilting animations,
/// and game-feel animated cap & sparkle explosion upon single-color completion.
class BottleWidget extends StatefulWidget {
  final Bottle bottle;
  final int index;
  final bool isSelected;
  final bool isHintSource;
  final bool isHintTarget;
  final String skinType;
  final String shapeType;
  final String effectStyle;
  final double
  tiltAngle; // in radians, negative for tilt left, positive for tilt right
  final Offset tiltOffset; // translation offset during pour
  final double drainAmount;
  final double fillAmount;
  final int? fillColor;
  final bool isColorblindMode;
  final bool suppressCompletionCap;
  final VoidCallback onTap;

  /// Visual scale of the bottle on the board. The bottle is still painted in its
  /// native design space, then scaled, so painter geometry stays untouched.
  static const double displayScale = 0.9;
  static const double designWidth = 58.0;
  static const double designHeight = 150.0;
  static const double displayWidth = designWidth * displayScale;
  static const double displayHeight = designHeight * displayScale;

  /// Tall multicolor collector bottle design space (spans ~3 rows beside the grid)
  static const double tallDesignWidth = 82.0;
  static const double tallDesignHeight = 468.0;

  static double designWidthFor(Bottle bottle) =>
      bottle.isTallMulticolor ? tallDesignWidth : designWidth;

  static double designHeightFor(Bottle bottle) =>
      bottle.isTallMulticolor ? tallDesignHeight : designHeight;

  static double displayWidthFor(Bottle bottle) =>
      designWidthFor(bottle) * displayScale;

  static double displayHeightFor(Bottle bottle) =>
      designHeightFor(bottle) * displayScale;

  static double bodyTopFor(Bottle bottle) => bottle.isTallMulticolor
      ? 34.0
      : (designHeight * 0.12 + designHeight * 0.06);

  const BottleWidget({
    super.key,
    required this.bottle,
    required this.index,
    required this.isSelected,
    required this.onTap,
    this.isHintSource = false,
    this.isHintTarget = false,
    this.skinType = 'glass',
    this.shapeType = 'classic',
    this.effectStyle = 'classic',
    this.tiltAngle = 0.0,
    this.tiltOffset = Offset.zero,
    this.drainAmount = 0.0,
    this.fillAmount = 0.0,
    this.fillColor,
    this.isColorblindMode = false,
    this.suppressCompletionCap = false,
  });

  @override
  State<BottleWidget> createState() => _BottleWidgetState();
}

class _BottleWidgetState extends State<BottleWidget>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _waveController;
  late final AnimationController _elevationController;
  late final AnimationController _capController;
  late final AnimationController _sparkleBurstController;
  late final AnimationController _ambientSparkleController;

  List<BottleSparkleParticle> _burstParticles = [];
  bool _isCurrentlyCompleted = false;
  bool _isAppInForeground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _elevationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      animationBehavior: AnimationBehavior.preserve,
    );

    _capController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
      animationBehavior: AnimationBehavior.preserve,
    );

    _sparkleBurstController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    _ambientSparkleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );

    if (widget.isSelected) {
      _elevationController.value = 1.0;
    }

    _isCurrentlyCompleted = !widget.suppressCompletionCap &&
        widget.bottle.isCompleted &&
        widget.bottle.isNotEmpty;
    final bottleDesignSize = Size(
      BottleWidget.designWidthFor(widget.bottle),
      BottleWidget.designHeightFor(widget.bottle),
    );
    if (_isCurrentlyCompleted) {
      _capController.value = 1.0;
      _burstParticles = BottleSparklesHelper.generateBurstParticles(
        widget.bottle.topColor,
        bottleDesignSize,
        effectStyle: widget.effectStyle,
      );
      if (!Get.testMode) {
        _ambientSparkleController.repeat();
      }
    } else if ((widget.bottle.isNotEmpty || widget.bottle.isTallMulticolor) &&
        !Get.testMode) {
      _waveController.repeat();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _isAppInForeground = true;
      if (!Get.testMode) {
        if (_isCurrentlyCompleted && !_ambientSparkleController.isAnimating) {
          _ambientSparkleController.repeat();
        }
        final needsWave =
            (widget.bottle.isNotEmpty || widget.bottle.isTallMulticolor) &&
                !_isCurrentlyCompleted;
        if (needsWave && !_waveController.isAnimating) {
          _waveController.repeat();
        }
      }
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _isAppInForeground = false;
      if (_waveController.isAnimating) {
        _waveController.stop(canceled: false);
      }
      if (_ambientSparkleController.isAnimating) {
        _ambientSparkleController.stop(canceled: false);
      }
    }
  }

  @override
  void didUpdateWidget(covariant BottleWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Selection elevation animation
    if (widget.isSelected != oldWidget.isSelected) {
      if (widget.isSelected) {
        _elevationController.forward();
      } else {
        _elevationController.reverse();
      }
    }

    // Bottle completion detection (suppressed when a tall bottle still needs this color)
    final isNowCompleted = !widget.suppressCompletionCap &&
        widget.bottle.isCompleted &&
        widget.bottle.isNotEmpty;

    if (!_isCurrentlyCompleted && isNowCompleted) {
      _isCurrentlyCompleted = true;
      // Bottle just completed: Trigger burst sparkles, drop cap, and haptic impact
      _burstParticles = BottleSparklesHelper.generateBurstParticles(
        widget.bottle.topColor,
        Size(
          BottleWidget.designWidthFor(widget.bottle),
          BottleWidget.designHeightFor(widget.bottle),
        ),
        effectStyle: widget.effectStyle,
      );
      _sparkleBurstController.forward(from: 0.0);
      _capController.forward(from: 0.0);
      if (!Get.testMode && _isAppInForeground) {
        _ambientSparkleController.repeat();
      }
      if (_waveController.isAnimating) {
        _waveController.stop();
      }
      HapticFeedbackHelper.mediumImpact();
    } else if (_isCurrentlyCompleted && !isNowCompleted) {
      _isCurrentlyCompleted = false;
      // Reverted (e.g. Undo or Restart): Retract cap and clear sparkles
      _capController.reset();
      _sparkleBurstController.reset();
      _ambientSparkleController.stop();
      _ambientSparkleController.reset();
    }

    // Manage wave animation lifecycle based on content
    final needsWave =
        (widget.bottle.isNotEmpty || widget.bottle.isTallMulticolor) &&
            !_isCurrentlyCompleted;
    if (needsWave &&
        !_waveController.isAnimating &&
        !Get.testMode &&
        _isAppInForeground) {
      _waveController.repeat();
    } else if (!needsWave && _waveController.isAnimating) {
      _waveController.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _waveController.dispose();
    _elevationController.dispose();
    _capController.dispose();
    _sparkleBurstController.dispose();
    _ambientSparkleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _waveController,
          _elevationController,
          _capController,
          _sparkleBurstController,
          _ambientSparkleController,
        ]),
        builder: (context, child) {
          // Elevation translation: lifts bottle up by 24px when selected
          final elevationOffset =
              -24.0 *
              BottleWidget.displayScale *
              Curves.easeOutBack.transform(_elevationController.value);

          // Subtle squash impact when cap slams down
          double bottleScaleY = 1.0;
          double bottleScaleX = 1.0;
          final capVal = _capController.value;
          if (_capController.isAnimating && capVal > 0.65 && capVal < 0.95) {
            final t = (capVal - 0.65) / 0.3;
            final impactCurve = sin(t * pi);
            bottleScaleY = 1.0 - 0.04 * impactCurve;
            bottleScaleX = 1.0 + 0.03 * impactCurve;
          }

          final curvedCapVal = Curves.easeOutBack.transform(capVal);

          return Transform.translate(
            offset: Offset(
              widget.tiltOffset.dx,
              widget.tiltOffset.dy + elevationOffset,
            ),
            child: Transform.rotate(
              angle: widget.tiltAngle,
              alignment: Alignment.topCenter,
              child: Transform.scale(
                scaleX: bottleScaleX,
                scaleY: bottleScaleY,
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  width: BottleWidget.displayWidthFor(widget.bottle),
                  height: BottleWidget.displayHeightFor(widget.bottle),
                  child: FittedBox(
                    fit: BoxFit.fill,
                    child: RepaintBoundary(
                      child: SizedBox(
                        width: BottleWidget.designWidthFor(widget.bottle),
                        height: BottleWidget.designHeightFor(widget.bottle),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // 1. Core Bottle & Liquid Canvas
                            Positioned.fill(
                              child: CustomPaint(
                                painter: BottlePainter(
                                  bottle: widget.bottle,
                                  skinType: widget.skinType,
                                  shapeType: widget.shapeType,
                                  isSelected: widget.isSelected,
                                  isHintSource: widget.isHintSource,
                                  isHintTarget: widget.isHintTarget,
                                  wavePhase: _waveController.value * 2 * pi,
                                  tiltAngle: widget.tiltAngle,
                                  drainAmount: widget.drainAmount,
                                  fillAmount: widget.fillAmount,
                                  fillColor: widget.fillColor,
                                  isColorblindMode: widget.isColorblindMode,
                                ),
                              ),
                            ),

                            // 2. Animated Cap & Sparkle Burst Effects Overlay
                            Positioned.fill(
                              child: CustomPaint(
                                painter: BottleCompletionPainter(
                                  skinType: widget.skinType,
                                  shapeType: widget.shapeType,
                                  isTallMulticolor: widget.bottle.isTallMulticolor,
                                  effectStyle: widget.effectStyle,
                                  capProgress: curvedCapVal,
                                  burstProgress: _sparkleBurstController.value,
                                  ambientPhase:
                                      _ambientSparkleController.value * 2 * pi,
                                  burstParticles: _burstParticles,
                                  liquidColorId: widget.bottle.topColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
