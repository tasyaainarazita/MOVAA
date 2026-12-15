import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/monitor_controller.dart';
import '../overlays/overlays.dart';
import '../routes.dart';
import '../theme/mova_colors.dart';
import 'tabs/home_screen.dart';
import 'tabs/journal_screen.dart';
import 'tabs/profile_screen.dart';

/// Shell bottom-navigation 3 tab: Beranda, Riwayat, Profil.
///
/// Live Correction kini menjadi halaman detail yang dibuka dari Beranda, dan
/// Komunitas/Peringkat dibuka dari Profil — bukan tab tersendiri.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  StreamSubscription<MonitorEvent>? _eventSub;
  bool _alertOpen = false;
  bool _breakSheetOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _eventSub = context.read<MonitorController>().events.listen(_onEvent);
    });
  }

  void _openCorrection() => Navigator.of(context).pushNamed(Routes.correction);

  Future<void> _onEvent(MonitorEvent e) async {
    if (!mounted) return;
    switch (e.type) {
      case MonitorEventType.correction:
        if (_alertOpen) return;
        _alertOpen = true;
        await MovaOverlays.postureAlert(
          context,
          level: e.evaluation.alertLevel,
          onSnooze: () => context.read<MonitorController>().snoozeAlerts(),
        );
        _alertOpen = false;
        break;
      case MonitorEventType.breakReminder:
        if (_breakSheetOpen) return;
        _breakSheetOpen = true;
        await MovaOverlays.breakReminder(context);
        _breakSheetOpen = false;
        break;
    }
  }

  @override
  void dispose() {
    _eventSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onOpenCorrection: _openCorrection),
      const JournalScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: _MovaBottomBar(
        index: _index,
        onChanged: (i) => setState(() => _index = i),
      ),
    );
  }
}

class _MovaBottomBar extends StatelessWidget {
  const _MovaBottomBar({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const _items = <(IconData, IconData, String)>[
    (Icons.home_outlined, Icons.home_rounded, 'Beranda'),
    (Icons.insights_outlined, Icons.insights_rounded, 'Riwayat'),
    (Icons.person_outline, Icons.person_rounded, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: MovaColors.surface,
        border: Border(top: BorderSide(color: MovaColors.divider)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: List.generate(_items.length, (i) {
              final active = i == index;
              final item = _items[i];
              return Expanded(
                child: InkWell(
                  onTap: () => onChanged(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        active ? item.$2 : item.$1,
                        size: 25,
                        color:
                            active ? MovaColors.charcoal : MovaColors.textFaint,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.$3,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight:
                              active ? FontWeight.w700 : FontWeight.w500,
                          color: active
                              ? MovaColors.charcoal
                              : MovaColors.textFaint,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
