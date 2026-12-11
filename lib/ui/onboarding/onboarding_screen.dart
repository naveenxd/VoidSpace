import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/stores/preferences_store.dart';
import '../../services/haptic_service.dart';
import '../home/home_screen.dart';
import '../theme/void_theme.dart';
import '../widgets/spatial_backdrop.dart';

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
      body: SpatialBackdrop(
        child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 16, 8),
              child: Row(
                children: [
                  Row(
                    children: List.generate(_totalPages, (index) {
                      final active = index == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.only(right: 6),
                        width: active ? 22 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: active ? theme.accent : theme.borderMedium,
                          borderRadius: BorderRadius.circular(3),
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
                        'Skip',
                        style: theme.bodyStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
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
                  _EditorialStep(
                    theme: theme,
                    icon: Icons.layers_outlined,
                    accentColor: theme.accent,
                    title: 'One quiet vault\nfor everything.',
                    description:
                        'Save links, quick thoughts, screenshots, and PDFs without folders or cloud clutter.',
                  ),
                  _EditorialStep(
                    theme: theme,
                    icon: Icons.fingerprint_rounded,
                    accentColor: theme.saffron,
                    title: 'Offline-first.\nYours alone.',
                    description:
                        'Everything lives locally on your device. Protect it with biometric lock and export JSON backups anytime.',
                  ),
                  _EditorialStep(
                    theme: theme,
                    icon: Icons.auto_awesome_outlined,
                    accentColor: theme.accent,
                    title: 'Find by meaning,\nnot exact words.',
                    description:
                        'On-device neural embeddings connect related notes, articles, and files automatically.',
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
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _nextPage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.accent,
                    foregroundColor:
                        theme.isDark ? Colors.black : Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    _currentPage == _totalPages - 1
                        ? 'Enter VoidSpace'
                        : 'Continue',
                    style: theme.headingStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: theme.isDark ? Colors.black : Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _EditorialStep extends StatelessWidget {
  final VoidTheme theme;
  final IconData icon;
  final Color accentColor;
  final String title;
  final String description;

  const _EditorialStep({
    required this.theme,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: accentColor, size: 26),
          ),
          const SizedBox(height: 32),
          Text(title, style: theme.displayStyle(fontSize: 36)),
          const SizedBox(height: 16),
          Text(
            description,
            style: theme.bodyStyle(fontSize: 15.5, color: theme.textSecondary),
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
      padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Make this space\nyours.',
            style: theme.displayStyle(fontSize: 36),
          ),
          const SizedBox(height: 12),
          Text(
            'Add your name for the vault header. You can update this anytime in Studio.',
            style: theme.bodyStyle(fontSize: 15),
          ),
          const SizedBox(height: 32),
          Center(
            child: GestureDetector(
              onTap: onPickAvatar,
              child: Stack(
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: theme.bgSurface,
                      shape: BoxShape.circle,
                      border: Border.all(color: theme.borderMedium),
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
                            size: 34,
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
                      child: Icon(
                        Icons.camera_alt_outlined,
                        size: 14,
                        color: theme.isDark ? Colors.black : Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),
          TextField(
            controller: nameController,
            style: theme.bodyStyle(fontSize: 16, color: theme.textPrimary),
            decoration: InputDecoration(
              labelText: 'Your Name',
              hintText: 'e.g. Naveen',
              labelStyle: theme.bodyStyle(fontSize: 14, color: theme.textTertiary),
              filled: true,
              fillColor: theme.bgSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: theme.accent, width: 1.2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
