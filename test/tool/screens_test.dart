// Screenshot loop: renders each main screen at phone size to PNG files in
// $SHOT_DIR (default build/screenshots). Run:
//   SHOT_DIR=docs/screenshots/after flutter test test/tool/screens_test.dart
// It asserts nothing visual; it fails only if a screen throws while building.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:void_space/ui/home/void_drawer.dart';
import 'package:void_space/ui/profile/about_screen.dart';
import 'package:void_space/ui/detail/components/tag_dialog.dart';
import 'package:void_space/ui/detail/components/share_sheet.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:void_space/data/db/app_database.dart';
import 'package:void_space/data/models/void_item.dart';
import 'package:void_space/data/repositories/drift_item_repository.dart';
import 'package:void_space/data/stores/preferences_store.dart';
import 'package:void_space/data/stores/void_store.dart';
import 'package:void_space/ui/detail/item_detail_screen.dart';
import 'package:void_space/ui/home/home_screen.dart';
import 'package:void_space/ui/home/manual_entry_overlay.dart';
import 'package:void_space/ui/onboarding/onboarding_screen.dart';
import 'package:void_space/ui/profile/profile_screen.dart';
import 'package:void_space/ui/splash/splash_screen.dart';
import 'package:void_space/ui/theme/theme_provider.dart';
import 'package:void_space/ui/trash/trash_screen.dart';

VoidItem it(int n, String type, String title,
        {String? summary, List<String> tags = const [], String content = '', bool deleted = false}) =>
    VoidItem(
        id: '17000000000$n',
        type: type,
        content: content.isEmpty ? title : content,
        title: title,
        summary: summary,
        tldr: summary,
        createdAt: DateTime.now().subtract(Duration(days: n, hours: n)),
        tags: tags,
        isDeleted: deleted);

final sample = [
  it(1, 'link', 'How Flutter renders a frame',
      summary: 'A deep dive into the engine pipeline: build, layout, paint and raster.', tags: ['flutter', 'engine'], content: 'https://docs.flutter.dev/perf/rendering'),
  it(2, 'note', 'Ideas for the weekend', summary: 'Hike, finish the book, fix the bike.', tags: ['life']),
  it(3, 'note', 'Groceries', content: 'Oats, coffee, lemons, olive oil', tags: ['todo']),
  it(4, 'link', 'SQLite WAL mode explained', summary: 'Why readers do not block writers.', tags: ['sqlite', 'db'], content: 'https://sqlite.org/wal.html'),
  it(5, 'pdf', 'Tax return 2025.pdf', content: 'PDF • 0.4MB', tags: ['finance']),
  it(6, 'note', 'Meeting notes: roadmap', summary: 'Ship search, defer sync.', tags: ['work']),
];

Future<void> loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? '';
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      final file = File('$root/bin/cache/artifacts/material_fonts/$f');
      if (file.existsSync()) l.addFont(Future.value(ByteData.view(Uint8List.fromList(file.readAsBytesSync()).buffer)));
    }
    await l.load();
  }

  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
  await load('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']);
}

Future<void> settle(WidgetTester t, {int ms = 600}) async {
  await t.runAsync(() => Future.delayed(Duration(milliseconds: ms)));
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(seconds: 1));
  }
  await t.runAsync(() => GoogleFonts.pendingFonts());
  await t.pump(const Duration(milliseconds: 500));
}

Future<void> shot(WidgetTester t, String name) async {
  await t.runAsync(() async {
    final boundary = t.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
    final img = await boundary.toImage(pixelRatio: 2);
    final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!;
    final dir = Directory(Platform.environment['SHOT_DIR'] ?? 'build/screenshots')..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes.buffer.asUint8List());
  });
}

Future<void> pumpApp(WidgetTester t, Widget home) async {
  t.view.physicalSize = const Size(1080, 2200);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.resetPhysicalSize);
  await t.pumpWidget(ChangeNotifierProvider(
    create: (_) => ThemeProvider(),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.light, scaffoldBackgroundColor: const Color(0xFFE9F0ED), useMaterial3: true),
      darkTheme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: const Color(0xFF0C2226), useMaterial3: true),
      themeMode: ThemeMode.dark,
      home: home,
    ),
  ));
  await settle(t);
}

