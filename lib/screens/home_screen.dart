import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'verba_player_screen.dart';
import 'library_screen.dart';
import 'queue_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _idx = 0;

  final _screens = const [
    VerbaPlayerScreen(),
    LibraryScreen(),
    QueueScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: IndexedStack(index: _idx, children: _screens),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.tabBar,
          border: Border(top: BorderSide(color: AppColors.goldBorder, width: 0.8)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(children: [
              _Tab(icon: '🌳', label: 'Плеєр',        index: 0, cur: _idx, onTap: _go),
              _Tab(icon: '♫',  label: 'Треки',       index: 1, cur: _idx, onTap: _go),
              _Tab(icon: '★',  label: 'Черга',       index: 2, cur: _idx, onTap: _go),
              _Tab(icon: '⚙',  label: 'Налаштування',index: 3, cur: _idx, onTap: _go),
            ]),
          ),
        ),
      ),
    );
  }

  void _go(int i) => setState(() => _idx = i);
}

class _Tab extends StatelessWidget {
  final String icon;
  final String label;
  final int index;
  final int cur;
  final void Function(int) onTap;

  const _Tab({required this.icon, required this.label, required this.index, required this.cur, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final active = index == cur;
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(index),
        behavior: HitTestBehavior.opaque,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(icon, style: TextStyle(fontSize: 20, color: active ? AppColors.goldBright : AppColors.textSecondary)),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(
            fontSize: 9, letterSpacing: 0.8,
            color: active ? AppColors.gold : AppColors.textSecondary,
            fontWeight: active ? FontWeight.w700 : FontWeight.normal,
          )),
          const SizedBox(height: 3),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: active ? 18 : 0, height: 2,
            decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(1)),
          ),
        ]),
      ),
    );
  }
}
