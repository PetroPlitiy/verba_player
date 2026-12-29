import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:just_audio/just_audio.dart';
import '../providers/player_provider.dart';
import '../theme/app_colors.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PlayerProvider>(builder: (_, p, __) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: SafeArea(child: Column(children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Column(children: [
              Text('VERBA STUDIO',
                style: TextStyle(color: AppColors.gold, fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 4)),
              SizedBox(height: 3),
              Text('НАЛАШТУВАННЯ',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 5)),
            ]),
          ),
          const Divider(color: AppColors.divider, height: 1),

          Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [

            // ── Відтворення ─────────────────────────────────
            _Section(title: 'ВІДТВОРЕННЯ', children: [
              _SwitchTile(
                icon: '⇌', label: 'Перемішати', sub: 'Випадковий порядок',
                value: p.isShuffled, onChanged: (_) => p.toggleShuffle(),
              ),
              const _Div(),
              _TapTile(
                icon: '↺', label: 'Повтор',
                sub: p.repeatMode == PlayerRepeatMode.none ? 'Вимкнено'
                   : p.repeatMode == PlayerRepeatMode.one  ? 'Повтор одного'
                   : 'Повтор всіх',
                onTap: p.cycleRepeat,
                trailing: _Badge(
                  text: p.repeatMode == PlayerRepeatMode.none ? 'ВИМК'
                      : p.repeatMode == PlayerRepeatMode.one  ? 'ОДИН' : 'ВСІ',
                  active: p.repeatMode != PlayerRepeatMode.none,
                ),
              ),
              const _Div(),
              _VolumeTile(p: p),
              const _Div(),
              _TapTile(
                icon: '☾', label: 'Таймер сну',
                sub: p.sleepRemaining == null ? 'Вимкнено' : '${(p.sleepRemaining!.inSeconds / 60).ceil()} хв залишилось',
                onTap: () => showModalBottomSheet<void>(context: context, builder: (ctx) => SafeArea(
                  child: ListView(shrinkWrap: true, children: [
                    for (final minutes in [15, 30, 45, 60, 90])
                      ListTile(title: Text('$minutes хвилин'), onTap: () { p.setSleepTimer(Duration(minutes: minutes)); Navigator.pop(ctx); }),
                    ListTile(title: const Text('Вимкнути'), onTap: () { p.setSleepTimer(null); Navigator.pop(ctx); }),
                  ]),
                )),
              ),
            ]),

            const SizedBox(height: 16),

            // ── Бібліотека ──────────────────────────────────
            _Section(title: 'БІБЛІОТЕКА', children: [
              _TapTile(
                icon: '➕', label: 'Додати треки',
                sub: 'Вибрати аудіофайли з пристрою',
                onTap: p.pickFiles,
              ),
              const _Div(),
              _InfoTile(icon: '♫', label: 'Треків у бібліотеці', value: '${p.library.length}'),
              const _Div(),
              _InfoTile(icon: '♥', label: 'Улюблених', value: '${p.favorites.length}'),
            ]),

            const SizedBox(height: 16),

            // ── Еквалайзер ──────────────────────────────────
            _Section(title: 'ЕКВАЛАЙЗЕР', children: [
              // Вмикач
              _SwitchTile(
                icon: '🎚', label: 'Еквалайзер',
                sub: p.eqEnabled ? 'Увімкнено' : 'Вимкнено',
                value: p.eqEnabled,
                onChanged: (v) => p.setEqEnabled(v),
              ),
              const _Div(),
              // Пресети
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Пресет',
                    style: TextStyle(color: AppColors.textPrimary, fontSize: 14)),
                  const SizedBox(height: 2),
                  const Text('Торкніться для застосування',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: EqPreset.values.map((preset) {
                    final active = p.eqPreset == preset;
                    return GestureDetector(
                      onTap: () => p.applyEqPreset(preset),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: active ? AppColors.gold.withOpacity(0.2) : const Color(0x0DFFFFFF),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: active ? AppColors.gold : AppColors.goldBorder,
                            width: active ? 1.5 : 0.6,
                          ),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(preset.icon, style: const TextStyle(fontSize: 14)),
                          const SizedBox(width: 6),
                          Text(preset.nameUa,
                            style: TextStyle(
                              color: active ? AppColors.goldBright : AppColors.textPrimary,
                              fontSize: 12,
                              fontWeight: active ? FontWeight.w700 : FontWeight.normal,
                            )),
                        ]),
                      ),
                    );
                  }).toList()),
                ]),
              ),
              const _Div(),
              // Смуги еквалайзера
              if (p.eqEnabled && p.eqReady) _EqBands(p: p),
              if (p.eqEnabled && !p.eqReady) const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Відкрийте аудіотрек, щоб активувати смуги еквалайзера.',
                  style: TextStyle(color: AppColors.textSecondary)),
              ),
            ]),

            const SizedBox(height: 16),

            // ── Про додаток ─────────────────────────────────
            _Section(title: 'ПРО ДОДАТОК', children: [
              _aboutHeader(),
              const _Div(),
              _InfoTile(icon: '📱', label: 'Назва',     value: 'Verba Player'),
              const _Div(),
              _InfoTile(icon: '🔖', label: 'Версія',    value: '2.0.0 Tablet'),
              const _Div(),
              _InfoTile(icon: '🏢', label: 'Розробник', value: 'Verba Studio'),
              const _Div(),
              _InfoTile(icon: '📅', label: 'Рік',       value: '2026'),
              const _Div(),
              _InfoTile(icon: '⚙️', label: 'Платформа', value: 'Flutter / Android'),
              const _Div(),
              _InfoTile(icon: '🎵', label: 'Аудіо',     value: 'just_audio 0.9.40'),
              const _Div(),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Text(
                  '© 2026 Verba Studio. Всі права захищені.\n'
                  'Verba Player — безкоштовний музичний плеєр\n'
                  'з преміальним золотим дизайном для планшета.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 11, height: 1.7),
                  textAlign: TextAlign.center,
                ),
              ),
            ]),

            const SizedBox(height: 24),
          ])),
        ])),
      );
    });
  }

  Widget _aboutHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        Container(
          width: 56, height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: AppColors.gold.withOpacity(0.4), blurRadius: 16)],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset('assets/icon.png', fit: BoxFit.cover),
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Verba Player',
            style: TextStyle(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w700)),
          SizedBox(height: 3),
          Text('Золотий музичний плеєр',
            style: TextStyle(color: AppColors.gold, fontSize: 12)),
          SizedBox(height: 2),
          Text('Версія 2.0.0 Tablet',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        ])),
      ]),
    );
  }
}

