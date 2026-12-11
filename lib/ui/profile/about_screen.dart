import 'package:flutter/material.dart';
import '../theme/void_theme.dart';
import '../widgets/nothing_widgets.dart';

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
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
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
                              'V1.1.0 · OFFLINE VAULT',
                              style: theme.monoStyle(
                                fontSize: 10,
                                color: theme.textTertiary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        NothingDotMatrixText(
                          'VOIDSPACE',
                          dotSize: 2.8,
                          dotSpacing: 0.9,
                          charSpacing: 4.0,
                          color: theme.textPrimary,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'An offline-first personal knowledge vault designed for calm capture, local semantic discovery, and zero cloud lock-in.',
                          style: theme.bodyStyle(
                            fontSize: 14,
                            color: theme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const NothingDotDivider(),
                  const SizedBox(height: 16),
                  _InfoCard(
                    theme: theme,
                    icon: Icons.memory_rounded,
                    title: 'On-Device Neural Search',
                    body:
                        'Powered by a local ONNX embedding model and cosine similarity index so your private thoughts stay on your hardware.',
                  ),
                  const SizedBox(height: 10),
                  _InfoCard(
                    theme: theme,
                    icon: Icons.storage_rounded,
                    title: 'Local-First Storage',
                    body:
                        'All notes, links, tags, and embeddings are stored in local Hive boxes with portable JSON export and import.',
                  ),
                  const SizedBox(height: 10),
                  _InfoCard(
                    theme: theme,
                    icon: Icons.fingerprint_rounded,
                    title: 'Biometric Protection',
                    body:
                        'Optional hardware-backed biometric and device credential lock keeps your vault private.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final VoidTheme theme;
  final IconData icon;
  final String title;
  final String body;

  const _InfoCard({
    required this.theme,
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return NothingCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.bgSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.borderSubtle),
            ),
            child: Icon(icon, size: 18, color: theme.textPrimary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.headingStyle(fontSize: 14.5)),
                const SizedBox(height: 4),
                Text(body, style: theme.bodyStyle(fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
