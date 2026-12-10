import 'package:flutter/material.dart';
import '../../../services/haptic_service.dart';
import '../../../services/model_manager.dart';
import '../../theme/void_theme.dart';
import '../../widgets/void_snackbar.dart';
import 'profile_tiles.dart';

/// Settings entry to download / re-download / delete the on-device search model.
class ModelTile extends StatelessWidget {
  const ModelTile({super.key});

  static const _sizeLabel = '~23 MB';

  @override
  Widget build(BuildContext context) {
    final mm = ModelManager.instance;
    final theme = VoidTheme.of(context);
    return ListenableBuilder(
      listenable: mm,
      builder: (context, _) {
        final (String subtitle, IconData icon) = switch (mm.state) {
          ModelState.ready => ('Installed · semantic search on', Icons.check_circle_outline),
          ModelState.downloading =>
            ('Downloading ${(mm.progress * 100).toStringAsFixed(0)}% · tap to cancel', Icons.downloading_rounded),
          ModelState.error => ('${mm.error ?? 'Failed'} · tap to retry', Icons.error_outline),
          ModelState.notInstalled =>
            ('Not installed · keyword search only · tap to download ($_sizeLabel)', Icons.cloud_download_outlined),
        };
        return Column(
          children: [
            ActionTile(
              icon: icon,
              title: 'On-device search model',
              subtitle: subtitle,
              onTap: () => _onTap(context, mm),
            ),
            if (mm.isDownloading)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: LinearProgressIndicator(
                  value: mm.progress > 0 ? mm.progress : null,
                  color: const Color(0xFFFFC23D),
                  backgroundColor: theme.textPrimary.withValues(alpha: 0.08),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _onTap(BuildContext context, ModelManager mm) async {
    HapticService.light();
    switch (mm.state) {
      case ModelState.downloading:
        mm.cancel();
      case ModelState.notInstalled:
      case ModelState.error:
        mm.download();
      case ModelState.ready:
        final action = await showModalBottomSheet<String>(
          context: context,
          builder: (ctx) => SafeArea(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(
                leading: const Icon(Icons.refresh_rounded),
                title: const Text('Re-download model'),
                onTap: () => Navigator.pop(ctx, 'redownload'),
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: const Text('Delete model (frees ~23 MB)'),
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
            ]),
          ),
        );
        if (action == 'delete') {
          await mm.delete();
          if (context.mounted) {
            VoidSnackBar.show(context, message: 'Model deleted. Search falls back to keywords.');
          }
        } else if (action == 'redownload') {
          await mm.delete();
          mm.download();
        }
    }
  }
}