// ── Смуги еквалайзера ─────────────────────────────────────────────
class _EqBands extends StatelessWidget {
  final PlayerProvider p;
  const _EqBands({required this.p});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AndroidEqualizerParameters>(
      future: p.equalizerParameters,
      builder: (ctx, snap) {
        if (snap.hasError) return const Padding(
          padding: EdgeInsets.all(16), child: Text('Еквалайзер недоступний.',
            style: TextStyle(color: AppColors.textSecondary)),
        );
        if (!snap.hasData) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: SizedBox(
              width: 20, height: 20,
              child: CircularProgressIndicator(strokeWidth: 1.5, color: AppColors.gold),
            )),
          );
        }
        final params = snap.data!;
        final bands = params.bands;
        final minDb = params.minDecibels;
        final maxDb = params.maxDecibels;

        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Column(children: [
            // Позначки дБ
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('${maxDb.toStringAsFixed(0)} дБ',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 9)),
              const Text('Смуги частот',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 9, letterSpacing: 1)),
              Text('${minDb.toStringAsFixed(0)} дБ',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 9)),
            ]),
            const SizedBox(height: 8),
            SizedBox(
              height: 120,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: bands.asMap().entries.map((e) {
                  final i = e.key;
                  final band = e.value;
                  final freqLabel = _freqLabel(band.centerFrequency.toInt());
                  return Expanded(child: StreamBuilder<double>(
                    stream: band.gainStream,
                    builder: (_, gainSnap) {
                      final gain = gainSnap.data ?? 0.0;
                      return _BandSlider(
                        label: freqLabel,
                        gain: gain,
                        min: minDb,
                        max: maxDb,
                        onChanged: (v) => p.setBandGain(i, v),
                      );
                    },
                  ));
                }).toList(),
              ),
            ),
          ]),
        );
      },
    );
  }

  String _freqLabel(int hz) {
    if (hz >= 1000) return '${hz ~/ 1000}к';
    return '$hz';
  }
}

