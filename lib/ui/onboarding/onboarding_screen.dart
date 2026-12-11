import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/stores/preferences_store.dart';
import '../../services/haptic_service.dart';
import '../home/home_screen.dart';
import '../theme/void_theme.dart';
import '../widgets/nothing_widgets.dart';
import '../widgets/tactile_pressable.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  final TextEditingController _nameController = TextEditingController();
  int _currentPage = 0;
  String? _avatarPath;

  static const int _totalPages = 4;

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    HapticService.light();
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked != null && mounted) {
        setState(() => _avatarPath = picked.path);
        await PreferencesStore.setUserProfilePicture(picked.path);
      }
    } catch (_) {}
  }

  Future<void> _finishOnboarding() async {
    HapticService.success();
    final name = _nameController.text.trim();
    if (name.isNotEmpty) {
      await PreferencesStore.setUserName(name);
    }
    await PreferencesStore.completeOnboarding();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 360),
        pageBuilder: (_, _, _) => const HomeScreen(),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  void _nextPage() {
    HapticService.light();
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);

    return Scaffold(
      backgroundColor: theme.bgPrimary,
      body: SafeArea(
        child: Column(
          children: [
            // Nothing OS Step Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 8),
              child: Row(
                children: [
                  Row(
                    children: List.generate(_totalPages, (index) {
                      final active = index == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.only(right: 6),
                        width: active ? 24 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: active ? theme.accent : theme.borderMedium,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const Spacer(),
                  if (_currentPage < _totalPages - 1)
                    TextButton(
                      onPressed: () {
                        HapticService.light();
                        _pageController.animateToPage(
                          _totalPages - 1,
                          duration: const Duration(milliseconds: 360),
                          curve: Curves.easeOutCubic,
                        );
                      },
                      child: Text(
                        'SKIP',
                        style: theme.monoStyle(
                          fontSize: 11,
                          color: theme.textTertiary,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                children: [
                  _NothingStep(
                    theme: theme,
                    dotTitle: 'CAPTURE',
                    headline: 'One quiet vault\nfor everything.',
                    description:
                        'Save links, quick thoughts, images, and PDFs without folders or cloud clutter.',
                    icon: Icons.layers_outlined,
                    metaLeft: 'LOCAL STORAGE',
                    metaRight: '01 / 04',
                  ),
                  _NothingStep(
                    theme: theme,
                    dotTitle: 'OFFLINE',
                    headline: 'Yours alone.\nZero cloud.',
                    description:
                        'Everything lives on your device. Lock with biometrics and export JSON backups anytime.',
                    icon: Icons.fingerprint_rounded,
                    metaLeft: 'BIOMETRIC READY',
                    metaRight: '02 / 04',
                  ),
                  _NothingStep(
                    theme: theme,
                    dotTitle: 'NEURAL',
                    headline: 'Search by meaning,\nnot exact words.',
                    description:
                        'On-device ONNX embeddings connect related notes, links, and files automatically.',
                    icon: Icons.auto_awesome_outlined,
                    metaLeft: 'ON-DEVICE AI',
                    metaRight: '03 / 04',
                  ),
                  _PersonalizeStep(
                    theme: theme,
                    nameController: _nameController,
                    avatarPath: _avatarPath,
                    onPickAvatar: _pickAvatar,
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: TactilePressable(
                onTap: _nextPage,
                pressedScale: 0.97,
                child: Container(
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    color: _currentPage == _totalPages - 1
                        ? theme.accent
                        : theme.textPrimary,
                    borderRadius: BorderRadius.circular(27),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _currentPage == _totalPages - 1
                            ? 'ENTER VOIDSPACE'
                            : 'CONTINUE',
                        style: theme.monoStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _currentPage == _totalPages - 1
                              ? Colors.white
                              : theme.bgPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: _currentPage == _totalPages - 1
                            ? Colors.white
                            : theme.bgPrimary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NothingStep extends StatelessWidget {
  final VoidTheme theme;
  final String dotTitle;
  final String headline;
  final String description;
  final IconData icon;
  final String metaLeft;
  final String metaRight;

  const _NothingStep({
    required this.theme,
    required this.dotTitle,
    required this.headline,
    required this.description,
    required this.icon,
    required this.metaLeft,
    required this.metaRight,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NothingCard(
            showDotGrid: true,
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: theme.accent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      metaLeft,
                      style: theme.monoStyle(
                        fontSize: 10,
                        color: theme.textTertiary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      metaRight,
                      style: theme.monoStyle(
                        fontSize: 10,
                        color: theme.textTertiary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.bgSurface,
                      border: Border.all(color: theme.borderMedium),
                    ),
                    child: Icon(icon, size: 28, color: theme.textPrimary),
                  ),
                ),
                const SizedBox(height: 28),
                NothingDotMatrixText(
                  dotTitle,
                  dotSize: 2.8,
                  dotSpacing: 1.0,
                  charSpacing: 4.5,
                  color: theme.textPrimary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text(
            headline,
            style: theme.headingStyle(fontSize: 28, height: 1.15),
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: theme.bodyStyle(fontSize: 14.5, color: theme.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _PersonalizeStep extends StatelessWidget {
  final VoidTheme theme;
  final TextEditingController nameController;
  final String? avatarPath;
  final VoidCallback onPickAvatar;

  const _PersonalizeStep({
    required this.theme,
    required this.nameController,
    required this.avatarPath,
    required this.onPickAvatar,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NothingDotMatrixText(
            'PROFILE',
            dotSize: 2.8,
            dotSpacing: 1.0,
            charSpacing: 4.5,
            color: theme.textPrimary,
          ),
          const SizedBox(height: 18),
          Text(
            'Make this space\nyours.',
            style: theme.headingStyle(fontSize: 28, height: 1.15),
          ),
          const SizedBox(height: 10),
          Text(
            'Set your display name and optional avatar. Editable anytime in Studio.',
            style: theme.bodyStyle(fontSize: 14.5),
          ),
          const SizedBox(height: 28),
          Center(
            child: GestureDetector(
              onTap: onPickAvatar,
              child: Stack(
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: theme.bgCard,
                      shape: BoxShape.circle,
                      border: Border.all(color: theme.borderMedium, width: 1.2),
                      image: avatarPath != null && File(avatarPath!).existsSync()
                          ? DecorationImage(
                              image: FileImage(File(avatarPath!)),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: avatarPath == null
                        ? Icon(
                            Icons.person_outline_rounded,
                            size: 32,
                            color: theme.textTertiary,
                          )
                        : null,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: theme.accent,
                        shape: BoxShape.circle,
                        border: Border.all(color: theme.bgPrimary, width: 2),
                      ),
                      child: const Icon(
                        Icons.camera_alt_outlined,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: nameController,
            style: theme.bodyStyle(fontSize: 15.5, color: theme.textPrimary),
            decoration: InputDecoration(
              labelText: 'DISPLAY NAME',
              hintText: 'e.g. Naveen',
              labelStyle: theme.monoStyle(fontSize: 10.5, color: theme.textTertiary),
              filled: true,
              fillColor: theme.bgCard,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: theme.borderSubtle),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: theme.borderSubtle),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: theme.textPrimary, width: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
