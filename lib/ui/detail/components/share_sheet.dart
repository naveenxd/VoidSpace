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
          const SizedBox(height: 22),
          Text(
            'Send this on',
            style: GoogleFonts.dmSerifDisplay(
              color: theme.textPrimary,
              fontSize: 28,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.item.title.isEmpty ? 'Untitled' : widget.item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.ibmPlexSans(
              color: theme.textTertiary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 14),
          // 1. FILE MODE (Image, PDF File, generic File)
          if (isFileType(widget.item.type)) ...[
            _option(
              icon: getIconForType(widget.item.type),
              label: 'Original ${widget.item.type}',
              hint: 'The file exactly as you saved it',
              onTap: () {
                Navigator.pop(context);
                widget.onOriginalFile();
              },
            ),
          ],

          // 2. LINK MODE
          if (widget.item.type == 'link') ...[
            _option(
              icon: Icons.link_rounded,
              label: 'Share the link',
              hint: 'Opens your share menu with the URL',
              onTap: () {
                Navigator.pop(context);
                SharePlus.instance.share(ShareParams(text: widget.item.content));
              },
            ),
            _option(
              icon: Icons.copy_all_rounded,
              label: 'Copy URL',
              hint: 'Puts it on the clipboard',
              onTap: () {
                Navigator.pop(context);
                Clipboard.setData(ClipboardData(text: widget.item.content));
                VoidSnackBar.show(context, message: 'URL copied to clipboard');
              },
            ),
          ],

          // 3. DOCUMENT EXPORTS (Notes and Images)
          if (widget.item.type == 'note' || widget.item.type == 'image') ...[
            _option(
              icon: Icons.picture_as_pdf_rounded,
              label: 'PDF',
              hint: 'A clean, printable copy',
              isLoading: _sharingPdf,
              onTap: () async {
                if (_sharingPdf) return;
                setState(() => _sharingPdf = true);
                await widget.onPdf(context);
                if (mounted) setState(() => _sharingPdf = false);
              },
            ),
            _option(
              icon: Icons.description_outlined,
              label: 'Markdown (.md)',
              hint: 'Plain text that opens anywhere',
              onTap: () {
                Navigator.pop(context);
                widget.onMarkdown();
              },
            ),
          ],

          // 4. SHARED WEB PREVIEW (Notes, Links, and Images)
          if (widget.item.type == 'note' || widget.item.type == 'link' || widget.item.type == 'image') ...[
            _option(
              icon: Icons.public_rounded,
              label: 'Web page',
              hint: 'A read-only page anyone can open',
              isLoading: _sharingWeb,
              onTap: () async {
                if (_sharingWeb) return;
                setState(() => _sharingWeb = true);
                await widget.onWebsite(context);
                if (mounted) setState(() => _sharingWeb = false);
              },
            ),
            _option(
              icon: Icons.text_fields_rounded,
              label: 'Message',
              hint: 'Formatted text for chat apps',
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
    required String hint,
    required VoidCallback onTap,
    bool isLoading = false,
  }) {
    final theme = VoidTheme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: theme.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: isLoading
                    ? Padding(
                        padding: const EdgeInsets.all(12),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(theme.accent),
                        ),
                      )
                    : Icon(icon, color: theme.accent, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.ibmPlexSans(
                        color: theme.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hint,
                      style: GoogleFonts.ibmPlexSans(
                        color: theme.textTertiary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
