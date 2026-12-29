import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late AnimationController _glowCtrl;
  late AnimationController _logoCtrl;
  late AnimationController _scaleCtrl;

  late Animation<double> _fadeAnim;
  late Animation<double> _glowAnim;
  late Animation<double> _logoFadeAnim;
  late Animation<double> _logoSlideAnim;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();

    // Tree fade-in + subtle scale
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);

    _scaleCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
    _scaleAnim = Tween<double>(begin: 1.08, end: 1.0)
        .animate(CurvedAnimation(parent: _scaleCtrl, curve: Curves.easeOutCubic));

    // Glow pulse
    _glowCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _glowAnim = Tween<double>(begin: 0.2, end: 0.6)
        .animate(CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut));

    // Logo
    _logoCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _logoFadeAnim = CurvedAnimation(parent: _logoCtrl, curve: Curves.easeIn);
    _logoSlideAnim = Tween<double>(begin: 24, end: 0)
        .animate(CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOutBack));

    _runSequence();
  }

  Future<void> _runSequence() async {
    _fadeCtrl.forward();
    _scaleCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    _logoCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 2800));
    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const HomeScreen(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 700),
        ),
      );
    }
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _glowCtrl.dispose();
    _logoCtrl.dispose();
    _scaleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(children: [

        // ── Зірки на фоні ─────────────────────────────────────
        const Positioned.fill(child: _StarField()),

        // ── Фонове зображення дерева ───────────────────────────
        Positioned.fill(
          child: AnimatedBuilder(
            animation: Listenable.merge([_fadeAnim, _scaleAnim]),
            builder: (_, __) => Opacity(
              opacity: _fadeAnim.value,
              child: Transform.scale(
                scale: _scaleAnim.value,
                child: Image.asset(
                  'assets/tree.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                ),
              ),
            ),
          ),
        ),

        // ── Анімоване сяйво під деревом ───────────────────────
        AnimatedBuilder(
          animation: _glowAnim,
          builder: (_, __) => Positioned(
            left: 0, right: 0,
            top: MediaQuery.of(context).size.height * 0.35,
            child: Center(
              child: Container(
                width: 280, height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.gold.withOpacity(_glowAnim.value),
                      blurRadius: 120,
                      spreadRadius: 40,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // ── Градієнт зверху і знизу ───────────────────────────
        Positioned.fill(child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.0, 0.15, 0.45, 0.72, 1.0],
              colors: [
                Color(0xFF0A0A0A),
                Color(0xBB0A0A0A),
                Color(0x000A0A0A),
                Color(0xBB0A0A0A),
                Color(0xFF0A0A0A),
              ],
            ),
          ),
        )),

        // ── Логотип зверху ────────────────────────────────────
        AnimatedBuilder(
          animation: Listenable.merge([_logoFadeAnim, _logoSlideAnim]),
          builder: (_, __) => Opacity(
            opacity: _logoFadeAnim.value,
            child: Transform.translate(
              offset: Offset(0, _logoSlideAnim.value),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                  const SizedBox(height: 28),
                  // Іконка додатку
                  Center(child: Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.gold.withOpacity(0.5),
                          blurRadius: 24,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset('assets/icon.png', fit: BoxFit.cover),
                    ),
                  )),
                  const SizedBox(height: 14),
                  const Text(
                    'VERBA STUDIO',
                    style: TextStyle(
                      color: AppColors.gold,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 6,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'MUSIC PLAYER',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      letterSpacing: 6,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: 80, height: 1,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [
                        Colors.transparent,
                        AppColors.gold,
                        Colors.transparent,
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),

        // ── Спінер знизу ──────────────────────────────────────
        AnimatedBuilder(
          animation: _logoFadeAnim,
          builder: (_, __) => Opacity(
            opacity: _logoFadeAnim.value,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 36),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('PRESENTS',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 9,
                        letterSpacing: 5,
                      )),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.2,
                        valueColor: AlwaysStoppedAnimation(
                          AppColors.gold.withOpacity(0.6),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

// ── Stars ──────────────────────────────────────────────────────────
class _StarField extends StatelessWidget {
  const _StarField();
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _StarPainter());
}

class _StarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rng = Random(42);
    for (int i = 0; i < 90; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      final r = rng.nextDouble() * 1.3;
      canvas.drawCircle(
        Offset(x, y), r,
        Paint()..color = Colors.white.withOpacity(0.1 + rng.nextDouble() * 0.25),
      );
    }
  }
  @override
  bool shouldRepaint(_) => false;
}
