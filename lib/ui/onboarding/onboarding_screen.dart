import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/stores/preferences_store.dart';
import '../../services/haptic_service.dart';
import '../home/home_screen.dart';
import '../theme/void_theme.dart';
import '../widgets/nothing_widgets.dart';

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
        transitionDuration: const Duration(milliseconds: 300),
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
        duration: const Duration(milliseconds: 300),
        curve: const Cubic(0.25, 0.1, 0.25, 1.0),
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
            // Top bar: index readout + SKIP
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 8),
              child: Row(
                children: [
                  Text(
                    '0${_currentPage + 1} / 0$_totalPages',
                    style: theme.monoStyle(
                      fontSize: 11,
                      color: theme.textTertiary,
                    ),
                  ),
                  const Spacer(),
                  if (_currentPage < _totalPages - 1)
                    TextButton(
                      onPressed: () {
                        HapticService.light();
                        _pageController.animateToPage(
                          _totalPages - 1,
                          duration: const Duration(milliseconds: 300),
                          curve: const Cubic(0.25, 0.1, 0.25, 1.0),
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

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: NothingSegmentedBar(
                progress: (_currentPage + 1) / _totalPages,
                segments: 4,
                height: 4,
                fillColor: theme.textPrimary,
              ),
            ),

            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                children: [
                  _StepView(
                    theme: theme,
                    dotTitle: 'CAPTURE',
                    headline: 'One quiet vault\nfor everything.',
                    description:
                        'Save links, quick thoughts, images, and PDFs without folders or cloud clutter.',
                  ),
                  _StepView(
                    theme: theme,
                    dotTitle: 'OFFLINE',
                    headline: 'Yours alone.\nZero cloud.',
                    description:
                        'Everything lives locally on your device. Lock with biometrics and export JSON anytime.',
                  ),
                  _StepView(
                    theme: theme,
                    dotTitle: 'NEURAL',
                    headline: 'Find by meaning,\nnot exact words.',
                    description:
                        'On-device ONNX embeddings connect related notes, articles, and files automatically.',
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
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _nextPage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _currentPage == _totalPages - 1
                        ? theme.accent
                        : theme.textPrimary,
                    foregroundColor: _currentPage == _totalPages - 1
                        ? Colors.white
                        : theme.bgPrimary,
                    elevation: 0,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    _currentPage == _totalPages - 1
                        ? 'ENTER VOIDSPACE'
                        : 'CONTINUE',
                    style: theme.monoStyle(
                      fontSize: 12.5,
                      color: _currentPage == _totalPages - 1
                          ? Colors.white
                          : theme.bgPrimary,
                    ),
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

/// Unboxed 3-layer editorial step per nothing-design-skill 2.1 & 2.4.
class _StepView extends StatelessWidget {
  final VoidTheme theme;
  final String dotTitle;
  final String headline;
  final String description;

  const _StepView({
    required this.theme,
    required this.dotTitle,
    required this.headline,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 64, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NothingDotMatrixText(
            dotTitle,
            dotSize: 3.6,
            dotSpacing: 1.2,
            charSpacing: 5.0,
            color: theme.textPrimary,
          ),
          const SizedBox(height: 48),
          Text(
            headline,
            style: theme.displayStyle(fontSize: 30, height: 1.15),
          ),
          const SizedBox(height: 16),
          Text(
            description,
            style: theme.bodyStyle(fontSize: 15, color: theme.textTertiary),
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
      padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NothingDotMatrixText(
            'PROFILE',
            dotSize: 3.6,
            dotSpacing: 1.2,
            charSpacing: 5.0,
            color: theme.textPrimary,
          ),
          const SizedBox(height: 32),
          Text(
            'Make this space yours.',
            style: theme.displayStyle(fontSize: 28),
          ),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: onPickAvatar,
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: theme.bgCard,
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
                          size: 26,
                          color: theme.textTertiary,
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Text(
                  'UPLOAD AVATAR',
                  style: theme.monoStyle(
                    fontSize: 11,
                    color: theme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'DISPLAY NAME',
            style: theme.monoStyle(fontSize: 11, color: theme.textTertiary),
          ),
          TextField(
            controller: nameController,
            style: theme.monoStyle(fontSize: 16, color: theme.textPrimary),
            decoration: InputDecoration(
              hintText: 'Naveen',
              hintStyle: theme.bodyStyle(color: theme.textMuted),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: theme.borderMedium),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: theme.textPrimary, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
