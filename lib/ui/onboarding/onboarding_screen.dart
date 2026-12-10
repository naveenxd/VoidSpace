import 'package:flutter/material.dart';

import '../../data/models/void_item.dart';
import '../../data/stores/preferences_store.dart';
import '../../services/haptic_service.dart';
import '../../services/model_manager.dart';
import '../kit/item_row.dart';
import '../kit/widgets.dart';
import '../shell/app_shell.dart';
import '../theme/vs_theme.dart';
import '../vault/about_screen.dart';

/// First run: three pages that show the real thing, then setup choices.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.initialPage = 0});
  final int initialPage;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final _pages = PageController(initialPage: widget.initialPage);
  late int _page = widget.initialPage;
  final _name = TextEditingController();
  bool _getModel = true;
  bool _cloud = PreferencesStore.aiAnalysisEnabled;

  static const _count = 4;

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    super.dispose();
  }

  void _next() {
    HapticService.light();
    if (_page < _count - 1) {
      _pages.nextPage(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    final n = _name.text.trim();
    if (n.isNotEmpty) await PreferencesStore.setUserName(n);
    await PreferencesStore.setAiAnalysisEnabled(_cloud);
    await PreferencesStore.setModelPromptShown();
    if (_getModel && !ModelManager.instance.isReady) ModelManager.instance.download();
    await PreferencesStore.completeOnboarding();
    HapticService.success();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AppShell()));
  }

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final last = _page == _count - 1;
    return Scaffold(
      backgroundColor: vs.ground,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
            child: Row(children: [
              const VsMark(size: 28),
              const SizedBox(width: 10),
              Text('VoidSpace', style: VsType.label(vs.ink).copyWith(fontFamily: VsType.display, fontSize: 18)),
              const Spacer(),
              if (!last)
                VsButton(
                  label: 'Skip',
                  tone: VsButtonTone.plain,
                  onPressed: () => _pages.animateToPage(_count - 1, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic),
                ),
            ]),
          ),
          Expanded(
            child: PageView(
              controller: _pages,
              onPageChanged: (p) => setState(() => _page = p),
              children: [
                const _Page(
                  title: 'Drop anything in.',
                  body: 'Share a link, a photo or a PDF to VoidSpace from any app, or write a thought down. It lands on your Stream, newest first.',
                  demo: _StreamDemo(),
                ),
                const _Page(
                  title: 'Ask for it later.',
                  body: 'Describe what it was about. VoidSpace brings it back and tells you why it matched.',
                  demo: _RecallDemo(),
                ),
                const _Page(
                  title: 'It stays on this phone.',
                  body: 'No account and no sync. Lock it with your fingerprint, and back it all up as one file whenever you like.',
                  demo: _KeepDemo(),
                ),
                _Setup(
                  name: _name,
                  getModel: _getModel,
                  cloud: _cloud,
                  onModel: (v) => setState(() => _getModel = v),
                  onCloud: (v) => setState(() => _cloud = v),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
            child: Row(children: [
              Semantics(
                label: 'Step ${_page + 1} of $_count',
                child: Row(children: [
                  for (var i = 0; i < _count; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.only(right: 6),
                      width: i == _page ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(color: i == _page ? vs.signal : vs.rule, borderRadius: BorderRadius.circular(4)),
                    ),
                ]),
              ),
              const Spacer(),
              VsButton(label: last ? 'Open my Stream' : 'Next', onPressed: _next),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.title, required this.body, required this.demo});
  final String title, body;
  final Widget demo;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              IgnorePointer(child: ExcludeSemantics(child: demo)),
              const SizedBox(height: 36),
              Text(title, style: VsType.hero(vs.ink)),
              const SizedBox(height: 14),
              Text(body, style: VsType.reading(vs.slate)),
            ]),
          ),
        ),
      ),
    );
  }
}

final _demoNow = DateTime(2026, 12, 10, 9, 42);
VoidItem _demo(String id, String type, String title, String gist, {String content = '', int minutes = 0}) => VoidItem(
      id: id,
      type: type,
      content: content.isEmpty ? title : content,
      title: title,
      tldr: gist,
      createdAt: _demoNow.subtract(Duration(minutes: minutes)),
    );

