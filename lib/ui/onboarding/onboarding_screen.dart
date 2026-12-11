import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/stores/preferences_store.dart';
import '../../services/haptic_service.dart';
import '../home/home_screen.dart';
import '../theme/void_theme.dart';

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
        transitionDuration: const Duration(milliseconds: 420),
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
        duration: const Duration(milliseconds: 360),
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
            // Top bar: step indicator + skip
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 16, 8),
              child: Row(
                children: [
                  Row(
                    children: List.generate(_totalPages, (index) {
                      final active = index == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        margin: const EdgeInsets.only(right: 6),
                        width: active ? 24 : 8,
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
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.easeOutCubic,
                        );
                      },
                      child: Text(
                        'Skip',
                        style: theme.bodyStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: theme.textTertiary,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Pages
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                children: [
                  _OnboardingStep(
                    theme: theme,
                    badge: '01 / CAPTURE',
                    icon: Icons.layers_outlined,
                    accentColor: theme.accent,
                    title: 'One quiet vault\nfor everything.',
                    description:
                        'Save web links, quick thoughts, screenshots, and PDFs from anywhere—without clutter or folders getting in the way.',
                    preview: _CapturePreviewCard(theme: theme),
                  ),
                  _OnboardingStep(
                    theme: theme,
                    badge: '02 / PRIVACY',
                    icon: Icons.shield_outlined,
                    accentColor: theme.saffron,
                    title: 'Offline-first.\nYours alone.',
                    description:
                        'Your archive lives locally on your device. Protect it with biometric lock and export portable JSON backups anytime.',
                    preview: _PrivacyPreviewCard(theme: theme),
                  ),
                  _OnboardingStep(
                    theme: theme,
                    badge: '03 / DISCOVER',
                    icon: Icons.auto_awesome_outlined,
                    accentColor: theme.accent,
                    title: 'Search by meaning,\nnot exact words.',
                    description:
                        'On-device neural embeddings connect related notes, links, and documents automatically—even when you forget the title.',
                    preview: _SemanticPreviewCard(theme: theme),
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

            // Bottom CTA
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
                    padding: const EdgeInsets.symmetric(vertical: 17),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _currentPage == _totalPages - 1
                            ? 'Enter VoidSpace'
                            : 'Continue',
                        style: theme.headingStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: theme.isDark ? Colors.black : Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 18),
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

class _OnboardingStep extends StatelessWidget {
  final VoidTheme theme;
  final String badge;
  final IconData icon;
  final Color accentColor;
  final String title;
  final String description;
  final Widget preview;

  const _OnboardingStep({
    required this.theme,
    required this.badge,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.description,
    required this.preview,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              badge,
              style: theme.monoStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: accentColor,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(title, style: theme.displayStyle(fontSize: 34)),
          const SizedBox(height: 14),
          Text(
            description,
            style: theme.bodyStyle(fontSize: 15, color: theme.textSecondary),
          ),
          const SizedBox(height: 28),
          preview,
        ],
      ),
    );
  }
}

class _CapturePreviewCard extends StatelessWidget {
  final VoidTheme theme;
  const _CapturePreviewCard({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.bgCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.borderSubtle),
      ),
      child: Column(
        children: [
          _previewRow(
            Icons.link_rounded,
            const Color(0xFF38BDF8),
            'Saved Article',
            'Designing local-first software',
          ),
          const SizedBox(height: 12),
          _previewRow(
            Icons.edit_note_rounded,
            theme.saffron,
            'Quick Thought',
            'Architecture notes for offline sync...',
          ),
          const SizedBox(height: 12),
          _previewRow(
            Icons.picture_as_pdf_outlined,
            theme.danger,
            'Research PDF',
            '2026_neural_compression.pdf',
          ),
        ],
      ),
    );
  }

  Widget _previewRow(IconData icon, Color c, String label, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.bgSurface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: c, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.monoStyle(
                    fontSize: 10,
                    color: c,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodyStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: theme.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacyPreviewCard extends StatelessWidget {
  final VoidTheme theme;
  const _PrivacyPreviewCard({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: theme.bgCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: theme.saffronSoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.fingerprint_rounded,
              color: theme.saffron,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'On-Device Vault',
                  style: theme.headingStyle(fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  'Zero accounts required. Biometric lock & local Hive storage.',
                  style: theme.bodyStyle(fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SemanticPreviewCard extends StatelessWidget {
  final VoidTheme theme;
  const _SemanticPreviewCard({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.bgCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: theme.bgSurface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(Icons.auto_awesome_rounded, color: theme.accent, size: 18),
                const SizedBox(width: 10),
                Text(
                  '“offline sync architecture”',
                  style: theme.bodyStyle(
                    fontSize: 13.5,
                    color: theme.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['local-first', 'crdt', 'embeddings', 'research']
                .map(
                  (tag) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: theme.accentSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '#$tag',
                      style: theme.monoStyle(
                        fontSize: 11,
                        color: theme.accent,
                      ),
                    ),
                  ),
                )
                .toList(),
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
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: theme.saffronSoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '04 / STUDIO SETUP',
              style: theme.monoStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: theme.saffron,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Make this space\nyours.',
            style: theme.displayStyle(fontSize: 34),
          ),
          const SizedBox(height: 12),
          Text(
            'Set a display name for your vault header. You can change this anytime in Studio settings.',
            style: theme.bodyStyle(fontSize: 15),
          ),
          const SizedBox(height: 28),
          Center(
            child: GestureDetector(
              onTap: onPickAvatar,
              child: Stack(
                children: [
                  Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      color: theme.bgCard,
                      shape: BoxShape.circle,
                      border: Border.all(color: theme.accent, width: 2),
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
                            size: 38,
                            color: theme.textTertiary,
                          )
                        : null,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: theme.accent,
                        shape: BoxShape.circle,
                        border: Border.all(color: theme.bgPrimary, width: 2),
                      ),
                      child: Icon(
                        Icons.camera_alt_outlined,
                        size: 15,
                        color: theme.isDark ? Colors.black : Colors.white,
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
            style: theme.bodyStyle(fontSize: 16, color: theme.textPrimary),
            decoration: InputDecoration(
              labelText: 'Your Name',
              hintText: 'e.g. Naveen',
              labelStyle: theme.bodyStyle(fontSize: 14, color: theme.textTertiary),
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
                borderSide: BorderSide(color: theme.accent, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
