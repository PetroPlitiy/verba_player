import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/player_provider.dart';
import '../theme/app_colors.dart';
import '../painters/golden_tree_painter.dart';
import '../widgets/gold_slider.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> with TickerProviderStateMixin {
  late AnimationController _swayCtrl;
  late AnimationController _glowCtrl;
  late AnimationController _pulseCtrl;
  late Animation<double> _swayAnim;
  late Animation<double> _glowAnim;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _swayCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
    _glowCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

    _swayAnim = Tween<double>(begin: 0, end: 1).animate(_swayCtrl);
    _glowAnim = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut));
    _pulseAnim = Tween<double>(begin: 0.96, end: 1.04).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _swayCtrl.dispose();
    _glowCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  String _fmt(Duration d) => '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Consumer<PlayerProvider>(builder: (_, p, __) {
      if (p.currentTrack == null) return _buildEmpty();
      return _buildPlayer(p);
    });
  }

  Widget _buildEmpty() {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(children: [
        // Background tree even when empty
        AnimatedBuilder(
          animation: Listenable.merge([_swayAnim, _glowAnim]),
          builder: (_, __) => CustomPaint(
            painter: GoldenTreePainter(sway: _swayAnim.value, glow: _glowAnim.value, isPlaying: false),
            size: Size.infinite,
          ),
        ),
        // Dark overlay
        Container(decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xCC0A0A0A), Color(0x550A0A0A), Color(0xDD0A0A0A)],
          ),
        )),
        SafeArea(child: Column(children: [
          _buildHeader(),
          const Spacer(),
          const Text('VERBA STUDIO', style: TextStyle(color: AppColors.gold, fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: 6)),
          const SizedBox(height: 8),
          const Text('MUSIC PLAYER', style: TextStyle(color: AppColors.textSecondary, fontSize: 13, letterSpacing: 6)),
          const SizedBox(height: 24),
          Container(width: 60, height: 1, color: const Color(0x88C9952A)),
          const SizedBox(height: 24),
          const Text('Перейдіть до Бібліотеки\nта оберіть трек',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 15, height: 1.8)),
          const Spacer(flex: 2),
        ])),
      ]),
    );
  }

  Widget _buildPlayer(PlayerProvider p) {
    final track = p.currentTrack!;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(children: [

        // === GOLDEN TREE (full screen) ===
        Positioned.fill(
          child: AnimatedBuilder(
            animation: Listenable.merge([_swayAnim, _glowAnim]),
            builder: (_, __) => CustomPaint(
              painter: GoldenTreePainter(
                sway: _swayAnim.value,
                glow: _glowAnim.value,
                isPlaying: p.isPlaying,
              ),
            ),
          ),
        ),

        // Dark gradient overlay (top + bottom)
        Positioned.fill(child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.22, 0.5, 0.72, 1],
              colors: [
                Color(0xF50A0A0A),
                Color(0xCC0A0A0A),
                Color(0x110A0A0A),
                Color(0xCC0A0A0A),
                Color(0xFF0A0A0A),
              ],
            ),
          ),
        )),

        SafeArea(child: Column(children: [

          // === HEADER ===
          _buildHeader(),

          const SizedBox(height: 16),

          // === TRACK INFO ===
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(children: [
              // Glass card
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0x1AFFFFFF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.goldBorder, width: 0.8),
                ),
                child: Column(children: [
                  Text(
                    track.displayTitle.toUpperCase(),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    track.displayArtist.toUpperCase(),
                    style: const TextStyle(color: AppColors.gold, fontSize: 11, letterSpacing: 4),
                  ),
                  const SizedBox(height: 8),
                  // Format badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0x22C9952A),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.goldBorder, width: 0.5),
                    ),
                    child: const Text('MP3 • Verba Player',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 1)),
                  ),
                ]),
              ),
            ]),
          ),

          const Spacer(),

          // === CIRCULAR PLAY BUTTON (overlaid on tree center) ===
          AnimatedBuilder(
            animation: _pulseAnim,
            builder: (_, __) => Transform.scale(
              scale: p.isPlaying ? _pulseAnim.value : 1.0,
              child: _buildPlayButton(p),
            ),
          ),

          const Spacer(),

          // === PROGRESS ===
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(_fmt(p.position), style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, letterSpacing: 1)),
                Text(_fmt(p.duration), style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, letterSpacing: 1)),
              ]),
              const SizedBox(height: 4),
              GoldSlider(value: p.progress.clamp(0.0, 1.0), onChanged: p.seek),
            ]),
          ),

          const SizedBox(height: 16),

          // === BOTTOM CONTROLS PANEL ===
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0x1A000000),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.goldBorder, width: 0.8),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _CtrlBtn(
                icon: '⇌',
                active: p.isShuffled,
                onTap: p.toggleShuffle,
                label: 'shuffle',
              ),
              _CtrlBtn(icon: '♡', active: false, onTap: () {}, label: 'like'),
              // Center tree logo button
              GestureDetector(
                onTap: () {},
                child: Container(
                  width: 50, height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(colors: [Color(0x55C9952A), Color(0x11C9952A)]),
                    border: Border.all(color: AppColors.gold, width: 1),
                  ),
                  child: const Center(child: Text('🌳', style: TextStyle(fontSize: 22))),
                ),
              ),
              _CtrlBtn(
                icon: '🔊',
                active: false,
                onTap: () {},
                label: 'vol',
              ),
              _CtrlBtn(
                icon: p.repeatMode == PlayerRepeatMode.one ? '↺¹' : '↺',
                active: p.repeatMode != PlayerRepeatMode.none,
                onTap: p.cycleRepeat,
                label: 'repeat',
              ),
            ]),
          ),

          const SizedBox(height: 8),
          const Text('PLAYING NOW', style: TextStyle(color: AppColors.textSecondary, fontSize: 9, letterSpacing: 4)),
          const SizedBox(height: 12),
        ])),
      ]),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary, size: 26),
        Column(children: const [
          Text('VERBA STUDIO', style: TextStyle(color: AppColors.gold, fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 3)),
          Text('PRESENTS', style: TextStyle(color: AppColors.textSecondary, fontSize: 9, letterSpacing: 4)),
        ]),
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.goldFaint,
            border: Border.all(color: AppColors.goldBorder),
          ),
          child: const Icon(Icons.more_vert, color: AppColors.textSecondary, size: 18),
        ),
      ]),
    );
  }

  Widget _buildPlayButton(PlayerProvider p) {
    return SizedBox(
      width: 180, height: 180,
      child: Stack(alignment: Alignment.center, children: [
        // Outer glow ring
        AnimatedBuilder(
          animation: _glowAnim,
          builder: (_, __) => Container(
            width: 180, height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withOpacity(p.isPlaying ? 0.45 * _glowAnim.value : 0.15),
                  blurRadius: 60, spreadRadius: 10,
                ),
              ],
            ),
          ),
        ),
        // Outer ring (thin)
        Container(
          width: 175, height: 175,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.gold.withOpacity(0.3), width: 0.8),
          ),
        ),
        // Middle ring
        Container(
          width: 148, height: 148,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.gold.withOpacity(0.5), width: 1),
            gradient: RadialGradient(colors: [
              AppColors.gold.withOpacity(0.08),
              Colors.transparent,
            ]),
          ),
        ),
        // Dot ring (simulated with dashes)
        Container(
          width: 136, height: 136,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.gold.withOpacity(0.25), width: 0.5),
          ),
        ),
        // Inner glowing button
        GestureDetector(
          onTap: p.togglePlay,
          child: Container(
            width: 100, height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.gold.withOpacity(0.7),
                  AppColors.gold.withOpacity(0.3),
                  const Color(0xFF1A1200),
                ],
              ),
              border: Border.all(color: AppColors.goldBright.withOpacity(0.6), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withOpacity(0.5),
                  blurRadius: 24, spreadRadius: 2,
                ),
              ],
            ),
            child: Center(
              child: Text(
                p.isPlaying ? '⏸' : '▶',
                style: const TextStyle(fontSize: 36, color: AppColors.textPrimary),
              ),
            ),
          ),
        ),
        // Prev button (left)
        Positioned(
          left: 0,
          child: _RoundBtn(icon: '⏮', onTap: p.prev),
        ),
        // Next button (right)
        Positioned(
          right: 0,
          child: _RoundBtn(icon: '⏭', onTap: p.next),
        ),
      ]),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  final String icon;
  final VoidCallback onTap;
  const _RoundBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52, height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x22000000),
          border: Border.all(color: AppColors.goldBorder, width: 0.8),
          boxShadow: const [BoxShadow(color: Color(0x33C9952A), blurRadius: 12)],
        ),
        child: Center(child: Text(icon, style: const TextStyle(fontSize: 22, color: AppColors.textPrimary))),
      ),
    );
  }
}

class _CtrlBtn extends StatelessWidget {
  final String icon;
  final bool active;
  final VoidCallback onTap;
  final String label;
  const _CtrlBtn({required this.icon, required this.active, required this.onTap, required this.label});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(icon, style: TextStyle(fontSize: 22, color: active ? AppColors.goldBright : AppColors.textSecondary)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 8, letterSpacing: 1, color: active ? AppColors.gold : AppColors.textSecondary.withOpacity(0.5))),
      ]),
    );
  }
}
