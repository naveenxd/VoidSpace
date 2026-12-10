import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';

import '../../../data/models/void_item.dart';
import '../../theme/void_theme.dart';
import '../../utils/type_helpers.dart';
import '../../widgets/void_snackbar.dart';

/// Bottom sheet listing the ways an item can be shared/exported.
/// Heavy lifting stays with the caller via callbacks.
class ShareSheet extends StatefulWidget {
  const ShareSheet({
    super.key,
    required this.item,
    required this.onOriginalFile,
    required this.onMarkdown,
    required this.onText,
    required this.onPdf,
    required this.onWebsite,
  });

  final VoidItem item;
  final VoidCallback onOriginalFile;
  final VoidCallback onMarkdown;
  final VoidCallback onText;
  final Future<void> Function(BuildContext sheetContext) onPdf;
  final Future<void> Function(BuildContext sheetContext) onWebsite;

  static Future<void> show(BuildContext context, ShareSheet sheet) {
    final theme = VoidTheme.of(context);
    return showModalBottomSheet(
      context: context,
      backgroundColor: theme.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => sheet,
    );
  }

  @override
  State<ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<ShareSheet> {
  bool _sharingPdf = false;
  bool _sharingWeb = false;

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.textPrimary.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Share as',
            style: GoogleFonts.ibmPlexSans(
              color: theme.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 16),
          // 1. FILE MODE (Image, PDF File, generic File)
          if (isFileType(widget.item.type)) ...[
            _option(
              icon: getIconForType(widget.item.type),
              label: 'Original ${widget.item.type.toUpperCase()}',
              onTap: () {
                Navigator.pop(context);
                widget.onOriginalFile();
              },
            ),
            const SizedBox(height: 12),
          ],

          // 2. LINK MODE
          if (widget.item.type == 'link') ...[
            _option(
              icon: Icons.link_rounded,
              label: 'Share Original Link',
              onTap: () {
                Navigator.pop(context);
                SharePlus.instance.share(ShareParams(text: widget.item.content));
              },
            ),
            const SizedBox(height: 12),
            _option(
              icon: Icons.copy_all_rounded,
              label: 'Copy URL',
              onTap: () {
                Navigator.pop(context);
                Clipboard.setData(ClipboardData(text: widget.item.content));
                VoidSnackBar.show(context, message: 'URL copied to clipboard');
              },
            ),
            const SizedBox(height: 12),
          ],

          // 3. DOCUMENT EXPORTS (Notes and Images)
          if (widget.item.type == 'note' || widget.item.type == 'image') ...[
            _option(
              icon: Icons.picture_as_pdf_rounded,
              label: 'PDF Document',
              isLoading: _sharingPdf,
              onTap: () async {
                if (_sharingPdf) return;
                setState(() => _sharingPdf = true);
                await widget.onPdf(context);
                if (mounted) setState(() => _sharingPdf = false);
              },
            ),
            const SizedBox(height: 12),
            _option(
              icon: Icons.description_outlined,
              label: 'Markdown Document (.md)',
              onTap: () {
                Navigator.pop(context);
                widget.onMarkdown();
              },
            ),
            const SizedBox(height: 12),
          ],

          // 4. SHARED WEB PREVIEW (Notes, Links, and Images)
          if (widget.item.type == 'note' || widget.item.type == 'link' || widget.item.type == 'image') ...[
            _option(
              icon: Icons.public_rounded,
              label: 'Share as Website',
              isLoading: _sharingWeb,
              onTap: () async {
                if (_sharingWeb) return;
                setState(() => _sharingWeb = true);
                await widget.onWebsite(context);
                if (mounted) setState(() => _sharingWeb = false);
              },
            ),
            const SizedBox(height: 12),
            _option(
              icon: Icons.text_fields_rounded,
              label: 'Rich Text Message',
              onTap: () {
                Navigator.pop(context);
                widget.onText();
              },
            ),
          ],

          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }

  Widget _option({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isLoading = false,
  }) {
    final theme = VoidTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.textPrimary.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.borderSubtle),
        ),
        child: Row(
          children: [
            if (isLoading)
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(theme.textPrimary),
                ),
              )
            else
              Icon(icon, color: theme.textPrimary, size: 24),
            const SizedBox(width: 16),
            Text(
              label,
              style: GoogleFonts.ibmPlexSans(
                color: theme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: theme.textPrimary.withValues(alpha: 0.24),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
