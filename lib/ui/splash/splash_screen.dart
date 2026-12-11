import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../data/stores/preferences_store.dart';
import '../../data/stores/void_store.dart';
import '../../services/embedding_service.dart';
import '../../services/security_service.dart';
import '../home/home_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../theme/void_theme.dart';
import '../widgets/nothing_widgets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _orbController;
  double _progress = 0.0;
  String _status = 'INITIALIZING VAULT';
  bool _needsRetry = false;
  bool _needsAuth = false;

  bool _hiveReady = false;
  bool _prefsReady = false;
  bool _neuralReady = false;
  bool _authReady = false;

  @override
  void initState() {
    super.initState();
    _orbController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _runBootSequence();
  }

  @override
  void dispose() {
    _orbController.dispose();
    super.dispose();
  }

  Future<void> _runBootSequence() async {
    if (!mounted) return;
    setState(() {
      _needsRetry = false;
      _needsAuth = false;
      _hiveReady = false;
      _prefsReady = false;
      _neuralReady = false;
      _authReady = false;
      _progress = 0.12;
      _status = 'INITIALIZING VAULT';
    });

    try {
      await VoidStore.init();
      if (!mounted) return;
      setState(() {
        _hiveReady = true;
        _progress = 0.32;
      });

      await PreferencesStore.init();
      if (!mounted) return;
      setState(() {
        _prefsReady = true;
        _progress = 0.52;
        _status = 'LOADING NEURAL ENGINE';
      });

      try {
        await EmbeddingService.init();
        _neuralReady = true;
      } catch (e) {
        debugPrint('Splash: EmbeddingService init skipped: $e');
      }
      if (!mounted) return;

      setState(() {
        _progress = 0.80;
        _status = 'VERIFYING INTEGRITY';
      });
      await Future.delayed(const Duration(milliseconds: 180));
      if (!mounted) return;

      final isLocked = await SecurityService.isLockEnabled();
      if (isLocked) {
        setState(() {
          _needsAuth = true;
          _status = 'AUTH REQUIRED';
        });
        final ok = await SecurityService.authenticate();
        if (!mounted) return;
        if (!ok) {
          _orbController.stop();
          setState(() {
            _needsRetry = true;
            _status = 'VAULT LOCKED';
          });
          return;
        }
      }

      setState(() {
        _authReady = true;
        _progress = 1.0;
        _status = 'VAULT ONLINE';
      });
      await Future.delayed(const Duration(milliseconds: 180));
      if (!mounted) return;

      final doneOnboarding = PreferencesStore.isOnboardingComplete;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 300),
          pageBuilder: (_, _, _) =>
              doneOnboarding ? const HomeScreen() : const OnboardingScreen(),
          transitionsBuilder: (_, anim, _, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      _orbController.stop();
      setState(() {
        _needsRetry = true;
        _status = 'INIT FAILED';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);

    return Scaffold(
      backgroundColor: theme.bgPrimary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top telemetry bar
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.accent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'VOIDSPACE // BOOT',
                    style: theme.monoStyle(
                      fontSize: 10.5,
                      color: theme.textTertiary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'V1.1.0',
                    style: theme.monoStyle(
                      fontSize: 10.5,
                      color: theme.textMuted,
                    ),
                  ),
                ],
              ),

              const Spacer(flex: 2),

              // Unboxed Glyph Orbital Ring + Dot-Matrix Wordmark
              Center(
                child: AnimatedBuilder(
                  animation: _orbController,
                  builder: (context, _) {
                    return CustomPaint(
                      size: const Size(84, 84),
                      painter: _BootOrbPainter(
                        progress: _orbController.value,
                        paused: _needsRetry,
                        baseColor: theme.textPrimary,
                        mutedColor: theme.borderMedium,
                        accentColor: theme.accent,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 36),
              Center(
                child: NothingDotMatrixText(
                  'VOIDSPACE',
                  dotSize: 3.3,
                  dotSpacing: 1.1,
                  charSpacing: 4.5,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  'Offline knowledge vault',
                  style: theme.bodyStyle(
                    fontSize: 14,
                    color: theme.textTertiary,
                  ),
                ),
              ),

              const Spacer(flex: 2),

              // Diagnostic boot checklist
              _BootLine(
                theme: theme,
                index: '01',
                label: 'HIVE STORAGE',
                ready: _hiveReady,
              ),
              const SizedBox(height: 6),
              _BootLine(
                theme: theme,
                index: '02',
                label: 'PREFERENCES',
                ready: _prefsReady,
              ),
              const SizedBox(height: 6),
              _BootLine(
                theme: theme,
                index: '03',
                label: 'NEURAL ENGINE',
                ready: _neuralReady,
              ),
              const SizedBox(height: 6),
              _BootLine(
                theme: theme,
                index: '04',
                label: 'SECURITY',
                ready: _authReady,
              ),
              const SizedBox(height: 20),

              if (_needsRetry) ...[
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      _orbController.repeat();
                      _runBootSequence();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          _needsAuth ? theme.textPrimary : theme.accent,
                      foregroundColor:
                          _needsAuth ? theme.bgPrimary : Colors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      _needsAuth ? 'UNLOCK VAULT' : 'RETRY BOOT',
                      style: theme.monoStyle(
                        fontSize: 12,
                        color: _needsAuth ? theme.bgPrimary : Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    '[$_status]',
                    style: theme.monoStyle(
                      fontSize: 10.5,
                      color: theme.accent,
                    ),
                  ),
                ),
              ] else ...[
                NothingSegmentedBar(
                  progress: _progress,
                  segments: 24,
                  height: 8,
                  fillColor: theme.textPrimary,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      '[$_status]',
                      style: theme.monoStyle(
                        fontSize: 10.5,
                        color: theme.textTertiary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${(_progress * 100).round()}%',
                      style: theme.monoStyle(
                        fontSize: 10.5,
                        color: theme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BootLine extends StatelessWidget {
  final VoidTheme theme;
  final String index;
  final String label;
  final bool ready;

  const _BootLine({
    required this.theme,
    required this.index,
    required this.label,
    required this.ready,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '$index  $label',
          style: theme.monoStyle(
            fontSize: 10.5,
            color: ready ? theme.textSecondary : theme.textMuted,
          ),
        ),
        const Spacer(),
        Text(
          ready ? '[OK]' : '[..]',
          style: theme.monoStyle(
            fontSize: 10.5,
            color: ready ? theme.textPrimary : theme.textMuted,
          ),
        ),
      ],
    );
  }
}

class _BootOrbPainter extends CustomPainter {
  final double progress;
  final bool paused;
  final Color baseColor;
  final Color mutedColor;
  final Color accentColor;

  _BootOrbPainter({
    required this.progress,
    required this.paused,
    required this.baseColor,
    required this.mutedColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    const dotCount = 20;

    if (paused) {
      for (int i = 0; i < dotCount; i++) {
        final angle = (2 * math.pi * i) / dotCount - math.pi / 2;
        final pos = Offset(
          center.dx + radius * math.cos(angle),
          center.dy + radius * math.sin(angle),
        );
        canvas.drawCircle(pos, 2.2, Paint()..color = accentColor);
      }
      canvas.drawCircle(center, 4.0, Paint()..color = accentColor);
      return;
    }

    final head = (progress * dotCount) % dotCount;
    for (int i = 0; i < dotCount; i++) {
      final angle = (2 * math.pi * i) / dotCount - math.pi / 2;
      final pos = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      final dist = (head - i + dotCount) % dotCount;
      if (dist < 1.0) {
        canvas.drawCircle(pos, 3.2, Paint()..color = accentColor);
      } else if (dist < 6.0) {
        final alpha = 1.0 - (dist / 6.0) * 0.78;
        canvas.drawCircle(
          pos,
          2.4,
          Paint()..color = baseColor.withValues(alpha: alpha),
        );
      } else {
        canvas.drawCircle(pos, 1.6, Paint()..color = mutedColor);
      }
    }
    canvas.drawCircle(center, 3.0, Paint()..color = mutedColor);
  }

  @override
  bool shouldRepaint(covariant _BootOrbPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.paused != paused;
}
