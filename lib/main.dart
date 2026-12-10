import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:void_space/ui/share/share_drop_screen.dart';
import 'package:void_space/ui/theme/vs_theme.dart';
import 'package:void_space/data/stores/preferences_store.dart';
import 'package:void_space/data/stores/void_store.dart';
import 'package:void_space/services/embedding_service.dart';
import 'package:void_space/services/model_manager.dart';
import 'app/void_app.dart';

void _wireModelManager() {
  ModelManager.instance.onInstalled = () {
    EmbeddingService.reset();
    // Backfill embeddings for items saved while the model was missing.
    VoidStore.rebuildRagIndex();
  };
  ModelManager.instance.onRemoved = EmbeddingService.dispose;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  _wireModelManager();
  // Normal app startup
  // Note: PROCESS_TEXT and share intents are handled by ShareHandlerActivity
  // which uses the shareMain entry point with floating orb UI
  runApp(const VoidApp());
}

@pragma('vm:entry-point')
void shareMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  await VoidStore.init();
  await PreferencesStore.init();
  final dark = (await SharedPreferences.getInstance()).getString('theme_mode') == 'dark';
  runApp(ShareApp(dark: dark));
}

class ShareApp extends StatelessWidget {
  const ShareApp({super.key, this.dark = false});
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildVsTheme(dark ? Brightness.dark : Brightness.light),
      home: const ShareDropScreen(),
    );
  }
}
