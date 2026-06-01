import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/player_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/leaf_system.dart';
import '../models/music_mood.dart';
import '../models/mood_theme.dart';

class VerbaPlayerScreen extends StatefulWidget {
  const VerbaPlayerScreen({super.key});
  @override
  State<VerbaPlayerScreen> createState() => _VerbaPlayerScreenState();
}

class _VerbaPlayerScreenState extends State<VerbaPlayerScreen>
    with TickerProviderStateMixin {
  late AnimationController _glowCtrl;
  late AnimationController _pulseCtrl;
  late Animation<double> _glowAnim;
  late Animation<double> _pulseAnim;
  MusicMood _mood = MusicMood.classical;

  // Arc constants для painter
  static const double _arcStartAngle = pi + pi * 0.08;
  static const double _arcSweep     = pi - pi * 0.16;

  @override
  void initState() {
    super.initState();
    _glowCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
      ..repeat(reverse: true);
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 950))
      ..repeat(reverse: true);
    _glowAnim = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut));
    _pulseAnim = Tween<double>(begin: 0.96, end: 1.05)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _glowCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _setMood(MusicMood m) => setState(() => _mood = m);

  void _showPlayerMenu(BuildContext context) {
    final p = context.read<PlayerProvider>();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF110E00),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.goldBorder, width: 0.8),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 3, margin: const EdgeInsets.only(top: 12, bottom: 8),
            decoration: BoxDecoration(color: AppColors.gold.withOpacity(0.4), borderRadius: BorderRadius.circular(2))),
          _MenuItem(icon: '➕', label: 'Додати до черги',
            onTap: () { if (p.currentTrack != null) p.addToQueue(p.currentTrack!); Navigator.pop(context); }),
          _MenuItem(icon: '♡', label: 'Додати до улюблених',
            onTap: () { if (p.currentTrack != null) p.toggleFavorite(p.currentTrack!.id); Navigator.pop(context); }),
          _MenuItem(icon: '⏭', label: 'Наступний трек',
            onTap: () { p.next(); Navigator.pop(context); }),
          _MenuItem(icon: '⏮', label: 'Попередній трек',
            onTap: () { p.prev(); Navigator.pop(context); }),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  String _fmt(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  // ── Обчислення прогресу по дотику до дуги ─────────────────────────
  void _seekByArcTouch(Offset localPos, Size arcSize, PlayerProvider p) {
    final cx = arcSize.width / 2;
    final cy = arcSize.height + 8.0; // virtual centre нижче віджету
    final dx = localPos.dx - cx;
    final dy = localPos.dy - cy;
    var angle = atan2(dy, dx);

    // Приводимо кут у діапазон відносно startAngle
    var rel = angle - _arcStartAngle;
    while (rel < 0) rel += 2 * pi;
    while (rel > 2 * pi) rel -= 2 * pi;

    // Ігноруємо дотик за межами дуги
    if (rel > _arcSweep + 0.35) return;
    p.seek((rel / _arcSweep).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final theme = MoodTheme.of(_mood);
    final size = MediaQuery.of(context).size;
    return Consumer<PlayerProvider>(builder: (_, p, __) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: Stack(children: [

          // ── Фон: зображення дерева ──────────────────────────
          Positioned.fill(child: ColorFiltered(
            colorFilter: ColorFilter.mode(
              theme.glowColor.withOpacity(_mood == MusicMood.classical ? 0 : 0.15),
              BlendMode.srcATop,
            ),
            child: Image.asset('assets/tree.png', fit: BoxFit.cover, alignment: Alignment.topCenter),
          )),

          // ── Пульсуюче сяйво ─────────────────────────────────
          AnimatedBuilder(
            animation: _glowAnim,
            builder: (_, __) => Positioned(
              left: size.width / 2 - 150,
              top: size.height * 0.3,
              child: Container(
                width: 300, height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(
                    color: theme.glowColor.withOpacity(
                      p.isPlaying ? theme.glowIntensity * (0.5 + _glowAnim.value * 0.5) : 0.15,
                    ),
                    blurRadius: 100, spreadRadius: 30,
                  )],
                ),
              ),
            ),
          ),

          // ── Листя ──────────────────────────────────────────
          LeafSystem(isActive: p.isPlaying, maxLeaves: 20),

          // ── Градієнт overlay ────────────────────────────────
          Positioned.fill(child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.14, 0.45, 0.70, 1.0],
                colors: [
                  Color(0xFF0A0A0A),
                  Color(0xBB0A0A0A),
                  Color(0x000A0A0A),
                  Color(0xCC0A0A0A),
                  Color(0xFF0A0A0A),
                ],
              ),
            ),
          )),

          // ── UI ──────────────────────────────────────────────
          SafeArea(child: Column(children: [
            _buildHeader(),
            const SizedBox(height: 8),
            _buildTrackCard(p, theme),
            const Spacer(),
            _buildPlayZone(p, theme),
            const Spacer(),
            _buildArcProgress(p, theme),
            const SizedBox(height: 12),
            _buildBottomPanel(p, theme),
            const SizedBox(height: 6),
            _buildMoodBar(),
            const SizedBox(height: 8),
          ])),
        ]),
      );
    });
  }

  // ── Заголовок ──────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary, size: 26),
        const Column(children: [
          Text('VERBA STUDIO',
            style: TextStyle(color: AppColors.gold, fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 3)),
          Text('МУЗИЧНИЙ ПЛЕЄР',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 9, letterSpacing: 3)),
        ]),
        GestureDetector(
          onTap: () => _showPlayerMenu(context),
          child: Container(
            width: 34, height: 34,
            decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.goldFaint, border: Border.all(color: AppColors.goldBorder)),
            child: const Icon(Icons.more_vert, color: AppColors.textSecondary, size: 18),
          ),
        ),
      ]),
    );
  }

  // ── Картка треку ───────────────────────────────────────────────────
  Widget _buildTrackCard(PlayerProvider p, MoodTheme theme) {
    if (p.currentTrack == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0x1AFFFFFF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.goldBorder, width: 0.8),
          ),
          child: const Text('ОБЕРІТЬ ТРЕК У БІБЛІОТЕЦІ',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 11, letterSpacing: 3)),
        ),
      );
    }
    final track = p.currentTrack!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0x22000000),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.glowColor.withOpacity(0.35), width: 0.8),
          boxShadow: [BoxShadow(color: theme.glowColor.withOpacity(0.1), blurRadius: 20)],
        ),
        child: Column(children: [
          Text(track.displayTitle.toUpperCase(),
            textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 18,
              fontWeight: FontWeight.w700, letterSpacing: 2,
              shadows: [Shadow(color: Colors.black54, blurRadius: 8)])),
          const SizedBox(height: 4),
          Text(track.displayArtist.toUpperCase(),
            style: TextStyle(color: theme.glowColor, fontSize: 10, letterSpacing: 4)),
        ]),
      ),
    );
  }

  // ── Зона кнопок відтворення ────────────────────────────────────────
  Widget _buildPlayZone(PlayerProvider p, MoodTheme theme) {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseAnim, _glowAnim]),
      builder: (_, __) {
        final scale = p.isPlaying ? _pulseAnim.value : 1.0;
        final glow = p.isPlaying
            ? theme.glowIntensity * (0.5 + _glowAnim.value * 0.5)
            : theme.glowIntensity * 0.3;
        return Transform.scale(
          scale: scale,
          child: SizedBox(
            width: 220, height: 220,
            child: Stack(alignment: Alignment.center, children: [
              // Кільця
              _ring(210, theme.glowColor, 0.18, 0.7, glow),
              _ring(182, theme.glowColor, 0.4, 1.0, 0),
              _ring(150, theme.glowColor, 0.2, 0.6, 0),
              // Кнопка Play
              GestureDetector(
                onTap: p.currentTrack != null ? p.togglePlay : null,
                child: Container(
                  width: 112, height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [
                      theme.glowColor.withOpacity(0.85),
                      theme.glowColor.withOpacity(0.4),
                      const Color(0xFF080600),
                    ]),
                    border: Border.all(color: theme.leafColorBright.withOpacity(0.7), width: 1.5),
                    boxShadow: [BoxShadow(color: theme.glowColor.withOpacity(glow * 1.3), blurRadius: 35, spreadRadius: 5)],
                  ),
                  child: Center(child: Text(
                    p.isPlaying ? '⏸' : '▶',
                    style: const TextStyle(fontSize: 40, color: AppColors.textPrimary),
                  )),
                ),
              ),
              // Попередній трек
              Positioned(left: 0, child: _SideBtn(icon: '⏮', label: 'попередній', onTap: p.prev, color: theme.glowColor)),
              // Наступний трек
              Positioned(right: 0, child: _SideBtn(icon: '⏭', label: 'наступний', onTap: p.next, color: theme.glowColor)),
            ]),
          ),
        );
      },
    );
  }

  Widget _ring(double size, Color color, double opacity, double borderOpacity, double blurShadow) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color.withOpacity(borderOpacity * 0.5), width: 0.8),
        boxShadow: blurShadow > 0
            ? [BoxShadow(color: color.withOpacity(blurShadow), blurRadius: 60, spreadRadius: 10)]
            : null,
        gradient: opacity > 0
            ? RadialGradient(colors: [color.withOpacity(opacity * 0.1), Colors.transparent])
            : null,
      ),
    );
  }

  // ── Дуговий прогрес-бар ────────────────────────────────────────────
  // Drag по горизонталі → позиція треку (ліво=0%, право=100%)
  Widget _buildArcProgress(PlayerProvider p, MoodTheme theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(_fmt(p.position),
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, letterSpacing: 1)),
          Text(_fmt(p.duration),
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, letterSpacing: 1)),
        ]),
        const SizedBox(height: 4),
        LayoutBuilder(builder: (_, constraints) {
          final w = constraints.maxWidth;
          void seek(double dx) => p.seek((dx / w).clamp(0.0, 1.0));
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown:   (d) => seek(d.localPosition.dx),
            onPanStart:  (d) => seek(d.localPosition.dx),
            onPanUpdate: (d) => seek(d.localPosition.dx),
            child: SizedBox(
              height: 64,
              child: CustomPaint(
                painter: _ArcPainter(
                  progress: p.progress.clamp(0.0, 1.0),
                  color: theme.glowColor,
                  startAngle: _arcStartAngle,
                  sweep: _arcSweep,
                ),
                size: Size(w, 64),
              ),
            ),
          );
        }),
      ]),
    );
  }

  // ── Нижня панель ────────────────────────────────────────────────────
  Widget _buildBottomPanel(PlayerProvider p, MoodTheme theme) {
    final isFav = p.isFavorite(p.currentTrack?.id);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0x33000000),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: theme.glowColor.withOpacity(0.25), width: 0.8),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [

          // Перемішати
          _CtrlBtn(
            icon: '⇌', label: 'перемішати',
            active: p.isShuffled, color: theme.glowColor,
            onTap: p.toggleShuffle,
          ),

          // Улюблене
          _CtrlBtn(
            icon: isFav ? '♥' : '♡', label: 'улюблене',
            active: isFav, color: theme.glowColor,
            onTap: () { if (p.currentTrack != null) p.toggleFavorite(p.currentTrack!.id); },
          ),

          // Логотип — центр
          Container(
            width: 46, height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                theme.glowColor.withOpacity(0.4),
                theme.glowColor.withOpacity(0.1),
              ]),
              border: Border.all(color: theme.glowColor.withOpacity(0.7), width: 1),
              boxShadow: [BoxShadow(color: theme.glowColor.withOpacity(0.3), blurRadius: 12)],
            ),
            child: const Center(child: Text('🌳', style: TextStyle(fontSize: 20))),
          ),

          // Гучність
          _CtrlBtn(
            icon: p.volume > 0.5 ? '🔊' : (p.volume > 0 ? '🔉' : '🔇'),
            label: 'гучність',
            active: false, color: theme.glowColor,
            onTap: () => _showVolumeSheet(context, p, theme),
          ),

          // Повтор
          _CtrlBtn(
            icon: p.repeatMode == PlayerRepeatMode.one ? '↺¹' : '↺',
            label: p.repeatMode == PlayerRepeatMode.none ? 'повтор'
                 : p.repeatMode == PlayerRepeatMode.one ? 'один'
                 : 'всі',
            active: p.repeatMode != PlayerRepeatMode.none,
            color: theme.glowColor,
            onTap: p.cycleRepeat,
          ),
        ]),
      ),
    );
  }

  // ── Модальне вікно гучності ────────────────────────────────────────
  void _showVolumeSheet(BuildContext ctx, PlayerProvider p, MoodTheme theme) {
    showModalBottomSheet(
      context: ctx,
      backgroundColor: Colors.transparent,
      builder: (_) => ChangeNotifierProvider.value(
        value: p,
        child: _VolumeSheet(theme: theme),
      ),
    );
  }

  // ── Смуга настроїв ─────────────────────────────────────────────────
  Widget _buildMoodBar() {
    return SizedBox(
      height: 30,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: MusicMood.values.map((mood) {
          final active = mood == _mood;
          final t = MoodTheme.of(mood);
          return GestureDetector(
            onTap: () => _setMood(mood),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: active ? t.glowColor.withOpacity(0.2) : const Color(0x0DFFFFFF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: active ? t.glowColor.withOpacity(0.8) : AppColors.goldBorder,
                  width: active ? 1.0 : 0.5,
                ),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(mood.emoji, style: const TextStyle(fontSize: 11)),
                const SizedBox(width: 4),
                Text(mood.labelUa.toUpperCase(),
                  style: TextStyle(
                    color: active ? t.glowColor : AppColors.textSecondary,
                    fontSize: 8, fontWeight: active ? FontWeight.w700 : FontWeight.normal,
                    letterSpacing: 0.8,
                  )),
              ]),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Панель гучності ────────────────────────────────────────────────
class _VolumeSheet extends StatelessWidget {
  final MoodTheme theme;
  const _VolumeSheet({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Consumer<PlayerProvider>(builder: (_, p, __) {
      return Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: BoxDecoration(
          color: const Color(0xFF100E00),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: theme.glowColor.withOpacity(0.3), width: 0.8),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 3,
            decoration: BoxDecoration(color: AppColors.gold.withOpacity(0.4), borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          const Text('ГУЧНІСТЬ', style: TextStyle(color: AppColors.gold, fontSize: 11, letterSpacing: 4)),
          const SizedBox(height: 16),
          Row(children: [
            const Text('🔇', style: TextStyle(fontSize: 18)),
            Expanded(
              child: SliderTheme(
                data: SliderThemeData(
                  activeTrackColor: theme.glowColor,
                  inactiveTrackColor: Colors.white12,
                  thumbColor: theme.glowColor,
                  overlayColor: theme.glowColor.withOpacity(0.2),
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                  trackHeight: 3,
                ),
                child: Slider(
                  value: p.volume,
                  onChanged: p.setVolume,
                ),
              ),
            ),
            const Text('🔊', style: TextStyle(fontSize: 18)),
          ]),
          Text('${(p.volume * 100).round()}%',
            style: TextStyle(color: theme.glowColor, fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
        ]),
      );
    });
  }
}

// ── Arc Painter ────────────────────────────────────────────────────
class _ArcPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double startAngle;
  final double sweep;

  _ArcPainter({required this.progress, required this.color, required this.startAngle, required this.sweep});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height + 8;
    final r = size.width / 2 - 6;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);

    // Фонова дуга
    canvas.drawArc(rect, startAngle, sweep, false,
      Paint()
        ..color = Colors.white.withOpacity(0.14)
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round);

    if (progress > 0.005) {
      // Свічення
      canvas.drawArc(rect, startAngle, sweep * progress, false,
        Paint()
          ..color = color.withOpacity(0.35)
          ..strokeWidth = 10
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      // Активна дуга
      canvas.drawArc(rect, startAngle, sweep * progress, false,
        Paint()
          ..color = color
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round);

      // Повзунок
      final a = startAngle + sweep * progress;
      final tx = cx + r * cos(a);
      final ty = cy + r * sin(a);
      canvas.drawCircle(Offset(tx, ty), 8,
        Paint()..color = color);
      canvas.drawCircle(Offset(tx, ty), 12,
        Paint()..color = color.withOpacity(0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    }
  }

  @override
  bool shouldRepaint(_ArcPainter o) => o.progress != progress || o.color != color;
}

// ── Side button ───────────────────────────────────────────────────
class _SideBtn extends StatelessWidget {
  final String icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  const _SideBtn({required this.icon, required this.label, required this.onTap, required this.color});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0x33000000),
            border: Border.all(color: color.withOpacity(0.45), width: 0.8),
            boxShadow: [BoxShadow(color: color.withOpacity(0.2), blurRadius: 12)],
          ),
          child: Center(child: Text(icon, style: const TextStyle(fontSize: 22, color: AppColors.textPrimary))),
        ),
      ]),
    );
  }
}

// ── Control button ────────────────────────────────────────────────
class _CtrlBtn extends StatelessWidget {
  final String icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final Color color;
  const _CtrlBtn({required this.icon, required this.label, required this.active, required this.onTap, required this.color});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(icon, style: TextStyle(fontSize: 20, color: active ? color : AppColors.textSecondary)),
        const SizedBox(height: 3),
        Text(label, style: TextStyle(fontSize: 7, letterSpacing: 0.5,
          color: active ? color.withOpacity(0.8) : AppColors.textSecondary.withOpacity(0.5))),
      ]),
    );
  }
}

// ── Пункт меню ────────────────────────────────────────────────────
class _MenuItem extends StatelessWidget {
  final String icon;
  final String label;
  final VoidCallback onTap;
  const _MenuItem({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(children: [
          Text(icon, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 16),
          Text(label, style: const TextStyle(color: AppColors.textPrimary, fontSize: 15)),
        ]),
      ),
    );
  }
}
