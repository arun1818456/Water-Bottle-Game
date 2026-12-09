import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_images.dart';
import '../../core/services/audio_service.dart';
import '../../core/utils/number_formatter.dart';
import '../../core/widgets/app_screen_background.dart';
import '../../core/widgets/free_coins_dialog.dart';
import '../../core/widgets/pressable_scale.dart';
import '../game/models/bottle.dart';
import '../game/widgets/bottle_painter.dart';
import '../game/widgets/candy_land_scene_backdrop.dart';
import '../game/widgets/cozy_studio_scene_backdrop.dart';
import '../game/widgets/ice_ocean_scene_backdrop.dart';
import '../game/widgets/sakura_night_scene_backdrop.dart';
import '../game/widgets/underwater_scene_backdrop.dart';
import '../game/widgets/waterfall_valley_scene_backdrop.dart';
import 'shop_controller.dart';

/// Clean, organized Cosmetic & Booster Shop View.
///
/// Items in cosmetic tabs are grouped into "Your Collection" (equipped & unlocked)
/// and "Unlock More" (sorted by price) inside a structured 2-column grid so
/// players can scan, compare, and equip items effortlessly.
class ShopView extends StatefulWidget {
  const ShopView({super.key});

  @override
  State<ShopView> createState() => _ShopViewState();
}

