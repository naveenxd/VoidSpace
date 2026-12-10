// Visual smoke test: renders the real Home screen against an in-memory DB and
// writes PNGs to $SHOT_DIR (default: build/screenshots). Not a pixel-diff test.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:void_space/data/db/app_database.dart';
import 'package:void_space/data/models/void_item.dart';
import 'package:void_space/data/repositories/drift_item_repository.dart';
import 'package:void_space/data/stores/preferences_store.dart';
import 'package:void_space/data/stores/void_store.dart';
import 'package:void_space/ui/home/home_screen.dart';
import 'package:void_space/ui/theme/theme_provider.dart';

VoidItem it(int n, String type, String title, {String? summary, List<String> tags = const [], String content = ''}) => VoidItem(
    id: '$n', type: type, content: content.isEmpty ? title : content, title: title, summary: summary, tldr: summary, createdAt: DateTime(2026, 12, n), tags: tags);

Future<void> shot(WidgetTester t, String name) async {
  final key = GlobalKey();
  await t.runAsync(() async {
    final boundary = t.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
    final img = await boundary.toImage(pixelRatio: 2);
    final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!;
    final dir = Directory(Platform.environment['SHOT_DIR'] ?? 'build/screenshots')..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes.buffer.asUint8List());
  });
  expect(key, isNotNull);
}

void main() {
  testWidgets('home screen renders', (t) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({'onboarding_complete': true, 'model_prompt_shown': true});
    await PreferencesStore.init();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    VoidStore.useRepository(DriftItemRepository(db));
    await VoidStore.addRaw([
      it(9, 'link', 'How Flutter renders a frame', summary: 'A deep dive into the engine pipeline.', tags: ['flutter', 'engine'], content: 'https://docs.flutter.dev/perf'),
      it(8, 'note', 'Ideas for the weekend', summary: 'Hike, finish the book, fix the bike.', tags: ['life']),
      it(7, 'note', 'Groceries', tags: ['todo']),
      it(6, 'link', 'SQLite WAL mode explained', summary: 'Why readers do not block writers.', tags: ['sqlite', 'db'], content: 'https://sqlite.org/wal.html'),
      it(5, 'pdf', 'Tax return 2025.pdf', content: 'PDF • 0.4MB', tags: ['finance']),
      it(4, 'note', 'Meeting notes: roadmap', summary: 'Ship search, defer sync.', tags: ['work']),
    ]);

    t.view.physicalSize = const Size(1080, 2200);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.resetPhysicalSize);

    await t.pumpWidget(ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: Colors.black, useMaterial3: true),
        home: const HomeScreen(),
      ),
    ));
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 600)));
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(seconds: 2));
    await t.runAsync(() => GoogleFonts.pendingFonts());
    await t.pump(const Duration(seconds: 1));
    await shot(t, 'home');
  });
}
