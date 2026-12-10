import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../kit/widgets.dart';
import '../theme/vs_theme.dart';

/// What VoidSpace is, where your things live, and who makes it.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const version = '1.1.0';

  static const _links = [
    (Icons.code_rounded, 'GitHub', 'github.com/naveenxd', 'https://github.com/naveenxd'),
    (Icons.alternate_email_rounded, 'X', '@Naveen__xD', 'https://x.com/Naveen__xD'),
    (Icons.work_outline_rounded, 'LinkedIn', 'naveen-xd', 'https://linkedin.com/in/naveen-xd'),
    (Icons.mail_outline_rounded, 'Email', 'naveenxd@devh.in', 'mailto:naveenxd@devh.in'),
    (Icons.language_rounded, 'Portfolio', 'nxd.devh.in', 'https://nxd.devh.in'),
  ];

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final top = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: vs.ground,
      body: ListView(padding: EdgeInsets.fromLTRB(16, top + 6, 16, 40), children: [
        Row(children: [VsIconButton(icon: Icons.arrow_back_rounded, label: 'Back', onPressed: () => Navigator.maybePop(context))]),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const VsMark(size: 56),
            const SizedBox(height: 20),
            Semantics(header: true, child: Text('VoidSpace', style: VsType.hero(vs.ink))),
            const SizedBox(height: 6),
            Text('Version $version', style: VsType.body(vs.slate)),
            const SizedBox(height: 20),
            Text(
              'A pocket memory. Drop in the links, thoughts, photos and files you mean to come back to, '
              'and recall them later by what they were about.',
              style: VsType.reading(vs.ink),
            ),
          ]),
        ),
        const SizedBox(height: 28),
        VsGroup(title: 'Where your things live', children: const [
          VsRow(icon: Icons.phone_android_rounded, title: 'On this phone', subtitle: 'Items and files are stored in a local SQLite database. There is no account and no sync.'),
          VsRow(icon: Icons.blur_on_rounded, title: 'Smart search runs here too', subtitle: 'A small MiniLM model turns text into numbers on the phone; questions never leave it.'),
          VsRow(icon: Icons.cloud_outlined, title: 'Cloud summaries are optional', subtitle: 'When on, new drops go to a Cloudflare worker for a title, gist and shelves. Turn it off in Vault.'),
        ]),
        const SizedBox(height: 24),
        VsGroup(title: 'Made with', children: const [
          VsRow(icon: Icons.flutter_dash_rounded, title: 'Flutter 3.50 and Dart'),
          VsRow(icon: Icons.storage_rounded, title: 'Drift on SQLite'),
          VsRow(icon: Icons.memory_rounded, title: 'ONNX Runtime with all-MiniLM-L6-v2'),
          VsRow(icon: Icons.text_fields_rounded, title: 'Bricolage Grotesque and Instrument Sans'),
        ]),
        const SizedBox(height: 24),
        VsGroup(title: 'Made by Naveen xD', children: [
          for (final l in _links)
            VsRow(
              icon: l.$1,
              title: l.$2,
              subtitle: l.$3,
              trailing: Icon(Icons.north_east_rounded, size: 18, color: vs.slate),
              onTap: () => launchUrl(Uri.parse(l.$4), mode: LaunchMode.externalApplication),
            ),
        ]),
      ]),
    );
  }
}

/// The VoidSpace mark: a ring with one dot dropping into its open gap.
class VsMark extends StatelessWidget {
  const VsMark({super.key, this.size = 40, this.color});
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return CustomPaint(size: Size.square(size), painter: _MarkPainter(color ?? vs.ink, vs.signal));
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.ring, this.dot);
  final Color ring, dot;

  @override
  void paint(Canvas canvas, Size s) {
    final r = s.width / 2;
    final c = Offset(r, r);
    final stroke = s.width * 0.13;
    final p = Paint()
      ..color = ring
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    // Ring open at the top.
    canvas.drawArc(Rect.fromCircle(center: c, radius: r - stroke / 2), -1.15, 5.44, false, p);
    canvas.drawCircle(Offset(r, stroke * 0.9), stroke * 0.85, Paint()..color = dot);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.ring != ring || old.dot != dot;
}
