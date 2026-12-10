import 'package:flutter/material.dart';

import '../../data/stores/preferences_store.dart';
import '../../data/stores/void_store.dart';
import '../../services/model_manager.dart';
import '../../services/security_service.dart';
import '../kit/widgets.dart';
import '../onboarding/onboarding_screen.dart';
import '../index/index_screen.dart';
import '../theme/vs_theme.dart';

enum _Gate { opening, locked, failed }

/// Opens the database, then unlocks, onboards or goes to the index.
/// The field's rule draws across while it opens and stays where the
/// index's field will be.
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
  late final _drop = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();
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
    final next = PreferencesStore.isOnboardingComplete ? const IndexScreen() : const OnboardingScreen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 220),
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
    final line = CurvedAnimation(parent: _drop, curve: Curves.easeInOutCubic);
    return Scaffold(
      backgroundColor: vs.paper,
      body: Padding(
        padding: EdgeInsets.fromLTRB(VsGrid.margin, MediaQuery.of(context).padding.top + 48, VsGrid.margin, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 14),
              child: Text(_gate == _Gate.locked ? 'Locked' : 'VoidSpace', style: VsType.field(_gate == _Gate.opening ? vs.grey : vs.ink)),
            ),
            AnimatedBuilder(
              animation: line,
              builder: (_, _) => Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: line.value,
                  child: Container(height: 2, color: vs.ink),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (_gate == _Gate.locked) ...[
              Text('Fingerprint or screen lock to open.', style: VsType.body(vs.grey)),
              const SizedBox(height: 22),
              Align(
                alignment: Alignment.centerLeft,
                child: Block('Unlock', onTap: _unlock),
              ),
            ] else if (_gate == _Gate.failed) ...[
              Text('The vault didn’t open. Free some storage, then try again.', style: VsType.body(vs.grey)),
              const SizedBox(height: 22),
              Align(
                alignment: Alignment.centerLeft,
                child: Block('Try again', onTap: _open),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
