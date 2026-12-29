import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/player_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/leaf_system.dart';
import '../models/music_mood.dart';
import '../models/mood_theme.dart';

class VerbaPlayerScreen extends StatefulWidget {
  final VoidCallback? onOpenLibrary;
  const VerbaPlayerScreen({super.key, this.onOpenLibrary});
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
      isScrollControlled: true,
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

  void _showSleepTimer(PlayerProvider p) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(child: ListView(shrinkWrap: true, children: [
        const ListTile(leading: Icon(Icons.bedtime_outlined, color: AppColors.gold),
          title: Text('Таймер сну', style: TextStyle(fontSize: 20)),
          subtitle: Text('Автоматична пауза після вибраного часу')),
        for (final minutes in [15, 30, 45, 60, 90])
          ListTile(title: Text('$minutes хвилин'),
            onTap: () { p.setSleepTimer(Duration(minutes: minutes)); Navigator.pop(ctx); }),
        if (p.sleepRemaining != null)
          ListTile(leading: const Icon(Icons.cancel_outlined), title: const Text('Вимкнути таймер'),
            onTap: () { p.setSleepTimer(null); Navigator.pop(ctx); }),
      ])),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = MoodTheme.of(_mood);
    return Consumer<PlayerProvider>(builder: (_, p, __) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: LayoutBuilder(builder: (context, box) {
          final size = Size(box.maxWidth, box.maxHeight);
          final compact = size.height < 670;
          final playSize = compact ? 176.0 : 230.0;
          final verticalGap = max(10.0, (size.height - (compact ? 520.0 : 590.0)) / 2);
          return Stack(clipBehavior: Clip.hardEdge, children: [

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
          Positioned.fill(child: LeafSystem(isActive: p.isPlaying, maxLeaves: 20)),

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

          // The controls remain accessible in short landscape windows and
          // stay centered rather than stretching across a large tablet.
          SafeArea(child: Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                _buildHeader(p),
                const SizedBox(height: 8),
                _buildTrackCard(p, theme),
                SizedBox(height: verticalGap),
                SizedBox.square(dimension: playSize,
                  child: FittedBox(child: _buildPlayZone(p, theme))),
                SizedBox(height: verticalGap),
                _buildArcProgress(p, theme),
                const SizedBox(height: 12),
                _buildBottomPanel(p, theme),
                const SizedBox(height: 12),
                _buildMoodBar(),
                const SizedBox(height: 8),
              ]),
            ),
          ))),
        ]);
        }),
      );
    });
  }

  // ── Заголовок ──────────────────────────────────────────────────────
  Widget _buildHeader(PlayerProvider p) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        IconButton(tooltip: 'Бібліотека', onPressed: widget.onOpenLibrary,
          icon: const Icon(Icons.library_music_outlined, color: AppColors.gold, size: 22)),
        const Flexible(child: Column(children: [
          Text('VERBA STUDIO',
            style: TextStyle(color: AppColors.gold, fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 3)),
          Text('TABLET EDITION',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 9, letterSpacing: 3)),
        ])),
        IconButton(
          tooltip: 'Таймер сну',
          icon: Icon(p.sleepRemaining != null ? Icons.bedtime : Icons.bedtime_outlined,
            color: p.sleepRemaining != null ? AppColors.goldBright : AppColors.textSecondary),
          onPressed: () => _showSleepTimer(p),
        ),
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
          child: TextButton.icon(
            onPressed: widget.onOpenLibrary,
            icon: const Icon(Icons.library_music_outlined, color: AppColors.gold),
            label: const Text('Оберіть трек у бібліотеці', textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textPrimary, fontSize: 15)),
          ),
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
          Text(track.displayArtist.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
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
                onTap: p.isLoading ? null : p.currentTrack != null ? p.togglePlay : widget.onOpenLibrary,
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
                  child: Center(child: p.isLoading
                    ? const SizedBox.square(dimension: 30, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.goldBright))
                    : Icon(p.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 49, color: AppColors.textPrimary)),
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

  // The curved progress ornament and the slider use the same normalized
  // horizontal coordinate. The entire curve stays inside its own bounds.
  Widget _buildArcProgress(PlayerProvider p, MoodTheme theme) {
    final canSeek = p.currentTrack != null && p.duration > Duration.zero && !p.isLoading;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(_fmt(p.position), style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          if (p.sleepRemaining != null) Text('☾ ${(p.sleepRemaining!.inSeconds / 60).ceil()} хв',
            style: TextStyle(color: theme.glowColor, fontSize: 12)),
          Text(_fmt(p.duration), style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        ]),
        Semantics(
          slider: true, label: 'Позиція відтворення',
          value: '${(p.progress * 100).round()}%',
          onIncrease: canSeek ? () => p.seek(p.progress + .05) : null,
          onDecrease: canSeek ? () => p.seek(p.progress - .05) : null,
          child: LayoutBuilder(builder: (_, constraints) {
            final w = constraints.maxWidth;
            void seek(double dx) { if (canSeek && w > 24) p.seek(((dx - 12) / (w - 24)).clamp(0.0, 1.0)); }
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => seek(d.localPosition.dx),
              onHorizontalDragStart: (d) => seek(d.localPosition.dx),
              onHorizontalDragUpdate: (d) => seek(d.localPosition.dx),
              child: CustomPaint(
                painter: _ArcPainter(progress: p.progress, color: theme.glowColor),
                size: Size(w, 64),
              ),
            );
          }),
        ),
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
      height: 38,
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
                    fontSize: 11, fontWeight: active ? FontWeight.w700 : FontWeight.normal,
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
  const _ArcPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 24) return;
    Offset point(double t) => Offset(12 + (size.width - 24) * t,
      size.height - 13 - (size.height - 25) * sin(pi * t));
    Path pathTo(double end) {
      final path = Path()..moveTo(point(0).dx, point(0).dy);
      final count = max(1, (80 * end).ceil());
      for (var i = 1; i <= count; i++) {
        final p = point(end * i / count); path.lineTo(p.dx, p.dy);
      }
      return path;
    }
    Paint line(Color c, double width) => Paint()
      ..color = c ..strokeWidth = width ..style = PaintingStyle.stroke ..strokeCap = StrokeCap.round;
    canvas.drawPath(pathTo(1), line(Colors.white24, 2));
    final value = progress.clamp(0.0, 1.0);
    if (value > 0) {
      canvas.drawPath(pathTo(value), line(color.withOpacity(.30), 9)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      canvas.drawPath(pathTo(value), line(color, 3));
    }
    final thumb = point(value);
    canvas.drawCircle(thumb, 10, Paint()..color = color.withOpacity(.24));
    canvas.drawCircle(thumb, 5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.progress != progress || old.color != color;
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
        Text(icon, style: TextStyle(fontSize: 23, color: active ? color : AppColors.textSecondary)),
        const SizedBox(height: 3),
        Text(label, style: TextStyle(fontSize: 10, letterSpacing: 0.1,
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
