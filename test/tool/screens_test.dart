// Screenshot loop: renders every screen at phone size to PNG files in
// $SHOT_DIR (default build/screenshots). Run:
//   SHOT_DIR=docs/screenshots/crafted flutter test test/tool/screens_test.dart
// It asserts nothing visual; it fails only if a screen throws while building.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:void_space/data/db/app_database.dart';
import 'package:void_space/data/models/void_item.dart';
import 'package:void_space/data/repositories/drift_item_repository.dart';
import 'package:void_space/data/stores/preferences_store.dart';
import 'package:void_space/data/stores/void_store.dart';
import 'package:void_space/ui/index/index_screen.dart';
import 'package:void_space/ui/item/item_screen.dart';
import 'package:void_space/ui/item/share_options.dart';
import 'package:void_space/ui/kit/kind.dart';
import 'package:void_space/ui/kit/shelf_picker.dart';
import 'package:void_space/ui/onboarding/onboarding_screen.dart';
import 'package:void_space/ui/share/share_drop_screen.dart';
import 'package:void_space/ui/splash/splash_screen.dart';
import 'package:void_space/ui/theme/theme_provider.dart';
import 'package:void_space/ui/theme/vs_theme.dart';
import 'package:void_space/ui/vault/about_screen.dart';
import 'package:void_space/ui/vault/trash_screen.dart';
import 'package:void_space/ui/vault/vault_screen.dart';
import 'package:void_space/ui/vault_model.dart';

final now = DateTime.now();
DateTime at(int daysAgo, int h, int m) => DateTime(now.year, now.month, now.day - daysAgo, h, m);

VoidItem it(
  String id,
  String type,
  String title,
  DateTime when, {
  String? tldr,
  String? summary,
  List<String> tags = const [],
  String content = '',
  String? image,
  bool deleted = false,
}) => VoidItem(
  id: id,
  type: type,
  content: content.isEmpty ? title : content,
  title: title,
  summary: summary ?? tldr,
  tldr: tldr,
  imageUrl: image,
  createdAt: when,
  tags: tags,
  isDeleted: deleted,
);

late String photoPath;

List<VoidItem> sample() => [
  it(
    '1',
    'link',
    'How Flutter renders a frame',
    at(0, 9, 42),
    tldr: 'Build, layout, paint and raster: the four stages every frame goes through.',
    summary: 'A walk through the engine pipeline with timings for each stage and where jank usually hides.',
    tags: ['flutter', 'engine'],
    content: 'https://docs.flutter.dev/perf/rendering',
  ),
  it('2', 'note', 'Gift idea for Mira', at(0, 8, 10), content: 'The ceramic pour-over set from the Sunday market. Ask about the blue glaze.', tags: ['people']),
  it(
    '3',
    'image',
    'Whiteboard: sync plan',
    at(1, 18, 25),
    tldr: 'Three boxes: device, queue, server. Arrows only go one way.',
    tags: ['work'],
    image: photoPath,
  ),
  it(
    '4',
    'note',
    'Meeting notes: roadmap',
    at(1, 11, 5),
    content: 'Ship search first.\n\nDefer sync until the queue design is settled.\n\nAsk Dev about crash-free sessions.',
    tags: ['work'],
  ),
  it('5', 'pdf', 'Lease agreement.pdf', at(3, 16, 40), tldr: 'Signed copy. Renewal is due in March.', content: 'PDF • 0.4MB', tags: ['home']),
  it(
    '6',
    'link',
    'SQLite WAL mode explained',
    at(23, 22, 15),
    tldr: 'Why readers do not block writers, with diagrams of the write-ahead log.',
    tags: ['sqlite', 'db'],
    content: 'https://sqlite.org/wal.html',
  ),
  it(
    '7',
    'link',
    'The case for boring technology',
    at(9, 7, 30),
    tldr: 'Spend innovation tokens where they matter.',
    tags: ['engineering'],
    content: 'https://mcfunley.com/choose-boring-technology',
  ),
];

Future<void> loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final l = FontLoader(name);
    for (final f in files) {
      final file = File(f);
      if (file.existsSync()) l.addFont(Future.value(ByteData.view(Uint8List.fromList(file.readAsBytesSync()).buffer)));
    }
    await l.load();
  }

  final root = Platform.environment['FLUTTER_ROOT'] ?? '';
  await family('MaterialIcons', ['$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  await family('Instrument', [
    for (final w in [400, 500, 600, 700]) 'assets/fonts/Instrument-$w.ttf',
  ]);
}

