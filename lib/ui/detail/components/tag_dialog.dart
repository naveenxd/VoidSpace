// lib/ui/detail/components/tag_dialog.dart
// Dialog for adding tags to items

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:void_space/ui/theme/void_theme.dart';

class TagDialog extends StatefulWidget {
  final Function(String) onAddTag;

  const TagDialog({super.key, required this.onAddTag});

  static void show(BuildContext context, Function(String) onAddTag) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Add Tag',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (context, animation, secondaryAnimation) {
        return TagDialog(onAddTag: onAddTag);
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          child: child,
        );
      },
    );
  }

  @override
  State<TagDialog> createState() => _TagDialogState();
}

class _TagDialogState extends State<TagDialog> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isNotEmpty) {
      widget.onAddTag(value);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: MediaQuery.of(context).size.width * 0.88,
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
          decoration: BoxDecoration(
            color: theme.bgRaised,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: theme.borderMedium),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 40,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _controller,
            builder: (context, value, _) {
              final text = value.text.trim();
              final ready = text.isNotEmpty;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Name this tag',
                    style: GoogleFonts.dmSerifDisplay(
                      color: theme.textPrimary,
                      fontSize: 26,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tags let you find this again from the filter row.',
                    style: GoogleFonts.ibmPlexSans(
                      color: theme.textTertiary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _controller,
                    autofocus: true,
                    cursorColor: theme.accent,
                    style: GoogleFonts.ibmPlexSans(
                      color: theme.textPrimary,
                      fontSize: 17,
                    ),
                    decoration: InputDecoration(
                      hintText: 'e.g. recipes',
                      hintStyle: GoogleFonts.ibmPlexSans(
                        color: theme.textTertiary,
                        fontSize: 17,
                      ),
                      prefixIcon: Icon(Icons.tag_rounded,
                          color: theme.accent, size: 20),
                      filled: true,
                      fillColor: theme.bgPrimary.withValues(alpha: 0.55),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 18),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: theme.borderMedium),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: theme.borderMedium),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: theme.accent, width: 1.5),
                      ),
                    ),
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 14),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: ready ? 1 : 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: theme.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        '#${text.isEmpty ? 'tag' : text}',
                        style: GoogleFonts.ibmPlexSans(
                          color: theme.accent,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          style: TextButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            foregroundColor: theme.textSecondary,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                          ),
                          child: Text('Cancel',
                              style: GoogleFonts.ibmPlexSans(
                                  fontSize: 15, fontWeight: FontWeight.w600)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: ready ? _submit : null,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            backgroundColor: theme.accent,
                            foregroundColor: theme.onAccent,
                            disabledBackgroundColor:
                                theme.textPrimary.withValues(alpha: 0.08),
                            disabledForegroundColor: theme.textMuted,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                          ),
                          child: Text('Add tag',
                              style: GoogleFonts.ibmPlexSans(
                                  fontSize: 15, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
