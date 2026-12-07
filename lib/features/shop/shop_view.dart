import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_screen_background.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/audio_service.dart';
import '../../core/utils/number_formatter.dart';
import '../../core/widgets/free_coins_dialog.dart';
import '../game/models/bottle.dart';
import '../game/widgets/bottle_painter.dart';
import 'shop_controller.dart';

/// Modern High-Aesthetic Cosmetic Shop View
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
          // Background Image with dark luxury glass overlay
          const Positioned.fill(child: AppScreenBackground()),

          SafeArea(
            child: Obx(() {
              final coins = controller.storage.coins.value;
              final selectedTab = controller.selectedTab.value;
              final equippedBottle = controller.storage.equippedBottleSkin.value;
              final equippedBg = controller.storage.equippedBackground.value;
              final equippedEffect = controller.storage.equippedEffectStyle.value;
              final unlockedBottles = controller.storage.unlockedBottleSkins.toList();
              final unlockedBgs = controller.storage.unlockedBackgrounds.toList();
              final unlockedEffects = controller.storage.unlockedEffectStyles.toList();
              final hintPackCount = controller.storage.hintPackCount.value;
              final bottlePackCount = controller.storage.extraBottlePackCount.value;
              final revealPackCount = controller.storage.revealPackCount.value;

              return Column(
                children: [
                  // Top Header Bar
                  _buildTopBar(coins),

                  // Modern 4-Tab Switcher
                  _buildTabSwitcher(controller, selectedTab),

                  const SizedBox(height: 8),

                  // Content List
                  Expanded(
                    child: switch (selectedTab) {
                      0 => _buildBottleSkinsList(
                          controller,
                          equippedBottle,
                          unlockedBottles,
                        ),
                      1 => _buildBackgroundsList(
                          controller,
                          equippedBg,
                          unlockedBgs,
                        ),
                      2 => _buildBoostersList(
                          controller,
                          hintPackCount: hintPackCount,
                          bottlePackCount: bottlePackCount,
                          revealPackCount: revealPackCount,
                        ),
                      _ => _buildEffectsList(
                          controller,
                          equippedEffect,
                          unlockedEffects,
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

  /// Top Bar with Glass Back Button, Title, and Coins Counter
  Widget _buildTopBar(int coins) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 18, bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          PressableScale(
            onTap: _handleBackPressed,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFF0E2A52).withValues(alpha: 0.8),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF1E60A8),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00E5FF).withValues(alpha: 0.15),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [
                          Color(0xFF80E5FF),
                          Color(0xFFFFFFFF),
                          Color(0xFFFFD54F),
                        ],
                      ).createShader(bounds),
                      child: const Text(
                        'COSMETIC SHOP',
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.0,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const Text(
                    'Customize your bottles & themes',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              AudioService.to.playButtonClick();
              Get.dialog(const FreeCoinsDialog());
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF14457F), Color(0xFF0B2B54)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.6),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFD700).withValues(alpha: 0.2),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.monetization_on_rounded,
                    color: Color(0xFFFFD700),
                    size: 18,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    coins.formatCompact,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    width: 18,
                    height: 18,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Color(0xFF2196F3), Color(0xFF0752C7)],
                      ),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 14,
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

  /// Modern 4-Tab Switcher (2x2 compact grid so all tabs fit 320px screens cleanly)
  Widget _buildTabSwitcher(ShopController controller, int selectedTab) {
    Widget buildTabChip({
      required int index,
      required IconData icon,
      required String label,
      required List<Color> activeColors,
    }) {
      final isSelected = selectedTab == index;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => controller.selectTab(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
            decoration: BoxDecoration(
              gradient: isSelected ? LinearGradient(colors: activeColors) : null,
              borderRadius: BorderRadius.circular(16),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: activeColors.first.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: isSelected ? Colors.white : Colors.white60,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? Colors.white : Colors.white60,
                      letterSpacing: 0.4,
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
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFF08182E).withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF1B4E8A).withValues(alpha: 0.5),
            width: 1.2,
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
                  activeColors: const [Color(0xFF00E5FF), Color(0xFF0072FF)],
                ),
                const SizedBox(width: 4),
                buildTabChip(
                  index: 1,
                  icon: Icons.wallpaper_rounded,
                  label: 'Themes & BG',
                  activeColors: const [Color(0xFF7C4DFF), Color(0xFF304FFE)],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                buildTabChip(
                  index: 2,
                  icon: Icons.inventory_2_rounded,
                  label: 'Boosters',
                  activeColors: const [Color(0xFFFFB300), Color(0xFFFF6D00)],
                ),
                const SizedBox(width: 4),
                buildTabChip(
                  index: 3,
                  icon: Icons.auto_awesome_rounded,
                  label: 'Effects',
                  activeColors: const [Color(0xFF00E676), Color(0xFF00B0FF)],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Bottle Skins List
  Widget _buildBottleSkinsList(
    ShopController controller,
    String equippedBottle,
    List<String> unlockedBottles,
  ) {
    final skins = BottleSkinType.values;
    final sampleBottle = Bottle(layers: [1, 2, 4, 3]);

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      physics: const BouncingScrollPhysics(),
      itemCount: skins.length,
      itemBuilder: (context, index) {
        final skin = skins[index];
        final isUnlocked = unlockedBottles.contains(skin.name);
        final isEquipped = equippedBottle == skin.name;

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: isEquipped
                ? const LinearGradient(
                    colors: [Color(0xFF123D6E), Color(0xFF0B2446)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : const LinearGradient(
                    colors: [Color(0xFF0C2448), Color(0xFF081932)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isEquipped
                  ? const Color(0xFF00E5FF)
                  : const Color(0xFF1E5696).withValues(alpha: 0.4),
              width: isEquipped ? 2.0 : 1.2,
            ),
            boxShadow: isEquipped
                ? [
                    BoxShadow(
                      color: const Color(0xFF00E5FF).withValues(alpha: 0.25),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Row(
            children: [
              // Live Bottle Preview with ambient glow
              Container(
                width: 60,
                height: 105,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isEquipped
                        ? const Color(0xFF00E5FF).withValues(alpha: 0.4)
                        : Colors.white10,
                  ),
                ),
                child: Center(
                  child: SizedBox(
                    width: 44,
                    height: 92,
                    child: CustomPaint(
                      painter: BottlePainter(
                        bottle: sampleBottle,
                        skinType: skin.name,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 16),

              // Info column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        skin.title,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      skin.description,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (!isUnlocked)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD700).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFFFD700).withValues(alpha: 0.4),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.monetization_on_rounded,
                                color: Color(0xFFFFD700),
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${skin.price} Coins',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFFFFD700),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(width: 10),

              // Action button
              _buildActionButton(
                isEquipped: isEquipped,
                isUnlocked: isUnlocked,
                onTap: () => controller.onBottleAction(skin),
              ),
            ],
          ),
        ).animate().fadeIn(delay: (index * 60).ms, duration: 400.ms).slideX(begin: 0.05, end: 0);
      },
    );
  }

  /// Background Themes List
  Widget _buildBackgroundsList(
    ShopController controller,
    String equippedBg,
    List<String> unlockedBgs,
  ) {
    final bgs = BackgroundThemeType.values;

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      physics: const BouncingScrollPhysics(),
      itemCount: bgs.length,
      itemBuilder: (context, index) {
        final bg = bgs[index];
        final isUnlocked = unlockedBgs.contains(bg.name);
        final isEquipped = equippedBg == bg.name;

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: isEquipped
                ? const LinearGradient(
                    colors: [Color(0xFF1E2254), Color(0xFF0E1336)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : const LinearGradient(
                    colors: [Color(0xFF0C2448), Color(0xFF081932)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isEquipped
                  ? const Color(0xFF7C4DFF)
                  : const Color(0xFF1E5696).withValues(alpha: 0.4),
              width: isEquipped ? 2.0 : 1.2,
            ),
            boxShadow: isEquipped
                ? [
                    BoxShadow(
                      color: const Color(0xFF7C4DFF).withValues(alpha: 0.25),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Row(
            children: [
              // Theme color swatch preview
              Container(
                width: 60,
                height: 74,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: _getThemePreviewGradient(bg.name),
                  border: Border.all(
                    color: isEquipped ? const Color(0xFF7C4DFF) : Colors.white24,
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    Icons.wallpaper_rounded,
                    color: Colors.white.withValues(alpha: 0.7),
                    size: 26,
                  ),
                ),
              ),

              const SizedBox(width: 16),

              // Info column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        bg.title,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      bg.description,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (!isUnlocked)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD700).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFFFD700).withValues(alpha: 0.4),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.monetization_on_rounded,
                                color: Color(0xFFFFD700),
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${bg.price} Coins',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFFFFD700),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(width: 10),

              // Action button
              _buildActionButton(
                isEquipped: isEquipped,
                isUnlocked: isUnlocked,
                onTap: () => controller.onBackgroundAction(bg),
              ),
            ],
          ),
        ).animate().fadeIn(delay: (index * 60).ms, duration: 400.ms).slideX(begin: 0.05, end: 0);
      },
    );
  }

  LinearGradient _getThemePreviewGradient(String name) {
    switch (name) {
      case 'sunset':
        return const LinearGradient(
          colors: [Color(0xFF3E1F47), Color(0xFFFF6F00), Color(0xFFFF4081)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'space':
        return const LinearGradient(
          colors: [Color(0xFF0B0C10), Color(0xFF311B92), Color(0xFF7C4DFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'forest':
        return const LinearGradient(
          colors: [Color(0xFF0F2027), Color(0xFF20BF6B), Color(0xFF0B8793)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'aurora':
        return const LinearGradient(
          colors: [Color(0xFF041022), Color(0xFF00BFA5), Color(0xFF7C4DFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'cyberpunk':
        return const LinearGradient(
          colors: [Color(0xFF1A0536), Color(0xFFFF4081), Color(0xFF00E5FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'volcanic':
        return const LinearGradient(
          colors: [Color(0xFF1E0503), Color(0xFFD84315), Color(0xFFFFAB40)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'celestial':
        return const LinearGradient(
          colors: [Color(0xFF09081B), Color(0xFF512DA8), Color(0xFFFFD740)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'ocean':
      default:
        return const LinearGradient(
          colors: [Color(0xFF0D1B2A), Color(0xFF0072FF), Color(0xFF00E5FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    }
  }

  /// Boosters Packs Inventory & Purchase List
  Widget _buildBoostersList(
    ShopController controller, {
    required int hintPackCount,
    required int bottlePackCount,
    required int revealPackCount,
  }) {
    final packs = BoosterPackType.values;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      physics: const BouncingScrollPhysics(),
      children: [
        // Inventory summary bar
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF0B2242).withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFFFB300).withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildInventoryChip(
                icon: Icons.lightbulb_outline_rounded,
                color: const Color(0xFF00E676),
                label: 'Hints',
                count: hintPackCount,
              ),
              _buildInventoryChip(
                icon: Icons.add_circle_outline_rounded,
                color: const Color(0xFF00E5FF),
                label: '+Bottles',
                count: bottlePackCount,
              ),
              _buildInventoryChip(
                icon: Icons.auto_awesome_rounded,
                color: const Color(0xFFFFD54F),
                label: 'Reveals',
                count: revealPackCount,
              ),
            ],
          ),
        ),

        for (var i = 0; i < packs.length; i++)
          _buildBoosterPackCard(
            controller,
            packs[i],
            index: i,
            ownedCount: switch (packs[i].category) {
              BoosterCategory.hint => hintPackCount,
              BoosterCategory.extraBottle => bottlePackCount,
              BoosterCategory.revealHidden => revealPackCount,
              BoosterCategory.bundle => null,
            },
          ),
      ],
    );
  }

  Widget _buildInventoryChip({
    required IconData icon,
    required Color color,
    required String label,
    required int count,
  }) {
    return Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 17),
            const SizedBox(width: 4),
            Text(
              '$label: $count',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBoosterPackCard(
    ShopController controller,
    BoosterPackType pack, {
    required int index,
    required int? ownedCount,
  }) {
    final (IconData icon, Color accent) = switch (pack.category) {
      BoosterCategory.hint => (Icons.lightbulb_outline_rounded, const Color(0xFF00E676)),
      BoosterCategory.extraBottle => (Icons.add_circle_outline_rounded, const Color(0xFF00E5FF)),
      BoosterCategory.revealHidden => (Icons.auto_awesome_rounded, const Color(0xFFFFD54F)),
      BoosterCategory.bundle => (Icons.card_giftcard_rounded, const Color(0xFFFF6D00)),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0C2448), Color(0xFF081932)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: accent.withValues(alpha: 0.45),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 68,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: accent.withValues(alpha: 0.6), width: 1.4),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: accent, size: 28),
                if (pack.category != BoosterCategory.bundle)
                  Text(
                    'x${pack.quantity}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: accent,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    pack.title,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  pack.description,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFD700).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFFFFD700).withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.monetization_on_rounded,
                            color: Color(0xFFFFD700),
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${pack.price} Coins',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFFFD700),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (ownedCount != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Owned: $ownedCount',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => controller.onBoosterPackAction(pack),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFEA79), Color(0xFFFF9800), Color(0xFFE65100)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFFF176), width: 1),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF9800).withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'BUY PACK',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: (index * 60).ms, duration: 400.ms).slideX(begin: 0.05, end: 0);
  }

  /// Victory / Pour Effects List
  Widget _buildEffectsList(
    ShopController controller,
    String equippedEffect,
    List<String> unlockedEffects,
  ) {
    final effects = EffectStyleType.values;

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      physics: const BouncingScrollPhysics(),
      itemCount: effects.length,
      itemBuilder: (context, index) {
        final effect = effects[index];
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

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: isEquipped
                ? const LinearGradient(
                    colors: [Color(0xFF0F3B4C), Color(0xFF092234)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : const LinearGradient(
                    colors: [Color(0xFF0C2448), Color(0xFF081932)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isEquipped
                  ? const Color(0xFF00E676)
                  : const Color(0xFF1E5696).withValues(alpha: 0.4),
              width: isEquipped ? 2.0 : 1.2,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 74,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    colors: previewColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: Colors.white24, width: 1.5),
                ),
                child: const Center(
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        effect.title,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      effect.description,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (!isUnlocked)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD700).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFFFD700).withValues(alpha: 0.4),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.monetization_on_rounded,
                                color: Color(0xFFFFD700),
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${effect.price} Coins',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFFFFD700),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _buildActionButton(
                isEquipped: isEquipped,
                isUnlocked: isUnlocked,
                onTap: () => controller.onEffectStyleAction(effect),
              ),
            ],
          ),
        ).animate().fadeIn(delay: (index * 60).ms, duration: 400.ms).slideX(begin: 0.05, end: 0);
      },
    );
  }

  /// Modern High-End Action Button
  Widget _buildActionButton({
    required bool isEquipped,
    required bool isUnlocked,
    required VoidCallback onTap,
  }) {
    if (isEquipped) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF00E676).withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF00E676),
            width: 1.2,
          ),
        ),
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_rounded, color: Color(0xFF00E676), size: 16),
              SizedBox(width: 4),
              Text(
                'Active',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF00E676),
                ),
              ),
            ],
          ),
        ),
      );
    } else if (isUnlocked) {
      return GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF00E5FF), Color(0xFF0072FF)],
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00E5FF).withValues(alpha: 0.35),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'EQUIP',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ),
      );
    } else {
      return GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFEA79), Color(0xFFFF9800), Color(0xFFE65100)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFFFF176),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF9800).withValues(alpha: 0.4),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_open_rounded, color: Colors.white, size: 14),
                SizedBox(width: 4),
                Text(
                  'UNLOCK',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }
}
