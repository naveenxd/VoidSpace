/// Returns [raw] as a Uri only if it is a plain web link (http/https).
///
/// Saved content may come from a share intent or an imported backup, so it is
/// never handed to the OS launcher with an arbitrary scheme (`intent:`,
/// `file:`, `content:` ...).
Uri? safeWebUri(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null) return null;
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  if (uri.host.isEmpty) return null;
  return uri;
}
