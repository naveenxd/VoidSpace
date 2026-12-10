import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../services/haptic_service.dart';
import '../capture/capture_sheet.dart';
import '../recall/recall_screen.dart';
import '../stream/stream_screen.dart';
import '../theme/vs_theme.dart';
import '../vault/vault_screen.dart';
import '../vault_model.dart';

/// The three places: Stream, Recall, Vault. Each keeps its own state.
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  late int _tab = widget.initialTab;
  static const _launch = MethodChannel('in.devh.voidx/launch');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkLaunchAction());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<VaultModel>().refresh();
      _checkLaunchAction();
    }
  }

  /// Android "New note" shortcut opens the Drop sheet on Stream.
  Future<void> _checkLaunchAction() async {
    try {
      final action = await _launch.invokeMethod<String>('takeAction');
      if (action == 'quick_note' && mounted) {
        setState(() => _tab = 0);
        openCapture(context);
      }
    } on MissingPluginException {
      // Not Android.
    } catch (_) {}
  }

  void _go(int i) {
    if (i == _tab) return;
    HapticService.selection();
    context.read<VaultModel>().clearSelection();
    setState(() => _tab = i);
  }

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final vault = context.watch<VaultModel>();
    return PopScope(
      canPop: _tab == 0 && !vault.selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (vault.selecting) {
          vault.clearSelection();
        } else {
          setState(() => _tab = 0);
        }
      },
      child: Scaffold(
        backgroundColor: vs.ground,
        body: IndexedStack(index: _tab, children: [
          StreamScreen(onAsk: () => _go(1)),
          const RecallScreen(),
          const VaultScreen(),
        ]),
        bottomNavigationBar: _NavBar(index: _tab, onTap: _go),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  static const _items = [
    (Icons.timeline_rounded, 'Stream'),
    (Icons.manage_search_rounded, 'Recall'),
    (Icons.inventory_2_outlined, 'Vault'),
  ];

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Container(
      decoration: BoxDecoration(color: vs.sheet, border: Border(top: BorderSide(color: vs.rule))),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      child: SizedBox(
        height: 68,
        child: Row(children: [
          for (var i = 0; i < _items.length; i++)
            Expanded(
              child: Semantics(
                selected: i == index,
                button: true,
                label: _items[i].$2,
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      width: i == index ? 56 : 40,
                      height: 30,
                      decoration: BoxDecoration(
                        color: i == index ? vs.signalWash : Colors.transparent,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(_items[i].$1, size: 22, color: i == index ? vs.signal : vs.slate),
                    ),
                    const SizedBox(height: 4),
                    Text(_items[i].$2, style: VsType.meta(i == index ? vs.ink : vs.slate).copyWith(fontWeight: i == index ? FontWeight.w700 : FontWeight.w500)),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