/// A soft "photo" so image items have something real to show.
void writePhoto(String path) {
  final im = img.Image(width: 900, height: 700);
  for (var y = 0; y < im.height; y++) {
    for (var x = 0; x < im.width; x++) {
      final t = (x / im.width) * 0.5 + (y / im.height) * 0.5;
      final v = (238 - 26 * t).round();
      img.drawPixel(im, x, y, img.ColorRgb8(v, v, v - 4));
    }
  }
  final marker = img.ColorRgb8(30, 30, 34);
  final blue = img.ColorRgb8(28, 64, 150);
  for (final x in [80, 360, 640]) {
    img.drawRect(im, x1: x, y1: 120, x2: x + 200, y2: 250, color: marker, thickness: 5);
  }
  for (final x in [280, 560]) {
    img.drawLine(im, x1: x + 10, y1: 185, x2: x + 70, y2: 185, color: blue, thickness: 5);
    img.drawLine(im, x1: x + 58, y1: 173, x2: x + 72, y2: 185, color: blue, thickness: 5);
    img.drawLine(im, x1: x + 58, y1: 197, x2: x + 72, y2: 185, color: blue, thickness: 5);
  }
  for (var i = 0; i < 5; i++) {
    img.drawLine(im, x1: 90, y1: 370 + i * 56, x2: 90 + 260 + (i * 97 % 380), y2: 372 + i * 56, color: marker, thickness: 4);
  }
  File(path).writeAsBytesSync(img.encodeJpg(im, quality: 85));
}

Future<void> settle(WidgetTester t, {int ms = 400}) async {
  await t.runAsync(() => Future.delayed(Duration(milliseconds: ms)));
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

Future<void> shot(WidgetTester t, String name) async {
  await t.runAsync(() async {
    final boundary = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    final dir = Directory(Platform.environment['SHOT_DIR'] ?? 'build/screenshots')..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes.buffer.asUint8List());
  });
}

Future<void> pumpApp(WidgetTester t, Widget home, {bool dark = false}) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.75;
  t.view.padding = const FakeViewPadding(top: 66, bottom: 44);
  addTearDown(t.view.reset);
  // Decode the photo for real before any widget asks for it under the fake clock.
  await t.runAsync(() async {
    for (final w in [900, 132, null]) {
      final provider = w == null ? FileImage(File(photoPath)) as ImageProvider : ResizeImage(FileImage(File(photoPath)), width: w);
      final done = Completer<void>();
      provider
          .resolve(ImageConfiguration.empty)
          .addListener(
            ImageStreamListener(
              (_, _) {
                if (!done.isCompleted) done.complete();
              },
              onError: (_, _) {
                if (!done.isCompleted) done.complete();
              },
            ),
          );
      await done.future;
    }
  });
  await t.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('shot'),
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(lazy: false, create: (_) => VaultModel(listen: false)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildVsTheme(Brightness.light),
          darkTheme: buildVsTheme(Brightness.dark),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          home: home,
        ),
      ),
    ),
  );
  addTearDown(() => t.pumpWidget(const SizedBox()));
  await settle(t);
}

BuildContext ctxOf<T>(WidgetTester t) => t.element(find.byType(T).first);