class _BandSlider extends StatelessWidget {
  final String label;
  final double gain;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  const _BandSlider({required this.label, required this.gain, required this.min, required this.max, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text('${gain >= 0 ? '+' : ''}${gain.toStringAsFixed(0)}',
        style: const TextStyle(color: AppColors.gold, fontSize: 9)),
      Expanded(
        child: RotatedBox(
          quarterTurns: 3,
          child: SliderTheme(
            data: SliderThemeData(
              activeTrackColor: AppColors.gold,
              inactiveTrackColor: AppColors.trackInactive,
              thumbColor: AppColors.goldBright,
              overlayColor: AppColors.goldGlow,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              trackHeight: 2,
            ),
            child: Slider(
              value: gain.clamp(min, max),
              min: min, max: max,
              onChanged: onChanged,
            ),
          ),
        ),
      ),
      Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 9)),
    ]);
  }
}

// ── Загальні компоненти ───────────────────────────────────────────
class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 4),
        child: Text(title,
          style: const TextStyle(color: AppColors.gold, fontSize: 10, letterSpacing: 3, fontWeight: FontWeight.w700)),
      ),
      Container(
        decoration: BoxDecoration(
          color: const Color(0x0DFFFFFF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.goldBorder, width: 0.8),
        ),
        child: Column(children: children),
      ),
    ]);
  }
}

class _Div extends StatelessWidget {
  const _Div();
  @override
  Widget build(BuildContext context) =>
      const Divider(color: AppColors.divider, height: 0.5, indent: 16);
}

class _SwitchTile extends StatelessWidget {
  final String icon, label, sub;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SwitchTile({required this.icon, required this.label, required this.sub, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(children: [
        Text(icon, style: const TextStyle(fontSize: 20, color: AppColors.textSecondary)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: AppColors.textPrimary, fontSize: 14)),
          Text(sub,   style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        ])),
        Switch(value: value, onChanged: onChanged,
          activeColor: AppColors.gold, activeTrackColor: AppColors.goldFaint),
      ]),
    );
  }
}

class _TapTile extends StatelessWidget {
  final String icon, label, sub;
  final VoidCallback onTap;
  final Widget? trailing;
  const _TapTile({required this.icon, required this.label, required this.sub, required this.onTap, this.trailing});

  @override
  Widget build(BuildContext context) {
    return InkWell(onTap: onTap, child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Text(icon, style: const TextStyle(fontSize: 20, color: AppColors.textSecondary)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: AppColors.textPrimary, fontSize: 14)),
          Text(sub,   style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        ])),
        trailing ?? const Icon(Icons.chevron_right, color: AppColors.textSecondary, size: 18),
      ]),
    ));
  }
}

class _InfoTile extends StatelessWidget {
  final String icon, label, value;
  const _InfoTile({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(children: [
        Text(icon, style: const TextStyle(fontSize: 18, color: AppColors.textSecondary)),
        const SizedBox(width: 14),
        Expanded(child: Text(label, style: const TextStyle(color: AppColors.textPrimary, fontSize: 14))),
        Text(value, style: const TextStyle(color: AppColors.gold, fontSize: 13, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _VolumeTile extends StatelessWidget {
  final PlayerProvider p;
  const _VolumeTile({required this.p});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('🔊', style: TextStyle(fontSize: 20, color: AppColors.textSecondary)),
          const SizedBox(width: 14),
          const Expanded(child: Text('Гучність',
            style: TextStyle(color: AppColors.textPrimary, fontSize: 14))),
          Text('${(p.volume * 100).round()}%',
            style: const TextStyle(color: AppColors.gold, fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
        SliderTheme(
          data: const SliderThemeData(
            activeTrackColor: AppColors.gold,
            inactiveTrackColor: AppColors.trackInactive,
            thumbColor: AppColors.gold,
            overlayColor: AppColors.goldGlow,
            thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
            trackHeight: 2.5,
          ),
          child: Slider(value: p.volume, onChanged: p.setVolume),
        ),
      ]),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final bool active;
  const _Badge({required this.text, required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: active ? AppColors.goldFaint : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active ? AppColors.gold : AppColors.textSecondary.withOpacity(0.3)),
      ),
      child: Text(text,
        style: TextStyle(
          color: active ? AppColors.gold : AppColors.textSecondary,
          fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 1)),
    );
  }
}
