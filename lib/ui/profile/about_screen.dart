import 'package:flutter/material.dart';
import '../theme/void_theme.dart';
import '../widgets/nothing_widgets.dart';

/// Colophon screen following nothing-design-skill (unboxed hero + 1px divider rows).
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);

    return Scaffold(
      backgroundColor: theme.bgPrimary,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(
                children: [
                  NothingCircleButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 14),
                  NothingDotMatrixText(
                    'ABOUT',
                    dotSize: 2.2,
                    dotSpacing: 0.8,
                    charSpacing: 3.5,
                    color: theme.textPrimary,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                children: [
                  NothingDotMatrixText(
                    'VOIDSPACE',
                    dotSize: 3.2,
                    dotSpacing: 1.0,
                    charSpacing: 4.5,
                    color: theme.textPrimary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'V1.1.0 · OFFLINE KNOWLEDGE VAULT',
                    style: theme.monoStyle(
                      fontSize: 10.5,
                      color: theme.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'An offline-first personal knowledge vault designed for calm capture, local semantic discovery, and zero cloud lock-in.',
                    style: theme.bodyStyle(
                      fontSize: 14.5,
                      color: theme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 36),
                  Divider(height: 1, color: theme.borderSubtle),
                  _SpecRow(
                    theme: theme,
                    title: 'ON-DEVICE NEURAL SEARCH',
                    detail:
                        'Local ONNX embedding model and cosine similarity index keep private thoughts on your hardware.',
                  ),
                  Divider(height: 1, color: theme.borderSubtle),
                  _SpecRow(
                    theme: theme,
                    title: 'LOCAL-FIRST STORAGE',
                    detail:
                        'Notes, links, tags, and embeddings live in local Hive boxes with portable JSON export.',
                  ),
                  Divider(height: 1, color: theme.borderSubtle),
                  _SpecRow(
                    theme: theme,
                    title: 'BIOMETRIC PROTECTION',
                    detail:
                        'Hardware-backed biometric and device credential lock protects vault access.',
                  ),
                  Divider(height: 1, color: theme.borderSubtle),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  final VoidTheme theme;
  final String title;
  final String detail;

  const _SpecRow({
    required this.theme,
    required this.title,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.monoStyle(
              fontSize: 11,
              color: theme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            style: theme.bodyStyle(
              fontSize: 13.5,
              color: theme.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