void main() {
  late AppDatabase db;

  setUpAll(() {
    final d = Directory.systemTemp.createTempSync('vs_shots');
    photoPath = '${d.path}/whiteboard.jpg';
    writePhoto(photoPath);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'onboarding_complete': true,
      'model_prompt_shown': true,
      'user_name': 'XD',
      'recent_queries': ['database locks', 'gift for Mira'],
    });
    await PreferencesStore.init();
    db = AppDatabase(NativeDatabase.memory());
    VoidStore.useRepository(DriftItemRepository(db));
  });
  tearDown(() async => db.close());

  Future<void> withItems() => VoidStore.addRaw(sample());

  testWidgets('splash', (t) async {
    await loadFonts();
    await pumpApp(t, const SplashScreen(autoStart: false));
    await shot(t, 'splash');
  });

  testWidgets('splash_locked', (t) async {
    await loadFonts();
    await pumpApp(t, const SplashScreen(autoStart: false, showLocked: true));
    await shot(t, 'splash_locked');
  });

  testWidgets('onboarding', (t) async {
    await loadFonts();
    await pumpApp(t, const OnboardingScreen());
    await shot(t, 'onboarding');
  });

  testWidgets('index', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const IndexScreen());
    await shot(t, 'index');
    await t.drag(find.byType(ListView).first, const Offset(0, -600));
    await settle(t, ms: 100);
    await shot(t, 'index_scrolled');
  });

  testWidgets('index_night', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const IndexScreen(), dark: true);
    await shot(t, 'index_night');
  });

  testWidgets('index_empty', (t) async {
    await loadFonts();
    await pumpApp(t, const IndexScreen());
    await shot(t, 'index_empty');
  });

  testWidgets('index_select', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const IndexScreen());
    final vault = Provider.of<VaultModel>(ctxOf<IndexScreen>(t), listen: false);
    vault.toggle('1');
    vault.toggle('3');
    await settle(t, ms: 100);
    await shot(t, 'index_select');
  });

  testWidgets('index_recent', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const IndexScreen(focusField: true));
    await shot(t, 'index_recent');
  });

  for (final c in [
    ('index_typing_link', 'https://sqlite.org/lang_upsert.html', false),
    ('index_typing_note', 'Book the dentist for after the 20th', false),
    ('index_search', 'work', false),
    ('index_search_night', 'sqlite', true),
    ('index_search_none', 'zebra crossing', false),
  ]) {
    testWidgets(c.$1, (t) async {
      await loadFonts();
      await withItems();
      await pumpApp(t, IndexScreen(initialQuery: c.$2), dark: c.$3);
      await settle(t);
      await shot(t, c.$1);
    });
  }

  testWidgets('index_links', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const IndexScreen(initialKind: Kind.link));
    await shot(t, 'index_links');
  });

  testWidgets('index_shelf', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const IndexScreen(initialShelf: 'work'));
    await shot(t, 'index_shelf');
  });

  testWidgets('sheet_add', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const IndexScreen());
    await t.tap(find.text('Add'));
    await settle(t);
    await shot(t, 'sheet_add');
  });

  testWidgets('sheet_shelves', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const IndexScreen());
    await t.tap(find.text('Shelves'));
    await settle(t);
    await shot(t, 'sheet_shelves');
  });

  testWidgets('item_link', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, ItemScreen(item: sample()[0]));
    await shot(t, 'item_link');
  });

  testWidgets('item_note', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, ItemScreen(item: sample()[3]));
    await shot(t, 'item_note');
  });

  testWidgets('item_image', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, ItemScreen(item: sample()[2]));
    await shot(t, 'item_image');
  });

  testWidgets('item_file_night', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, ItemScreen(item: sample()[4]), dark: true);
    await shot(t, 'item_file_night');
  });

  testWidgets('item_edit', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, ItemScreen(item: sample()[1], loadRelated: false));
    await t.tap(find.text('Edit'));
    await settle(t, ms: 100);
    await shot(t, 'item_edit');
  });

  testWidgets('sheet_confirm', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, ItemScreen(item: sample()[1], loadRelated: false));
    await t.tap(find.text('Trash'));
    await settle(t);
    await shot(t, 'sheet_confirm');
  });

  testWidgets('shelf_picker', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, ItemScreen(item: sample()[1]));
    pickShelf(ctxOf<ItemScreen>(t));
    await settle(t);
    await shot(t, 'shelf_picker');
  });

  testWidgets('share_options', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, ItemScreen(item: sample()[0]));
    showShareOptions(ctxOf<ItemScreen>(t), sample()[0]);
    await settle(t);
    await shot(t, 'share_options');
  });

  testWidgets('vault', (t) async {
    await loadFonts();
    await withItems();
    await VoidStore.addRaw([it('t1', 'note', 'Old draft', at(40, 9, 0), deleted: true)]);
    await pumpApp(t, const VaultScreen());
    await shot(t, 'vault');
    await t.drag(find.byType(ListView).first, const Offset(0, -1200));
    await settle(t, ms: 100);
    await shot(t, 'vault_scrolled');
  });

  testWidgets('vault_night', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const VaultScreen(), dark: true);
    await shot(t, 'vault_night');
  });

  testWidgets('trash', (t) async {
    await loadFonts();
    await VoidStore.addRaw([
      it('t1', 'note', 'Old draft of the plan', at(12, 9, 0), deleted: true),
      it('t2', 'link', 'Expired promo code page', at(30, 9, 0), content: 'https://example.com', deleted: true),
      it('t3', 'image', 'Blurry receipt', at(2, 9, 0), deleted: true),
    ]);
    await pumpApp(t, const TrashScreen());
    await shot(t, 'trash');
  });

  testWidgets('trash_empty', (t) async {
    await loadFonts();
    await pumpApp(t, const TrashScreen());
    await shot(t, 'trash_empty');
  });

  testWidgets('about', (t) async {
    await loadFonts();
    await pumpApp(t, const AboutScreen());
    await shot(t, 'about');
  });

  for (final c in [
    ('share_drop', DropPhase.dropped, 'SQLite WAL mode explained'),
    ('share_drop_keeping', DropPhase.dropping, null),
    ('share_drop_duplicate', DropPhase.duplicate, 'How Flutter renders a frame'),
    ('share_drop_failed', DropPhase.failed, null),
  ]) {
    testWidgets(c.$1, (t) async {
      await loadFonts();
      await pumpApp(t, ShareDropScreen(preview: (c.$2, c.$3, Kind.link)));
      await shot(t, c.$1);
    });
  }
}
