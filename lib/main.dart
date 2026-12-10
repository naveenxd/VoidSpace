import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:void_space/ui/share/share_loader_screen.dart';
import 'package:void_space/data/stores/preferences_store.dart';
import 'package:void_space/data/stores/void_store.dart';
import 'package:void_space/services/embedding_service.dart';
import 'package:void_space/services/model_manager.dart';
import 'app/void_app.dart';

/// All fonts are bundled (assets/google_fonts): never hit the network for them.
void _offlineFonts() => GoogleFonts.config.allowRuntimeFetching = false;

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
  
  _offlineFonts();
  _wireModelManager();
  // Normal app startup
  // Note: PROCESS_TEXT and share intents are handled by ShareHandlerActivity
  // which uses the shareMain entry point with floating orb UI
  runApp(const VoidApp());
}

@pragma('vm:entry-point')
void shareMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Initialize Hive for share flow before showing UI
  _offlineFonts();
  await VoidStore.init();
  await PreferencesStore.init();
  runApp(const ShareApp());
}

class ShareApp extends StatelessWidget {
  const ShareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0C2226),
      ),
      home: const ShareLoaderScreen(),
    );
  }
}
