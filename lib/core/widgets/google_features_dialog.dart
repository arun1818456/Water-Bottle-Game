import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import '../../features/leaderboard/leaderboard_controller.dart';
import '../services/audio_service.dart';
import '../services/firebase_service.dart';
import '../services/storage_service.dart';
import '../utils/number_formatter.dart';

/// Cyber-Glass dialog shown on first Home visit and every 2 days until the
/// player signs in with Google, showcasing Cloud Backup & Global Leaderboard benefits.
class GoogleFeaturesDialog extends StatefulWidget {
  const GoogleFeaturesDialog({super.key});

  @override
  State<GoogleFeaturesDialog> createState() => _GoogleFeaturesDialogState();
}

class _GoogleFeaturesDialogState extends State<GoogleFeaturesDialog> {
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    AudioService.to.playButtonClick();

    final err = await FirebaseService.to.signInWithGoogle();

    if (!mounted) return;

    setState(() => _isLoading = false);

    if (err == null) {
      if (Get.isRegistered<LeaderboardController>()) {
        Get.find<LeaderboardController>().refreshLeaderboard(invalidateCache: true);
      }
      Get.back();
      Get.snackbar(
        'Welcome!',
        'Logged in with Google successfully. Your game progress is now backed up!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF00E676).withValues(alpha: 0.95),
        colorText: Colors.black,
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 4),
      );
    } else if (err != 'Google Sign-In canceled.') {
      setState(() => _errorMessage = err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasStorage = Get.isRegistered<StorageService>();
    final level = hasStorage ? StorageService.to.unlockedLevel.value : 1;
    final stars = hasStorage ? StorageService.to.totalStarsCollected : 0;
    final coins = hasStorage ? StorageService.to.coins.value : 0;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 392),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF102D54),
              Color(0xFF081931),
              Color(0xFF040C18),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: const Color(0xFF00E5FF).withValues(alpha: 0.58),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00E5FF).withValues(alpha: 0.24),
              blurRadius: 30,
              spreadRadius: 2,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.65),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(29),
          child: Stack(
            children: [
              // Top atmospheric glow aura
              Positioned(
                top: -68,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      width: 240,
                      height: 170,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFF00E5FF).withValues(alpha: 0.26),
                            const Color(0xFF2979FF).withValues(alpha: 0.10),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Top Header with Cloud Badge & Frosted Close Button
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 16, 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    const Color(0xFF00E5FF).withValues(alpha: 0.25),
                                    const Color(0xFF2979FF).withValues(alpha: 0.25),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFF00E5FF).withValues(alpha: 0.6),
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF00E5FF).withValues(alpha: 0.22),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.cloud_done_rounded,
                                      color: Color(0xFF80E5FF),
                                      size: 14,
                                    ),
                                    SizedBox(width: 5),
                                    Text(
                                      'CLOUD ACCOUNT',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                        letterSpacing: 0.9,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                AudioService.to.playButtonClick();
                                Get.back();
                              },
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.08),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    width: 1,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white70,
                                  size: 19,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 4),

                    // Orbital Hero Medallion
                    _buildHeroMedallion(),

                    const SizedBox(height: 12),

                    // Title
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: FittedBox(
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
                            'SAVE YOUR PROGRESS',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 4),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Text(
                        'Protect your game data & unlock global ranks with 1-Tap Google Sign-In',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.72),
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                    ),

                    if (hasStorage) ...[
                      const SizedBox(height: 12),
                      _buildProgressSnapshotPill(
                        level: level,
                        stars: stars,
                        coins: coins,
                      ),
                    ],

                    const SizedBox(height: 14),

                    // Features List
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Column(
                        children: [
                          _buildFeatureTile(
                            icon: Icons.cloud_upload_rounded,
                            iconColor: const Color(0xFF00E5FF),
                            title: 'Auto Cloud Backup',
                            subtitle:
                                'Levels, coins, skins & stars stay safely backed up.',
                          ),
                          const SizedBox(height: 9),
                          _buildFeatureTile(
                            icon: Icons.phonelink_rounded,
                            iconColor: const Color(0xFF00E676),
                            title: 'Play Across Any Device',
                            subtitle:
                                'Switch or reinstall phones without losing a single level.',
                          ),
                          const SizedBox(height: 9),
                          _buildFeatureTile(
                            icon: Icons.leaderboard_rounded,
                            iconColor: const Color(0xFFFFD54F),
                            title: 'Compete on Global Leaderboard',
                            subtitle:
                                'Show your real profile, flag & stars to players worldwide.',
                          ),
                        ],
                      ),
                    ),

                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF5252).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFFF5252).withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: Color(0xFFFF5252),
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(
                                    color: Color(0xFFFF8A80),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Google Sign-In CTA Button
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: GestureDetector(
                        onTap: _isLoading ? null : _handleGoogleSignIn,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFFFFF), Color(0xFFF1F5F9)],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFF80E5FF).withValues(alpha: 0.7),
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF00E5FF).withValues(alpha: 0.28),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: _isLoading
                              ? const Center(
                                  child: SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Color(0xFF4285F4),
                                    ),
                                  ),
                                )
                              : Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 26,
                                          height: 26,
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Colors.white,
                                            border: Border.all(
                                              color: const Color(0xFFE2E8F0),
                                              width: 1,
                                            ),
                                          ),
                                          child: CustomPaint(
                                            painter: _GoogleGPainter(),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        const Text(
                                          'CONTINUE WITH GOOGLE',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w900,
                                            color: Color(0xFF111827),
                                            letterSpacing: 0.6,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.verified_user_rounded,
                              size: 12,
                              color: const Color(0xFF00E676).withValues(alpha: 0.85),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Free • Instant Sync • Safe & Secure',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 2),

                    // Maybe Later button
                    TextButton(
                      onPressed: () {
                        AudioService.to.playButtonClick();
                        Get.back();
                      },
                      style: TextButton.styleFrom(
                        minimumSize: const Size(120, 36),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                      ),
                      child: Text(
                        'Maybe Later',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.52),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroMedallion() {
    final medallion = SizedBox(
      width: 96,
      height: 84,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer orbital halo
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                colors: [
                  const Color(0xFF00E5FF).withValues(alpha: 0.55),
                  const Color(0xFF4285F4).withValues(alpha: 0.12),
                  const Color(0xFFFFD54F).withValues(alpha: 0.45),
                  const Color(0xFF00E5FF).withValues(alpha: 0.55),
                ],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF081B34),
                ),
              ),
            ),
          ),
          // Inner glossy medallion
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF00E5FF), Color(0xFF2979FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00E5FF).withValues(alpha: 0.42),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.cloud_sync_rounded,
                color: Colors.white,
                size: 34,
              ),
            ),
          ),
          // Corner shield badge
          Positioned(
            right: 4,
            bottom: 4,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF00E676), Color(0xFF00B248)],
                ),
                border: Border.all(color: const Color(0xFF081931), width: 2),
              ),
              child: const Icon(
                Icons.shield_rounded,
                color: Colors.white,
                size: 12,
              ),
            ),
          ),
        ],
      ),
    );

    if (Get.testMode) return medallion;
    return medallion
        .animate()
        .scale(delay: 80.ms, duration: 420.ms, curve: Curves.easeOutBack);
  }

  Widget _buildProgressSnapshotPill({
    required int level,
    required int stars,
    required int coins,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFF0C2444).withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFFFFD54F).withValues(alpha: 0.35),
            width: 1,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_open_rounded,
                color: Color(0xFF00E5FF),
                size: 14,
              ),
              const SizedBox(width: 5),
              Text(
                'Lvl $level',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              _dotSeparator(),
              const Icon(
                Icons.star_rounded,
                color: Color(0xFFFFD54F),
                size: 15,
              ),
              const SizedBox(width: 3),
              Text(
                stars.formatCompact,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFFFE082),
                ),
              ),
              _dotSeparator(),
              const Icon(
                Icons.monetization_on_rounded,
                color: Color(0xFFFFD700),
                size: 14,
              ),
              const SizedBox(width: 4),
              Text(
                coins.formatCompact,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFFFD700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dotSeparator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: Container(
        width: 3.5,
        height: 3.5,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.35),
        ),
      ),
    );
  }

  Widget _buildFeatureTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF12325C).withValues(alpha: 0.72),
            const Color(0xFF0A1D38).withValues(alpha: 0.72),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: iconColor.withValues(alpha: 0.30),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  iconColor.withValues(alpha: 0.26),
                  iconColor.withValues(alpha: 0.08),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: iconColor.withValues(alpha: 0.45),
                width: 1,
              ),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.68),
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            Icons.check_circle_rounded,
            size: 16,
            color: iconColor.withValues(alpha: 0.75),
          ),
        ],
      ),
    );
  }
}

/// Crisp 4-color Google 'G' mark rendered without external image assets.
class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.22;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Red (top)
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.55, 1.95, false, paint);

    // Yellow (left)
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.45, 1.35, false, paint);

    // Green (bottom)
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.75, 1.75, false, paint);

    // Blue (right arc)
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.05, 0.85, false, paint);

    // Blue horizontal crossbar
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    final centerY = size.height / 2;
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.50,
        centerY - stroke / 2,
        size.width * 0.48,
        stroke,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
