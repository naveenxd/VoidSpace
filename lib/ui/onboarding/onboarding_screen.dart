import 'package:flutter/material.dart';

import '../../data/stores/preferences_store.dart';
import '../../services/haptic_service.dart';
import '../../services/model_manager.dart';
import '../index/index_screen.dart';
import '../kit/shelf_picker.dart';
import '../kit/widgets.dart';
import '../theme/vs_theme.dart';

/// First run is one page: what the app does, in two sentences, and the three
/// choices that matter before anything is kept.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _name = TextEditingController();
  bool _getModel = true;
  late bool _cloud = PreferencesStore.aiAnalysisEnabled;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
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
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const IndexScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final pad = MediaQuery.of(context).padding;
    return Scaffold(
      backgroundColor: vs.paper,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(0, pad.top, 0, 24),
              children: [
                SizedBox(
                  height: 48,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text('VoidSpace', style: VsType.smallStrong(vs.grey)),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: VsGrid.margin),
                  child: Container(
                    padding: const EdgeInsets.only(top: 6, bottom: 14),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: vs.ink, width: 2)),
                    ),
                    child: Semantics(header: true, child: Text('Links, notes, photos and files, kept on this phone.', style: VsType.display(vs.ink))),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(VsGrid.margin, 14, VsGrid.margin, 0),
                  child: Text('One field does both jobs. Type and it finds. Press Keep and what you typed is saved.', style: VsType.reading(vs.ink)),
                ),
                const SizedBox(height: 32),
                Hang(
                  label: 'You',
                  top: 0,
                  bottom: 10,
                  child: Transform.translate(
                    offset: const Offset(0, -9),
                    child: UnderlineField(controller: _name, hint: 'Name, optional', capitalization: TextCapitalization.words),
                  ),
                ),
                Line(
                  label: 'Search',
                  title: 'Smart search',
                  note: 'Matches by meaning, offline. 23 MB, once.',
                  trailing: Toggle(value: _getModel, semantics: 'Smart search', onChanged: (v) => setState(() => _getModel = v)),
                ),
                Line(
                  title: 'Cloud summaries',
                  note: _cloud ? 'New things go to a Cloudflare worker for a title and gist.' : 'Off. Nothing leaves this phone.',
                  trailing: Toggle(value: _cloud, semantics: 'Cloud summaries', onChanged: (v) => setState(() => _cloud = v)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(VsGrid.content, 6, VsGrid.margin, 0),
                  child: Text('Both can change later in Vault.', style: VsType.small(vs.grey)),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(VsGrid.margin, 8, VsGrid.margin, pad.bottom + 16),
            child: Block('Start', expand: true, onTap: _finish),
          ),
        ],
      ),
    );
  }
}
