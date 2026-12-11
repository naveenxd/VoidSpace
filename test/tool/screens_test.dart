import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:void_space/data/database/void_database.dart';
import 'package:void_space/data/models/void_item.dart';
import 'package:void_space/data/stores/preferences_store.dart';
import 'package:void_space/data/stores/void_store.dart';
import 'package:void_space/ui/detail/item_detail_screen.dart';
import 'package:void_space/ui/home/home_screen.dart';
import 'package:void_space/ui/home/manual_entry_overlay.dart';
import 'package:void_space/ui/onboarding/onboarding_screen.dart';
import 'package:void_space/ui/profile/about_screen.dart';
import 'package:void_space/ui/profile/profile_screen.dart';
import 'package:void_space/ui/theme/theme_provider.dart';
import 'package:void_space/ui/theme/void_theme.dart';
import 'package:void_space/ui/trash/trash_screen.dart';

void main() {
  late Directory tempDir;
  final shotDir = Platform.environment['SHOT_DIR'] ?? 'docs/screenshots/from-scratch';

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    VoidTheme.useSystemFonts = true;

    tempDir = Directory.systemTemp.createTempSync('voidspace_test_');
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (call) async {
      return tempDir.path;
    });

    SharedPreferences.setMockInitialValues({
      'onboarding_complete': true,
      'user_name': 'Naveen',
      'user_system_id': 'ID: PX-404-ALPHA',
    });

    await VoidDatabase.init();
    await PreferencesStore.init();
    Directory(shotDir).createSync(recursive: true);
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  Future<void> seedSampleItems() async {
    await VoidDatabase.clear();
    final now = DateTime(2026, 12, 11, 16, 0);
    final items = [
      VoidItem(
        id: '1',
        type: 'link',
        content: 'https://inkandswitch.com/local-first/',
        title: 'Local-First Software: You Own Your Data',
        summary:
            'Seven ideals for software that keeps data on your device first while supporting collaboration.',
        tldr: 'Ownership, offline capability, and long-term preservation.',
        createdAt: now.subtract(const Duration(days: 12)),
        tags: const ['architecture', 'local-first'],
      ),
      VoidItem(
        id: '2',
        type: 'note',
        content:
            'Design principle: keep capture effortless in the thumb zone, and surface older items gently.',
        title: 'Quiet Studio Notes',
        summary: 'Thumb-zone capture and calm rediscovery loop.',
        tldr: 'Thumb-zone capture + calm rediscovery.',
        createdAt: now.subtract(const Duration(days: 5)),
        tags: const ['design', 'ux'],
      ),
      VoidItem(
        id: '3',
        type: 'pdf',
        content: '/tmp/neural_embeddings_2026.pdf',
        title: 'On-Device Neural Embeddings Benchmark.pdf',
        summary: 'Quantized ONNX inference latency on mobile ARM CPUs.',
        createdAt: now.subtract(const Duration(days: 2)),
        tags: const ['ai', 'onnx'],
      ),
      VoidItem(
        id: '4',
        type: 'note',
        content: 'Archived idea for quick reference.',
        title: 'Old Scratchpad',
        createdAt: now.subtract(const Duration(days: 20)),
        tags: const ['archive'],
        isDeleted: true,
      ),
    ];
    for (final item in items) {
      await VoidDatabase.insertItem(item);
    }
  }

  Widget wrapApp(Widget child, {ThemeMode mode = ThemeMode.dark}) {
    return ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        themeMode: mode,
        theme: ThemeData(
          brightness: Brightness.light,
          scaffoldBackgroundColor: VoidTheme.light.bgPrimary,
          useMaterial3: true,
        ),
        darkTheme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: VoidTheme.dark.bgPrimary,
          useMaterial3: true,
        ),
        home: child,
      ),
    );
  }

  Future<void> captureShot(
    WidgetTester tester,
    GlobalKey boundaryKey,
    String filename,
  ) async {
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    await tester.runAsync(() async {
      final boundary = boundaryKey.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData != null) {
        final file = File('$shotDir/$filename');
        await file.writeAsBytes(byteData.buffer.asUint8List());
      }
    });
  }

  testWidgets('Render and verify all redesigned screens', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    // 1. Onboarding
    final onboardingKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: onboardingKey,
        child: wrapApp(const OnboardingScreen()),
      ),
    );
    expect(find.text('One quiet vault\nfor everything.'), findsOneWidget);
    await captureShot(tester, onboardingKey, 'onboarding_1_dark.png');

    // 2. Empty Home (Light & Dark)
    await tester.runAsync(() => VoidDatabase.clear());
    final emptyKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: emptyKey,
        child: wrapApp(const HomeScreen(), mode: ThemeMode.dark),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your vault is quiet.'), findsOneWidget);
    await captureShot(tester, emptyKey, 'home_empty_dark.png');

    // 3. Seeded Home Vault (Dark & Light)
    await tester.runAsync(() => seedSampleItems());
    final homeKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: homeKey,
        child: wrapApp(const HomeScreen(), mode: ThemeMode.dark),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('VoidSpace'), findsOneWidget);
    expect(find.text('Local-First Software: You Own Your Data'), findsWidgets);
    await captureShot(tester, homeKey, 'home_vault_dark.png');

    final homeLightKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: homeLightKey,
        child: wrapApp(const HomeScreen(), mode: ThemeMode.light),
      ),
    );
    await tester.pumpAndSettle();
    await captureShot(tester, homeLightKey, 'home_vault_light.png');

    // 4. Switch to Search Tab & filter
    await tester.tap(find.byKey(const Key('dock_tab_1')));
    await tester.pumpAndSettle();
    expect(find.text('Search'), findsWidgets);
    await captureShot(tester, homeLightKey, 'search_studio_light.png');

    await tester.enterText(find.byType(TextField).first, 'Local-First');
    await tester.pumpAndSettle();
    expect(find.text('1 match'), findsOneWidget);

    // 5. Switch to Studio Tab
    await tester.tap(find.byKey(const Key('dock_tab_2')));
    await tester.pumpAndSettle();
    expect(find.text('Storage'), findsOneWidget);
    await captureShot(tester, homeLightKey, 'studio_profile_light.png');

    // 6. Capture Sheet
    final captureKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: captureKey,
        child: wrapApp(
          Scaffold(
            body: ManualEntryOverlay(onSave: () {}),
          ),
          mode: ThemeMode.dark,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Capture to Vault'), findsOneWidget);
    await captureShot(tester, captureKey, 'capture_sheet_dark.png');

    // 7. Item Detail Screen
    final all = await tester.runAsync(() => VoidStore.all());
    final detailKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: detailKey,
        child: wrapApp(ItemDetailScreen(item: all!.first), mode: ThemeMode.dark),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Summary'), findsOneWidget);
    await captureShot(tester, detailKey, 'item_detail_dark.png');

    // 8. Trash Screen
    final trashKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: trashKey,
        child: wrapApp(const TrashScreen(), mode: ThemeMode.dark),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Old Scratchpad'), findsOneWidget);
    await captureShot(tester, trashKey, 'trash_dark.png');

    // 9. About & Profile standalone
    final aboutKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: aboutKey,
        child: wrapApp(const AboutScreen(), mode: ThemeMode.dark),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('On-Device Neural Search'), findsOneWidget);
    await captureShot(tester, aboutKey, 'about_dark.png');

    final profileKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: profileKey,
        child: wrapApp(const ProfileScreen(), mode: ThemeMode.dark),
      ),
    );
    await tester.pumpAndSettle();
    await captureShot(tester, profileKey, 'studio_profile_dark.png');
  });
}
