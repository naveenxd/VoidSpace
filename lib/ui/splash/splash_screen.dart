import 'package:flutter/material.dart';

import '../../data/stores/preferences_store.dart';
import '../../data/stores/void_store.dart';
import '../../services/model_manager.dart';
import '../../services/security_service.dart';
import '../kit/widgets.dart';
import '../onboarding/onboarding_screen.dart';
import '../shell/app_shell.dart';
import '../theme/vs_theme.dart';
import '../vault/about_screen.dart';

enum _Gate { opening, locked, failed }

/// Opens the database, then either unlocks, onboards or goes to Stream.
/// A failed fingerprint check waits here with an Unlock button.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.autoStart = true, this.showLocked = false});
  final bool autoStart;

  /// Screenshot preview of the lock gate.
  final bool showLocked;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final _drop = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  late _Gate _gate = widget.showLocked ? _Gate.locked : _Gate.opening;

  @override
  void initState() {
    super.initState();
    if (widget.autoStart) _open();
  }

  @override
  void dispose() {
    _drop.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    setState(() => _gate = _Gate.opening);
    try {
      await VoidStore.init();
      await PreferencesStore.init();
      await ModelManager.instance.refresh();
    } catch (_) {
      if (mounted) setState(() => _gate = _Gate.failed);
      return;
    }
    if (await SecurityService.isLockEnabled()) {
      await _unlock();
    } else {
      _enter();
    }
  }

  Future<void> _unlock() async {
    final ok = await SecurityService.authenticate();
    if (!mounted) return;
    ok ? _enter() : setState(() => _gate = _Gate.locked);
  }

  void _enter() {
    if (!mounted) return;
    final next = PreferencesStore.isOnboardingComplete ? const AppShell() : const OnboardingScreen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, _, _) => next,
        transitionsBuilder: (_, a, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final curve = CurvedAnimation(parent: _drop, curve: Curves.easeOutBack);
    return Scaffold(
      backgroundColor: vs.ground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                const Spacer(flex: 3),
                AnimatedBuilder(
                  animation: curve,
                  builder: (_, child) => Opacity(
                    opacity: _drop.value.clamp(0, 1),
                    child: Transform.translate(offset: Offset(0, -24 * (1 - curve.value)), child: child),
                  ),
                  child: const VsMark(size: 88),
                ),
                const SizedBox(height: 28),
                Text('VoidSpace', style: VsType.hero(vs.ink).copyWith(fontSize: 44)),
                const SizedBox(height: 8),
                Text('Drop it in. Recall it later.', style: VsType.body(vs.slate)),
                const Spacer(flex: 4),
                if (_gate == _Gate.locked) ...[
                  Icon(Icons.lock_outline_rounded, color: vs.slate),
                  const SizedBox(height: 10),
                  Text('VoidSpace is locked', style: VsType.label(vs.ink).copyWith(fontSize: 16)),
                  const SizedBox(height: 18),
                  VsButton(label: 'Unlock', icon: Icons.fingerprint_rounded, expand: true, onPressed: _unlock),
                ] else if (_gate == _Gate.failed) ...[
                  Text(
                    'The vault could not be opened. Free some storage space, then try again.',
                    textAlign: TextAlign.center,
                    style: VsType.body(vs.slate),
                  ),
                  const SizedBox(height: 18),
                  VsButton(label: 'Try again', expand: true, onPressed: _open),
                ] else
                  const SizedBox(height: 50),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