void main() {
  late AppDatabase db;

  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({'onboarding_complete': true, 'model_prompt_shown': true, 'user_name': 'XD'});
    await PreferencesStore.init();
    db = AppDatabase(NativeDatabase.memory());
    VoidStore.useRepository(DriftItemRepository(db));
  });
  tearDown(() => db.close());

  testWidgets('home', (t) async {
    await loadFonts();
    await VoidStore.addRaw(sample);
    await pumpApp(t, const HomeScreen());
    await shot(t, 'home');
  });

  testWidgets('splash', (t) async {
    await loadFonts();
    await pumpApp(t, const SplashScreen());
    await shot(t, 'splash');
  });

  testWidgets('home_empty', (t) async {
    await loadFonts();
    await pumpApp(t, const HomeScreen());
    await shot(t, 'home_empty');
  });

  testWidgets('detail_link', (t) async {
    await loadFonts();
    await pumpApp(t, ItemDetailScreen(item: sample[0], onDelete: () {}));
    await shot(t, 'detail_link');
  });

  testWidgets('detail_note', (t) async {
    await loadFonts();
    await pumpApp(t, ItemDetailScreen(item: sample[1].copyWith(content: 'Hike on Saturday morning.\n\nFinish the book (50 pages left).\n\nFix the bike: chain + brakes.'), onDelete: () {}));
    await shot(t, 'detail_note');
  });

  testWidgets('profile', (t) async {
    await loadFonts();
    await VoidStore.addRaw(sample);
    await pumpApp(t, const ProfileScreen());
    await shot(t, 'profile');
  });

  testWidgets('trash', (t) async {
    await loadFonts();
    await VoidStore.addRaw([it(1, 'note', 'Old draft', summary: 'Superseded by the new plan.', deleted: true), it(2, 'link', 'Expired promo', content: 'https://example.com', deleted: true)]);
    await pumpApp(t, const TrashScreen());
    await shot(t, 'trash');
  });

  testWidgets('onboarding', (t) async {
    await loadFonts();
    await pumpApp(t, const OnboardingScreen());
    await shot(t, 'onboarding');
  });

  testWidgets('manual_entry', (t) async {
    await loadFonts();
    await pumpApp(t, Scaffold(body: Align(alignment: Alignment.bottomCenter, child: ManualEntryOverlay(onSave: () {}))));
    await shot(t, 'manual_entry');
  });

  testWidgets('drawer', (t) async {
    await loadFonts();
    await VoidStore.addRaw(sample);
    await pumpApp(t, Scaffold(body: Row(children: [SizedBox(width: 304, child: VoidDrawer(onReturnFromTrash: () {}))])));
    await shot(t, 'drawer');
  });

  testWidgets('about', (t) async {
    await loadFonts();
    await pumpApp(t, const AboutScreen());
    await shot(t, 'about');
  });

  testWidgets('tag_dialog', (t) async {
    await loadFonts();
    await pumpApp(t, Scaffold(body: Center(child: TagDialog(onAddTag: (_) {}))));
    await shot(t, 'tag_dialog');
  });

  testWidgets('share_sheet', (t) async {
    await loadFonts();
    await pumpApp(t, Scaffold(body: Align(alignment: Alignment.bottomCenter, child: ShareSheet(item: sample[0], onOriginalFile: () {}, onMarkdown: () {}, onText: () {}, onPdf: (_) async {}, onWebsite: (_) async {}))));
    await shot(t, 'share_sheet');
  });

  for (var n = 2; n <= 4; n++) {
    testWidgets('onboarding_$n', (t) async {
      await loadFonts();
      await pumpApp(t, const OnboardingScreen());
      for (var k = 1; k < n; k++) {
        await t.tap(find.byIcon(Icons.arrow_forward_rounded).last, warnIfMissed: false);
        await settle(t, ms: 200);
      }
      await shot(t, 'onboarding_$n');
    });
  }
}
