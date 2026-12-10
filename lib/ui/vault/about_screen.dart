import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../kit/widgets.dart';
import '../theme/vs_theme.dart';

/// What VoidSpace is, where data lives, who makes it.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const version = '1.1.0';

  static const _links = [
    ('GitHub', 'github.com/naveenxd', 'https://github.com/naveenxd'),
    ('X', '@Naveen__xD', 'https://x.com/Naveen__xD'),
    ('LinkedIn', 'naveen-xd', 'https://linkedin.com/in/naveen-xd'),
    ('Email', 'naveenxd@devh.in', 'mailto:naveenxd@devh.in'),
    ('Site', 'nxd.devh.in', 'https://nxd.devh.in'),
  ];

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    const gap = SizedBox(height: 18);
    return Scaffold(
      backgroundColor: vs.paper,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const TopLine(),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(0, 8, 0, MediaQuery.of(context).padding.bottom + 32),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(header: true, child: Text('VoidSpace', style: VsType.display(vs.ink))),
                      const SizedBox(height: 4),
                      Text('Version $version', style: VsType.small(vs.grey)),
                      const SizedBox(height: 18),
                      Text(
                        'Keeps the links, notes, photos and files you send it, on this phone, and finds them again when you ask.',
                        style: VsType.reading(vs.ink),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                const Line(label: 'Data', title: 'On this phone', note: 'SQLite via Drift. No account, no sync.'),
                const Line(title: 'Smart search runs here', note: 'all-MiniLM-L6-v2 on ONNX Runtime. Questions stay on the phone.'),
                const Line(title: 'Cloud summaries are optional', note: 'A Cloudflare worker writes titles and gists when on.'),
                gap,
                const Line(label: 'Type', title: 'Instrument Sans', note: 'SIL Open Font License'),
                gap,
                const Line(label: 'Maker', title: 'Naveen xD'),
                for (final l in _links)
                  Line(
                    title: l.$1,
                    note: l.$2,
                    onTap: () => launchUrl(Uri.parse(l.$3), mode: LaunchMode.externalApplication),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
