import 'package:flutter/material.dart';
import '../theme/void_theme.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);

    return Scaffold(
      backgroundColor: theme.bgPrimary,
      appBar: AppBar(
        backgroundColor: theme.bgPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: theme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('About VoidSpace', style: theme.headingStyle(fontSize: 17)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.bgCard,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: theme.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.accentSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'VERSION 1.1.0 · REVIVAL',
                    style: theme.monoStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: theme.accent,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('VoidSpace', style: theme.displayStyle(fontSize: 34)),
                const SizedBox(height: 10),
                Text(
                  'An offline-first personal knowledge vault designed for calm capture, local semantic discovery, and zero cloud lock-in.',
                  style: theme.bodyStyle(
                    fontSize: 14.5,
                    color: theme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _InfoCard(
            theme: theme,
            icon: Icons.memory_rounded,
            title: 'On-Device Neural Search',
            body:
                'Powered by a local ONNX embedding model and cosine similarity index so your private thoughts stay on your hardware.',
          ),
          const SizedBox(height: 12),
          _InfoCard(
            theme: theme,
            icon: Icons.storage_rounded,
            title: 'Local-First Storage',
            body:
                'All notes, links, tags, and embeddings are stored in local Hive boxes with portable JSON export and import.',
          ),
          const SizedBox(height: 12),
          _InfoCard(
            theme: theme,
            icon: Icons.fingerprint_rounded,
            title: 'Biometric Protection',
            body:
                'Optional hardware-backed biometric and device credential lock keeps your vault private.',
          ),
        ],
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
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.bgSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: theme.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.headingStyle(fontSize: 15)),
                const SizedBox(height: 4),
                Text(body, style: theme.bodyStyle(fontSize: 13.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
