import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../services/vault_stats.dart';
import '../../painters/custom_painters.dart';
import '../../theme/void_theme.dart';
import '../../theme/theme_provider.dart';
import '../../widgets/glass_card.dart';
import 'glitchy_404.dart';

/// "Vault metrics" block on the profile screen.
class VaultStatsSection extends StatelessWidget {
  const VaultStatsSection({
    super.key,
    required this.stats,
    required this.dataStream,
    required this.statsAnim,
  });

  final VaultStats stats;
  final Animation<double> dataStream;
  final Animation<double> statsAnim;

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    if (stats.total == 0) {
      return _buildEmptyStatsPlaceholder();
    }

    return AnimatedBuilder(
      animation: statsAnim,
      builder: (context, _) {
        return Column(
          children: [
            // 1. Main Data Core (Full Width)
            GlassCard(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  theme.textPrimary.withValues(alpha: 0.08),
                  theme.textPrimary.withValues(alpha: 0.02),
                ],
              ),
              padding: EdgeInsets.zero,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: TechRingPainter(dataStream.value),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildDataCoreHeader(),
                        const SizedBox(height: 20),
                        _buildItemCountDisplay(theme),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            
            // 2. 2x2 Grid of Modules
            Row(
              children: [
                Expanded(
                  child: _buildStatModule("Links", stats.links.toString(), Icons.link_rounded, Colors.cyanAccent, theme),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatModule("Notes", stats.notes.toString(), Icons.sticky_note_2_outlined, Colors.purpleAccent, theme),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatModule("Images", stats.images.toString(), Icons.image_outlined, Colors.orangeAccent, theme),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatModule("Files", stats.files.toString(), Icons.insert_drive_file_outlined, Colors.greenAccent, theme),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildStorageBar(theme),
          ],
        );
      },
    );
  }

  Widget _buildDataCoreHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.cyanAccent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(Icons.hub_rounded, color: Colors.cyanAccent, size: 14),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.cyanAccent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: Colors.cyanAccent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                "ACTIVE",
                style: GoogleFonts.ibmPlexMono(
                  fontSize: 9,
                  color: Colors.cyanAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildItemCountDisplay(VoidTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TweenAnimationBuilder<int>(
          tween: IntTween(begin: 0, end: stats.total),
          duration: const Duration(seconds: 1),
          builder: (context, val, _) => Text(
            val.toString(),
            style: GoogleFonts.ibmPlexSans(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: theme.textPrimary,
              height: 1.0,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          "Total Items",
          style: GoogleFonts.ibmPlexMono(
            fontSize: 11,
            color: theme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildStatModule(
      String label, String value, IconData icon, Color color, VoidTheme theme) {
    return GlassCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          color.withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 14, color: color),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                label,
                style: GoogleFonts.ibmPlexMono(
                  fontSize: 11,
                  color: theme.textSecondary,
                ),
              ),
              Text(
                value,
                style: GoogleFonts.ibmPlexSans(
                  fontSize: 24,
                  color: theme.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStorageBar(VoidTheme theme) {
    return GlassCard(
      gradient: LinearGradient(
        colors: [theme.textPrimary.withValues(alpha: 0.05), Colors.transparent],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.greenAccent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.storage_rounded, size: 16, color: Colors.greenAccent),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Storage",
                style: GoogleFonts.ibmPlexMono(
                  fontSize: 11,
                  color: theme.textSecondary,
                ),
              ),
              Text(
                stats.storageLabel,
                style: GoogleFonts.ibmPlexSans(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: theme.textPrimary,
                ),
              ),
            ],
          ),
          const Spacer(),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 8,
              width: 80,
              child: Row(
                children: [
                  Expanded(flex: 3, child: Container(color: Colors.blueAccent)),
                  const SizedBox(width: 2),
                  Expanded(flex: 2, child: Container(color: Colors.cyanAccent)),
                  const SizedBox(width: 2),
                  Expanded(flex: 5, child: Container(color: theme.textPrimary.withValues(alpha: 0.1))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyStatsPlaceholder() {
    // This widget doesn't strictly need theme since it's an error state using Glitchy404
    // But for consistency let's update colors if used
    // Actually it uses Colors.white.withValues, let's fix it if passed theme
    return Consumer<ThemeProvider>(
      builder: (context, provider, child) {
         final theme = VoidTheme.of(context);
         return GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
          child: Center(
            child: Column(
              children: [
                const Glitchy404(),
                const SizedBox(height: 32),
                Text(
                  "SIGNAL_LOST",
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 14,
                    letterSpacing: 6,
                    fontWeight: FontWeight.bold,
                    color: theme.textPrimary.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  "METRICS_UNAVAILABLE // RECOVERY_FAILED",
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 9,
                    letterSpacing: 1,
                    color: theme.textTertiary.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    );
  }
}