class _ShopViewState extends State<ShopView> {
  late final ShopController controller;
  bool _isPopping = false;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<ShopController>()
        ? Get.find<ShopController>()
        : Get.put(ShopController(), permanent: true);
  }

  void _handleBackPressed() {
    if (_isPopping || !mounted) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    _isPopping = true;
    AudioService.to.playButtonClick();
    if (Get.isSnackbarOpen) {
      Get.closeAllSnackbars();
    }
    Navigator.of(context).maybePop().then((didPop) {
      if (!didPop && mounted) {
        _isPopping = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AppScreenBackground()),
          SafeArea(
            child: Obx(() {
              final coins = controller.storage.coins.value;
              final selectedTab = controller.selectedTab.value;
              final equippedBottle = controller.storage.equippedBottleSkin.value;
              final equippedShape = controller.storage.equippedBottleShape.value;
              final equippedBg = controller.storage.equippedBackground.value;
              final equippedEffect = controller.storage.equippedEffectStyle.value;
              final unlockedBottles =
                  controller.storage.unlockedBottleSkins.toList();
              final unlockedShapes =
                  controller.storage.unlockedBottleShapes.toList();
              final unlockedBgs =
                  controller.storage.unlockedBackgrounds.toList();
              final unlockedEffects =
                  controller.storage.unlockedEffectStyles.toList();
              final hintPackCount = controller.storage.hintPackCount.value;
              final bottlePackCount =
                  controller.storage.extraBottlePackCount.value;
              final revealPackCount = controller.storage.revealPackCount.value;

              return Column(
                children: [
                  _buildTopBar(coins),
                  _buildTabSwitcher(controller, selectedTab),
                  const SizedBox(height: 4),
                  Expanded(
                    child: switch (selectedTab) {
                      0 => _buildBottleSkinsTab(
                          controller,
                          coins: coins,
                          equippedBottle: equippedBottle,
                          equippedShape: equippedShape,
                          unlockedBottles: unlockedBottles,
                        ),
                      1 => _buildBottleShapesTab(
                          controller,
                          coins: coins,
                          equippedShape: equippedShape,
                          equippedBottle: equippedBottle,
                          unlockedShapes: unlockedShapes,
                        ),
                      2 => _buildBackgroundsTab(
                          controller,
                          coins: coins,
                          equippedBg: equippedBg,
                          unlockedBgs: unlockedBgs,
                        ),
                      3 => _buildBoostersTab(
                          controller,
                          coins: coins,
                          hintPackCount: hintPackCount,
                          bottlePackCount: bottlePackCount,
                          revealPackCount: revealPackCount,
                        ),
                      _ => _buildEffectsTab(
                          controller,
                          coins: coins,
                          equippedEffect: equippedEffect,
                          unlockedEffects: unlockedEffects,
                        ),
                    },
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  /// Clean Top Bar with Back Button, Title, and Coin Balance Pill
  Widget _buildTopBar(int coins) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Row(
        children: [
          PressableScale(
            onTap: _handleBackPressed,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF0E2647).withValues(alpha: 0.85),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.16),
                  width: 1.2,
                ),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 17,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: const Text(
                  'COSMETIC SHOP',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.8,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          PressableScale(
            onTap: () {
              AudioService.to.playButtonClick();
              Get.dialog(const FreeCoinsDialog());
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF0E2647).withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.5),
                  width: 1.2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.monetization_on_rounded,
                    color: Color(0xFFFFD700),
                    size: 17,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    coins.formatCompact,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    width: 17,
                    height: 17,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF1E88E5),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Calm, unified 4-tab bar where only the active category is highlighted.
  Widget _buildTabSwitcher(ShopController controller, int selectedTab) {
    Widget buildTabChip({
      required int index,
      required IconData icon,
      required String label,
      required Color accent,
    }) {
      final isSelected = selectedTab == index;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => controller.selectTab(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              color: isSelected
                  ? accent.withValues(alpha: 0.18)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? accent.withValues(alpha: 0.8)
                    : Colors.transparent,
                width: 1.2,
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 15,
                    color: isSelected ? accent : Colors.white54,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected ? Colors.white : Colors.white60,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFF07162B).withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.10),
            width: 1.0,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                buildTabChip(
                  index: 0,
                  icon: Icons.liquor_rounded,
                  label: 'Bottle Skins',
                  accent: AppColors.primaryCyan,
                ),
                const SizedBox(width: 4),
                buildTabChip(
                  index: 1,
                  icon: Icons.science_rounded,
                  label: 'Bottle Shapes',
                  accent: const Color(0xFF4DD0E1),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                buildTabChip(
                  index: 2,
                  icon: Icons.wallpaper_rounded,
                  label: 'Themes & BG',
                  accent: const Color(0xFF9C7BFF),
                ),
                const SizedBox(width: 4),
                buildTabChip(
                  index: 3,
                  icon: Icons.inventory_2_rounded,
                  label: 'Boosters',
                  accent: const Color(0xFFFFB300),
                ),
                const SizedBox(width: 4),
                buildTabChip(
                  index: 4,
                  icon: Icons.auto_awesome_rounded,
                  label: 'Effects',
                  accent: AppColors.accentNeonGreen,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Active status banner at the top of cosmetic tabs
  Widget _buildActiveSummaryBanner({
    required String categoryLabel,
    required String activeTitle,
    required int unlockedCount,
    required int totalCount,
    required Color accentColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1F3B).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.35),
          width: 1.1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accentColor,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                '$categoryLabel: $activeTitle',
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$unlockedCount / $totalCount Owned',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white70,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, int count) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4, left: 2, right: 2),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxLabelWidth =
              (constraints.maxWidth - 24).clamp(0.0, double.infinity);
          return Row(
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxLabelWidth),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '($count)',
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.09),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Renders a list of items in clean 2-column rows that never overflow on small screens.
  List<Widget> _buildTwoColumnRows(List<Widget> cards) {
    final rows = <Widget>[];
    for (var i = 0; i < cards.length; i += 2) {
      final hasSecond = i + 1 < cards.length;
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cards[i]),
                const SizedBox(width: 12),
                Expanded(
                  child: hasSecond ? cards[i + 1] : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return rows;
  }

  /// Tab 0: Bottle Skins
  Widget _buildBottleSkinsTab(
    ShopController controller, {
    required int coins,
    required String equippedBottle,
    required String equippedShape,
    required List<String> unlockedBottles,
  }) {
    final sampleBottle = Bottle(layers: [1, 2, 4, 3]);
    final allSkins = BottleSkinType.values;
    final activeSkin = allSkins.firstWhere(
      (s) => s.name == equippedBottle,
      orElse: () => BottleSkinType.glass,
    );

    final owned = allSkins
        .where((s) => unlockedBottles.contains(s.name))
        .toList()
      ..sort((a, b) {
        if (a.name == equippedBottle) return -1;
        if (b.name == equippedBottle) return 1;
        return a.price.compareTo(b.price);
      });

    final locked = allSkins
        .where((s) => !unlockedBottles.contains(s.name))
        .toList()
      ..sort((a, b) => a.price.compareTo(b.price));

    Widget buildSkinCard(BottleSkinType skin) {
      final isUnlocked = unlockedBottles.contains(skin.name);
      final isEquipped = equippedBottle == skin.name;

      return _CosmeticGridCard(
        title: skin.title,
        description: skin.description,
        price: skin.price,
        coins: coins,
        isUnlocked: isUnlocked,
        isEquipped: isEquipped,
        accentColor: AppColors.primaryCyan,
        onTap: () => controller.onBottleAction(skin),
        preview: Container(
          height: 102,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.24),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isEquipped
                  ? AppColors.primaryCyan.withValues(alpha: 0.45)
                  : Colors.white.withValues(alpha: 0.08),
            ),
          ),
          child: Center(
            child: SizedBox(
              width: 40,
              height: 86,
              child: CustomPaint(
                painter: BottlePainter(
                  bottle: sampleBottle,
                  skinType: skin.name,
                  shapeType: equippedShape,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
      physics: const BouncingScrollPhysics(),
      children: [
        _buildActiveSummaryBanner(
          categoryLabel: 'Equipped Skin',
          activeTitle: activeSkin.title,
          unlockedCount: owned.length,
          totalCount: allSkins.length,
          accentColor: AppColors.primaryCyan,
        ),
        _buildSectionHeader('YOUR COLLECTION', owned.length),
        ..._buildTwoColumnRows(owned.map(buildSkinCard).toList()),
        if (locked.isNotEmpty) ...[
          const SizedBox(height: 6),
          _buildSectionHeader('UNLOCK MORE', locked.length),
          ..._buildTwoColumnRows(locked.map(buildSkinCard).toList()),
        ],
      ],
    );
  }

  /// Tab 1: Bottle Shapes
  Widget _buildBottleShapesTab(
    ShopController controller, {
    required int coins,
    required String equippedShape,
    required String equippedBottle,
    required List<String> unlockedShapes,
  }) {
    final sampleBottle = Bottle(layers: [1, 2, 4, 3]);
    final allShapes = BottleShapeType.values;
    final activeShape = allShapes.firstWhere(
      (s) => s.name == equippedShape,
      orElse: () => BottleShapeType.classic,
    );

    final owned = allShapes
        .where((s) => unlockedShapes.contains(s.name))
        .toList()
      ..sort((a, b) {
        if (a.name == equippedShape) return -1;
        if (b.name == equippedShape) return 1;
        return a.price.compareTo(b.price);
      });

    final locked = allShapes
        .where((s) => !unlockedShapes.contains(s.name))
        .toList()
      ..sort((a, b) => a.price.compareTo(b.price));

    Widget buildShapeCard(BottleShapeType shape) {
      final isUnlocked = unlockedShapes.contains(shape.name);
      final isEquipped = equippedShape == shape.name;

      return _CosmeticGridCard(
        title: shape.title,
        description: shape.description,
        price: shape.price,
        coins: coins,
        isUnlocked: isUnlocked,
        isEquipped: isEquipped,
        accentColor: const Color(0xFF4DD0E1),
        onTap: () => controller.onBottleShapeAction(shape),
        preview: Container(
          height: 102,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.24),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isEquipped
                  ? const Color(0xFF4DD0E1).withValues(alpha: 0.45)
                  : Colors.white.withValues(alpha: 0.08),
            ),
          ),
          child: Center(
            child: SizedBox(
              width: 40,
              height: 86,
              child: CustomPaint(
                painter: BottlePainter(
                  bottle: sampleBottle,
                  skinType: equippedBottle,
                  shapeType: shape.name,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
      physics: const BouncingScrollPhysics(),
      children: [
        _buildActiveSummaryBanner(
          categoryLabel: 'Equipped Shape',
          activeTitle: activeShape.title,
          unlockedCount: owned.length,
          totalCount: allShapes.length,
          accentColor: const Color(0xFF4DD0E1),
        ),
        _buildSectionHeader('YOUR COLLECTION', owned.length),
        ..._buildTwoColumnRows(owned.map(buildShapeCard).toList()),
        if (locked.isNotEmpty) ...[
          const SizedBox(height: 6),
          _buildSectionHeader('UNLOCK MORE', locked.length),
          ..._buildTwoColumnRows(locked.map(buildShapeCard).toList()),
        ],
      ],
    );
  }

  /// Tab 1: Background Themes
  Widget _buildBackgroundsTab(
    ShopController controller, {
    required int coins,
    required String equippedBg,
    required List<String> unlockedBgs,
  }) {
    final allBgs = BackgroundThemeType.values;
    final activeBg = allBgs.firstWhere(
      (b) => b.name == equippedBg,
      orElse: () => BackgroundThemeType.classic,
    );

    final owned = allBgs
        .where((b) => unlockedBgs.contains(b.name))
        .toList()
      ..sort((a, b) {
        if (a.name == equippedBg) return -1;
        if (b.name == equippedBg) return 1;
        return a.price.compareTo(b.price);
      });

    final locked = allBgs
        .where((b) => !unlockedBgs.contains(b.name))
        .toList()
      ..sort((a, b) => a.price.compareTo(b.price));

    Widget buildBgCard(BackgroundThemeType bg) {
      final isUnlocked = unlockedBgs.contains(bg.name);
      final isEquipped = equippedBg == bg.name;

      return _CosmeticGridCard(
        title: bg.title,
        description: bg.description,
        price: bg.price,
        coins: coins,
        isUnlocked: isUnlocked,
        isEquipped: isEquipped,
        accentColor: const Color(0xFF9C7BFF),
        onTap: () => controller.onBackgroundAction(bg),
        preview: Container(
          height: 96,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: _getThemePreviewGradient(bg),
            border: Border.all(
              color: isEquipped
                  ? const Color(0xFF9C7BFF)
                  : Colors.white.withValues(alpha: 0.16),
              width: 1.2,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12.8),
            child: switch (bg) {
              BackgroundThemeType.coralReef => _ThemePreviewMedia(
                  assetPath: AppImages.coralReefPreview,
                  fallbackPaint: UnderwaterSceneBackdrop.paintPreviewSnapshot,
                ),
              BackgroundThemeType.iceOcean => _ThemePreviewMedia(
                  assetPath: AppImages.iceOceanPreview,
                  fallbackPaint: IceOceanSceneBackdrop.paintPreviewSnapshot,
                ),
              BackgroundThemeType.cozyStudio => RepaintBoundary(
                  child: CustomPaint(
                    painter: _ThemeSnapshotPainter(
                      CozyStudioSceneBackdrop.paintPreviewSnapshot,
                    ),
                    size: const Size(double.infinity, 96),
                  ),
                ),
              BackgroundThemeType.waterfallValley => RepaintBoundary(
                  child: CustomPaint(
                    painter: _ThemeSnapshotPainter(
                      WaterfallValleySceneBackdrop.paintPreviewSnapshot,
                    ),
                    size: const Size(double.infinity, 96),
                  ),
                ),
              BackgroundThemeType.candyLand => RepaintBoundary(
                  child: CustomPaint(
                    painter: _ThemeSnapshotPainter(
                      CandyLandSceneBackdrop.paintPreviewSnapshot,
                    ),
                    size: const Size(double.infinity, 96),
                  ),
                ),
              BackgroundThemeType.sakuraNight => RepaintBoundary(
                  child: CustomPaint(
                    painter: _ThemeSnapshotPainter(
                      SakuraNightSceneBackdrop.paintPreviewSnapshot,
                    ),
                    size: const Size(double.infinity, 96),
                  ),
                ),
              BackgroundThemeType.classic => Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(
                      child: Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              const Color(0xFF00E5FF).withValues(alpha: 0.24),
                              const Color(0xFF00E5FF).withValues(alpha: 0.06),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Center(
                      child: Icon(
                        Icons.water_drop_rounded,
                        color: Color(0xFF80E5FF),
                        size: 28,
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 10,
                      height: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFF051122).withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: const Color(0xFF00E5FF).withValues(alpha: 0.28),
                            width: 0.8,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            },
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
      physics: const BouncingScrollPhysics(),
      children: [
        _buildActiveSummaryBanner(
          categoryLabel: 'Active Theme',
          activeTitle: activeBg.title,
          unlockedCount: owned.length,
          totalCount: allBgs.length,
          accentColor: const Color(0xFF9C7BFF),
        ),
        _buildSectionHeader('YOUR COLLECTION', owned.length),
        ..._buildTwoColumnRows(owned.map(buildBgCard).toList()),
        if (locked.isNotEmpty) ...[
          const SizedBox(height: 6),
          _buildSectionHeader('UNLOCK MORE', locked.length),
          ..._buildTwoColumnRows(locked.map(buildBgCard).toList()),
        ],
      ],
    );
  }

  LinearGradient _getThemePreviewGradient(BackgroundThemeType bg) {
    switch (bg) {
      case BackgroundThemeType.coralReef:
        return const LinearGradient(
          colors: [Color(0xFF2CC5F2), Color(0xFF10609B), Color(0xFF072D52)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        );
      case BackgroundThemeType.iceOcean:
        return const LinearGradient(
          colors: [Color(0xFF9DF6FF), Color(0xFF237AC4), Color(0xFF071D44)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        );
      case BackgroundThemeType.cozyStudio:
        return const LinearGradient(
          colors: [Color(0xFF479DE8), Color(0xFF7FCCFA), Color(0xFFC87424)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        );
      case BackgroundThemeType.waterfallValley:
        return const LinearGradient(
          colors: [Color(0xFF1F9CF2), Color(0xFF63D0FF), Color(0xFF3FA829)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        );
      case BackgroundThemeType.candyLand:
        return const LinearGradient(
          colors: [Color(0xFFFF79C6), Color(0xFFFFB7E4), Color(0xFFFF5CA8)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        );
      case BackgroundThemeType.sakuraNight:
        return const LinearGradient(
          colors: [Color(0xFF0A1042), Color(0xFF2D3388), Color(0xFF1A255E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        );
      case BackgroundThemeType.classic:
        return const LinearGradient(
          colors: [Color(0xFF0B264A), Color(0xFF081B34), Color(0xFF050E1B)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        );
    }
  }

  /// Tab 2: Booster Packs & Inventory
  Widget _buildBoostersTab(
    ShopController controller, {
    required int coins,
    required int hintPackCount,
    required int bottlePackCount,
    required int revealPackCount,
  }) {
    final packs = BoosterPackType.values;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
      physics: const BouncingScrollPhysics(),
      children: [
        _buildSectionHeader('YOUR BOOSTER BAG', 3),
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF0A1F3B).withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFFFB300).withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              _buildBagStatTile(
                icon: Icons.lightbulb_outline_rounded,
                color: const Color(0xFF00E676),
                label: 'Hints',
                count: hintPackCount,
              ),
              _buildBagDivider(),
              _buildBagStatTile(
                icon: Icons.add_circle_outline_rounded,
                color: const Color(0xFF00E5FF),
                label: '+Bottles',
                count: bottlePackCount,
              ),
              _buildBagDivider(),
              _buildBagStatTile(
                icon: Icons.auto_awesome_rounded,
                color: const Color(0xFFFFD54F),
                label: 'Reveals',
                count: revealPackCount,
              ),
            ],
          ),
        ),
        _buildSectionHeader('BOOSTER PACKS', packs.length),
        for (final pack in packs)
          _buildBoosterPackCard(
            controller,
            pack,
            coins: coins,
            ownedCount: switch (pack.category) {
              BoosterCategory.hint => hintPackCount,
              BoosterCategory.extraBottle => bottlePackCount,
              BoosterCategory.revealHidden => revealPackCount,
              BoosterCategory.bundle => null,
            },
          ),
      ],
    );
  }

  Widget _buildBagDivider() {
    return Container(
      width: 1,
      height: 36,
      color: Colors.white.withValues(alpha: 0.1),
    );
  }

  Widget _buildBagStatTile({
    required IconData icon,
    required Color color,
    required String label,
    required int count,
  }) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 17),
              const SizedBox(width: 4),
              Text(
                '$count',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBoosterPackCard(
    ShopController controller,
    BoosterPackType pack, {
    required int coins,
    required int? ownedCount,
  }) {
    final (IconData icon, Color accent) = switch (pack.category) {
      BoosterCategory.hint => (
          Icons.lightbulb_outline_rounded,
          const Color(0xFF00E676),
        ),
      BoosterCategory.extraBottle => (
          Icons.add_circle_outline_rounded,
          const Color(0xFF00E5FF),
        ),
      BoosterCategory.revealHidden => (
          Icons.auto_awesome_rounded,
          const Color(0xFFFFD54F),
        ),
      BoosterCategory.bundle => (
          Icons.card_giftcard_rounded,
          const Color(0xFFFF7043),
        ),
    };
    final canAfford = coins >= pack.price;
    final isBundle = pack.category == BoosterCategory.bundle;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1F3B).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isBundle
              ? accent.withValues(alpha: 0.65)
              : Colors.white.withValues(alpha: 0.12),
          width: isBundle ? 1.5 : 1.1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 60,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: accent.withValues(alpha: 0.45),
                width: 1.2,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: accent, size: 24),
                const SizedBox(height: 2),
                Text(
                  isBundle ? 'ALL' : 'x${pack.quantity}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          pack.title,
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    if (isBundle) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'BEST',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  pack.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    height: 1.25,
                  ),
                ),
                if (ownedCount != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    'In Bag: $ownedCount',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white60,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          PressableScale(
            onTap: () => controller.onBoosterPackAction(pack),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: canAfford
                      ? const [Color(0xFFFFB300), Color(0xFFE65100)]
                      : [
                          Colors.white.withValues(alpha: 0.10),
                          Colors.white.withValues(alpha: 0.06),
                        ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: canAfford
                      ? const Color(0xFFFFE082)
                      : Colors.white.withValues(alpha: 0.16),
                  width: 1.0,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.monetization_on_rounded,
                    color: canAfford ? Colors.white : const Color(0xFFFFD700),
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    pack.price.formatCompact,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: canAfford ? Colors.white : Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Tab 3: Pour & Completion Effects
  Widget _buildEffectsTab(
    ShopController controller, {
    required int coins,
    required String equippedEffect,
    required List<String> unlockedEffects,
  }) {
    final allEffects = EffectStyleType.values;
    final activeEffect = allEffects.firstWhere(
      (e) => e.name == equippedEffect,
      orElse: () => EffectStyleType.classic,
    );

    final owned = allEffects
        .where((e) => unlockedEffects.contains(e.name))
        .toList()
      ..sort((a, b) {
        if (a.name == equippedEffect) return -1;
        if (b.name == equippedEffect) return 1;
        return a.price.compareTo(b.price);
      });

    final locked = allEffects
        .where((e) => !unlockedEffects.contains(e.name))
        .toList()
      ..sort((a, b) => a.price.compareTo(b.price));

    Widget buildEffectCard(EffectStyleType effect) {
      final isUnlocked = unlockedEffects.contains(effect.name);
      final isEquipped = equippedEffect == effect.name;
      final List<Color> previewColors = switch (effect) {
        EffectStyleType.prism => const [
            Color(0xFFFF5252),
            Color(0xFFFFEE58),
            Color(0xFF40C4FF),
            Color(0xFFE040FB),
          ],
        EffectStyleType.golden => const [
            Color(0xFFFFF59D),
            Color(0xFFFFD700),
            Color(0xFFFF8F00),
          ],
        EffectStyleType.plasma => const [
            Color(0xFF00FFCC),
            Color(0xFF00E5FF),
            Color(0xFF7C4DFF),
          ],
        EffectStyleType.confetti => const [
            Color(0xFFFF4081),
            Color(0xFFFFD740),
            Color(0xFF00E676),
            Color(0xFF00E5FF),
          ],
        EffectStyleType.classic => const [
            Color(0xFF80E5FF),
            Color(0xFF00B0FF),
          ],
      };

      return _CosmeticGridCard(
        title: effect.title,
        description: effect.description,
        price: effect.price,
        coins: coins,
        isUnlocked: isUnlocked,
        isEquipped: isEquipped,
        accentColor: AppColors.accentNeonGreen,
        onTap: () => controller.onEffectStyleAction(effect),
        preview: Container(
          height: 82,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              colors: previewColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: isEquipped
                  ? AppColors.accentNeonGreen
                  : Colors.white.withValues(alpha: 0.18),
              width: 1.2,
            ),
          ),
          child: const Center(
            child: Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
      physics: const BouncingScrollPhysics(),
      children: [
        _buildActiveSummaryBanner(
          categoryLabel: 'Active Effect',
          activeTitle: activeEffect.title,
          unlockedCount: owned.length,
          totalCount: allEffects.length,
          accentColor: AppColors.accentNeonGreen,
        ),
        _buildSectionHeader('YOUR COLLECTION', owned.length),
        ..._buildTwoColumnRows(owned.map(buildEffectCard).toList()),
        if (locked.isNotEmpty) ...[
          const SizedBox(height: 6),
          _buildSectionHeader('UNLOCK MORE', locked.length),
          ..._buildTwoColumnRows(locked.map(buildEffectCard).toList()),
        ],
      ],
    );
  }
}

/// Unified clean 2-column grid card for Bottle Skins, Themes, and Effects.
class _CosmeticGridCard extends StatelessWidget {
  final String title;
  final String description;
  final int price;
  final int coins;
  final bool isUnlocked;
  final bool isEquipped;
  final Color accentColor;
  final Widget preview;
  final VoidCallback onTap;

  const _CosmeticGridCard({
    required this.title,
    required this.description,
    required this.price,
    required this.coins,
    required this.isUnlocked,
    required this.isEquipped,
    required this.accentColor,
    required this.preview,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final canAfford = coins >= price;

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: isEquipped
            ? const Color(0xFF0E2B4D).withValues(alpha: 0.95)
            : const Color(0xFF091C36).withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isEquipped
              ? accentColor
              : Colors.white.withValues(alpha: 0.11),
          width: isEquipped ? 1.8 : 1.0,
        ),
        boxShadow: isEquipped
            ? [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.20),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          preview,
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              title,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.textMuted,
              height: 1.25,
            ),
          ),
          const Spacer(),
          const SizedBox(height: 10),
          _buildCardActionButton(canAfford),
        ],
      ),
    );
  }

  Widget _buildCardActionButton(bool canAfford) {
    if (isEquipped) {
      return Container(
        height: 34,
        decoration: BoxDecoration(
          color: const Color(0xFF00E676).withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: const Color(0xFF00E676).withValues(alpha: 0.8),
            width: 1.1,
          ),
        ),
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_rounded, color: Color(0xFF00E676), size: 15),
              SizedBox(width: 4),
              Text(
                'Active',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF00E676),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (isUnlocked) {
      return PressableScale(
        onTap: onTap,
        child: Container(
          height: 34,
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.20),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.75),
              width: 1.1,
            ),
          ),
          child: const Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'EQUIP',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return PressableScale(
      onTap: onTap,
      child: Container(
        height: 34,
        decoration: BoxDecoration(
          gradient: canAfford
              ? const LinearGradient(
                  colors: [Color(0xFFFFB300), Color(0xFFE65100)],
                )
              : null,
          color: canAfford ? null : Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: canAfford
                ? const Color(0xFFFFE082)
                : Colors.white.withValues(alpha: 0.16),
            width: 1.0,
          ),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.monetization_on_rounded,
                  color: canAfford ? Colors.white : const Color(0xFFFFD700),
                  size: 14,
                ),
                const SizedBox(width: 4),
                Text(
                  price.formatCompact,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: canAfford ? Colors.white : Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Renders the bundled PNG theme preview when present in the app's asset bundle
/// and falls back cleanly to painting the exact same scene snapshot if the app
/// was only hot-reloaded after adding new image assets.
class _ThemePreviewMedia extends StatefulWidget {
  final String assetPath;
  final void Function(Canvas canvas, Size size) fallbackPaint;

  const _ThemePreviewMedia({
    required this.assetPath,
    required this.fallbackPaint,
  });

  @override
  State<_ThemePreviewMedia> createState() => _ThemePreviewMediaState();
}

class _ThemePreviewMediaState extends State<_ThemePreviewMedia> {
  static final Map<String, bool> _availabilityCache = {};
  bool _useAsset = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkAssetAvailability();
  }

  @override
  void didUpdateWidget(covariant _ThemePreviewMedia oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assetPath != widget.assetPath) {
      _checkAssetAvailability();
    }
  }

  Future<void> _checkAssetAvailability() async {
    final cached = _availabilityCache[widget.assetPath];
    if (cached != null) {
      if (_useAsset != cached && mounted) {
        setState(() => _useAsset = cached);
      }
      return;
    }

    var available = false;
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(
        DefaultAssetBundle.of(context),
      );
      available = manifest.listAssets().contains(widget.assetPath);
    } catch (_) {
      available = false;
    }

    _availabilityCache[widget.assetPath] = available;
    if (mounted && _useAsset != available) {
      setState(() => _useAsset = available);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_useAsset) {
      return Image.asset(
        widget.assetPath,
        fit: BoxFit.cover,
        width: double.infinity,
        height: 96,
        errorBuilder: (_, _, _) => RepaintBoundary(
          child: CustomPaint(
            painter: _ThemeSnapshotPainter(widget.fallbackPaint),
            size: const Size(double.infinity, 96),
          ),
        ),
      );
    }

    return RepaintBoundary(
      child: CustomPaint(
        painter: _ThemeSnapshotPainter(widget.fallbackPaint),
        size: const Size(double.infinity, 96),
      ),
    );
  }
}

class _ThemeSnapshotPainter extends CustomPainter {
  final void Function(Canvas canvas, Size size) onPaint;

  const _ThemeSnapshotPainter(this.onPaint);

  @override
  void paint(Canvas canvas, Size size) => onPaint(canvas, size);

  @override
  bool shouldRepaint(covariant _ThemeSnapshotPainter oldDelegate) =>
      oldDelegate.onPaint != onPaint;
}
