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
  late AnimationController _pulseController;
  double _progress = 0.0;
  String _status = 'INITIALIZING VAULT';
  bool _needsRetry = false;
  bool _needsAuth = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _runBootSequence();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _runBootSequence() async {
    if (!mounted) return;
    setState(() {
      _needsRetry = false;
      _needsAuth = false;
      _progress = 0.15;
      _status = 'INITIALIZING VAULT';
    });

    try {
      await VoidStore.init();
      await PreferencesStore.init();
      if (!mounted) return;

      setState(() {
        _progress = 0.50;
        _status = 'LOADING NEURAL ENGINE';
      });

      try {
        await EmbeddingService.init();
      } catch (e) {
        debugPrint('Splash: EmbeddingService init skipped: $e');
      }
      if (!mounted) return;

      setState(() {
        _progress = 0.85;
        _status = 'VERIFYING INTEGRITY';
      });
      await Future.delayed(const Duration(milliseconds: 220));
      if (!mounted) return;

      final isLocked = await SecurityService.isLockEnabled();
      if (isLocked) {
        setState(() {
          _needsAuth = true;
          _status = 'AUTHENTICATION REQUIRED';
        });
        final ok = await SecurityService.authenticate();
        if (!mounted) return;
        if (!ok) {
          setState(() {
            _needsRetry = true;
            _status = 'VAULT LOCKED';
          });
          return;
        }
      }

      setState(() {
        _progress = 1.0;
        _status = 'VAULT ONLINE';
      });
      await Future.delayed(const Duration(milliseconds: 200));
      if (!mounted) return;

      final doneOnboarding = PreferencesStore.isOnboardingComplete;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 420),
          pageBuilder: (_, _, _) =>
              doneOnboarding ? const HomeScreen() : const OnboardingScreen(),
          transitionsBuilder: (_, anim, _, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _needsRetry = true;
        _status = 'INITIALIZATION FAILED';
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
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
          child: Column(
            children: [
              const Spacer(flex: 2),
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, _) {
                  final glow = 0.08 + (_pulseController.value * 0.10);
                  return Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: theme.bgCard,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: theme.accent.withValues(alpha: 0.45),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: theme.accent.withValues(alpha: glow),
                          blurRadius: 32,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: Center(
                      child: CustomPaint(
                        size: const Size(42, 42),
                        painter: _VoidEmblemPainter(
                          primary: theme.accent,
                          secondary: theme.saffron,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),
              NothingDotMatrixText(
                'VOIDSPACE',
                dotSize: 3.0,
                dotSpacing: 1.0,
                charSpacing: 4.5,
                color: theme.textPrimary,
              ),
              const SizedBox(height: 10),
              Text(
                'Quiet offline knowledge vault',
                style: theme.bodyStyle(
                  fontSize: 14,
                  color: theme.textSecondary,
                ),
              ),
              const Spacer(flex: 2),
              if (_needsRetry)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _runBootSequence,
                    icon: Icon(
                      _needsAuth ? Icons.fingerprint_rounded : Icons.refresh_rounded,
                      size: 18,
                    ),
                    label: Text(_needsAuth ? 'Unlock Vault' : 'Retry'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor:
                          theme.isDark ? Colors.black : Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                )
              else
                Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: _progress,
                        minHeight: 3,
                        backgroundColor: theme.borderSubtle,
                        valueColor: AlwaysStoppedAnimation<Color>(theme.accent),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _status,
                      style: theme.monoStyle(
                        fontSize: 10.5,
                        color: theme.textTertiary,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _VoidEmblemPainter extends CustomPainter {
  final Color primary;
  final Color secondary;

  _VoidEmblemPainter({required this.primary, required this.secondary});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerPaint = Paint()
      ..color = primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    final innerPaint = Paint()
      ..color = secondary
      ..style = PaintingStyle.fill;

    // Outer architectural diamond
    final path = Path()
      ..moveTo(center.dx, 2)
      ..lineTo(size.width - 2, center.dy)
      ..lineTo(center.dx, size.height - 2)
      ..lineTo(2, center.dy)
      ..close();
    canvas.drawPath(path, outerPaint);

    // Inner core circle
    canvas.drawCircle(center, 5.5, innerPaint);
  }

  @override
  bool shouldRepaint(covariant _VoidEmblemPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.secondary != secondary;
}