class _DemoFrame extends StatelessWidget {
  const _DemoFrame({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(color: vs.sheet, borderRadius: BorderRadius.circular(24), border: Border.all(color: vs.rule)),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: child,
    );
  }
}

class _StreamDemo extends StatelessWidget {
  const _StreamDemo();
  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return _DemoFrame(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 2), child: Text('Today', style: VsType.day(vs.ink))),
        ItemRow(
          item: _demo('a', 'link', 'Why readers do not block writers', 'SQLite WAL mode, explained with diagrams.', content: 'https://sqlite.org/wal.html'),
          spine: SpinePos.first,
        ),
        ItemRow(item: _demo('b', 'note', 'Gift idea for Mira', 'The ceramic pour-over set from the market.', minutes: 75), spine: SpinePos.middle),
        ItemRow(item: _demo('c', 'pdf', 'Lease agreement.pdf', 'Signed copy, renewal due in March.', minutes: 190), spine: SpinePos.last),
      ]),
    );
  }
}

class _RecallDemo extends StatelessWidget {
  const _RecallDemo();
  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return _DemoFrame(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(color: vs.ground, borderRadius: BorderRadius.circular(16), border: Border.all(color: vs.rule)),
          child: Row(children: [
            Icon(Icons.search_rounded, color: vs.signal),
            const SizedBox(width: 10),
            Expanded(child: Text('that thing about database locks', style: VsType.body(vs.ink))),
          ]),
        ),
        ItemRow(
          item: _demo('a', 'link', 'Why readers do not block writers', 'SQLite WAL mode, explained with diagrams.', content: 'https://sqlite.org/wal.html'),
          reason: 'same idea',
          reasonIsMeaning: true,
        ),
      ]),
    );
  }
}

class _KeepDemo extends StatelessWidget {
  const _KeepDemo();
  @override
  Widget build(BuildContext context) {
    return const _DemoFrame(
      child: Column(children: [
        VsRow(icon: Icons.phone_android_rounded, title: 'Stored on this phone', subtitle: 'SQLite, no account'),
        VsRow(icon: Icons.blur_on_rounded, title: 'Search runs offline', subtitle: 'A small on-device model'),
        VsRow(icon: Icons.fingerprint_rounded, title: 'Locked when you want', subtitle: 'Fingerprint or screen lock'),
        VsRow(icon: Icons.archive_outlined, title: 'One-file backups', subtitle: 'Every item and its files'),
      ]),
    );
  }
}

class _Setup extends StatelessWidget {
  const _Setup({required this.name, required this.getModel, required this.cloud, required this.onModel, required this.onCloud});
  final TextEditingController name;
  final bool getModel, cloud;
  final ValueChanged<bool> onModel, onCloud;

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    return ListView(padding: const EdgeInsets.fromLTRB(24, 20, 24, 12), children: [
      Text('Two choices, then you are in.', style: VsType.hero(vs.ink).copyWith(fontSize: 34)),
      const SizedBox(height: 12),
      Text('Both can be changed later in Vault.', style: VsType.body(vs.slate)),
      const SizedBox(height: 26),
      Text('Your name', style: VsType.label(vs.slate)),
      const SizedBox(height: 8),
      TextField(
        controller: name,
        textCapitalization: TextCapitalization.words,
        style: VsType.body(vs.ink),
        decoration: InputDecoration(
          hintText: 'Shown on your Vault, nowhere else',
          hintStyle: VsType.body(vs.slate),
          filled: true,
          fillColor: vs.sheet,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: vs.rule)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: vs.signal, width: 2)),
        ),
      ),
      const SizedBox(height: 24),
      VsGroup(children: [
        VsRow(
          icon: Icons.blur_on_rounded,
          title: 'Smart search',
          subtitle: 'Find things by meaning. Downloads a 23 MB model once; it runs offline.',
          trailing: Switch(value: getModel, onChanged: onModel),
        ),
        VsRow(
          icon: Icons.cloud_outlined,
          title: 'Cloud summaries',
          subtitle: 'New drops are sent to a Cloudflare worker for a title, gist and shelves.',
          trailing: Switch(value: cloud, onChanged: onCloud),
        ),
      ]),
    ]);
  }
}
