// Screenshot loop: renders every screen at phone size to PNG files in
// $SHOT_DIR (default build/screenshots). Run:
//   SHOT_DIR=docs/screenshots/from-scratch flutter test test/tool/screens_test.dart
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
import 'package:void_space/ui/capture/capture_sheet.dart';
import 'package:void_space/ui/collection/collection_screen.dart';
import 'package:void_space/ui/item/item_screen.dart';
import 'package:void_space/ui/item/share_options.dart';
import 'package:void_space/ui/kit/kind.dart';
import 'package:void_space/ui/onboarding/onboarding_screen.dart';
import 'package:void_space/ui/recall/recall_screen.dart';
import 'package:void_space/ui/share/share_drop_screen.dart';
import 'package:void_space/ui/shell/app_shell.dart';
import 'package:void_space/ui/splash/splash_screen.dart';
import 'package:void_space/ui/stream/stream_screen.dart';
import 'package:void_space/ui/theme/theme_provider.dart';
import 'package:void_space/ui/theme/vs_theme.dart';
import 'package:void_space/ui/vault/about_screen.dart';
import 'package:void_space/ui/vault/trash_screen.dart';
import 'package:void_space/ui/vault_model.dart';

final now = DateTime.now();
DateTime at(int daysAgo, int h, int m) => DateTime(now.year, now.month, now.day - daysAgo, h, m);

VoidItem it(String id, String type, String title, DateTime when,
        {String? tldr, String? summary, List<String> tags = const [], String content = '', String? image, bool deleted = false}) =>
    VoidItem(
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
      it('1', 'link', 'How Flutter renders a frame', at(0, 9, 42),
          tldr: 'Build, layout, paint and raster: the four stages every frame goes through.',
          summary: 'A walk through the engine pipeline with timings for each stage and where jank usually hides.',
          tags: ['flutter', 'engine'], content: 'https://docs.flutter.dev/perf/rendering'),
      it('2', 'note', 'Gift idea for Mira', at(0, 8, 10), content: 'The ceramic pour-over set from the Sunday market. Ask about the blue glaze.', tags: ['people']),
      it('3', 'image', 'Whiteboard: sync plan', at(1, 18, 25), tldr: 'Three boxes: device, queue, server. Arrows only go one way.', tags: ['work'], image: photoPath),
      it('4', 'note', 'Meeting notes: roadmap', at(1, 11, 5), content: 'Ship search first.\n\nDefer sync until the queue design is settled.\n\nAsk Dev about crash-free sessions.', tags: ['work']),
      it('5', 'pdf', 'Lease agreement.pdf', at(3, 16, 40), tldr: 'Signed copy. Renewal is due in March.', content: 'PDF • 0.4MB', tags: ['home']),
      it('6', 'link', 'SQLite WAL mode explained', at(23, 22, 15),
          tldr: 'Why readers do not block writers, with diagrams of the write-ahead log.', tags: ['sqlite', 'db'], content: 'https://sqlite.org/wal.html'),
      it('7', 'link', 'The case for boring technology', at(9, 7, 30), tldr: 'Spend innovation tokens where they matter.', tags: ['engineering'], content: 'https://mcfunley.com/choose-boring-technology'),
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
  await family('Bricolage', [for (final w in [500, 600, 700, 800]) 'assets/fonts/Bricolage-$w.ttf']);
  await family('Instrument', [for (final w in [400, 500, 600, 700]) 'assets/fonts/Instrument-$w.ttf']);
}

/// A soft "photo" so image items have something real to show.
void writePhoto(String path) {
  final im = img.Image(width: 900, height: 700);
  for (var y = 0; y < im.height; y++) {
    for (var x = 0; x < im.width; x++) {
      final t = y / im.height;
      img.drawPixel(im, x, y, img.ColorRgb8((236 - 30 * t).round(), (238 - 24 * t).round(), (240 - 10 * t).round()));
    }
  }
  img.fillRect(im, x1: 80, y1: 110, x2: 300, y2: 260, color: img.ColorRgb8(74, 54, 245), radius: 14);
  img.fillRect(im, x1: 360, y1: 110, x2: 580, y2: 260, color: img.ColorRgb8(31, 122, 140), radius: 14);
  img.fillRect(im, x1: 640, y1: 110, x2: 840, y2: 260, color: img.ColorRgb8(176, 103, 12), radius: 14);
  for (final x in [300, 580]) {
    img.drawLine(im, x1: x + 6, y1: 185, x2: x + 52, y2: 185, color: img.ColorRgb8(40, 40, 50), thickness: 6);
  }
  for (var i = 0; i < 5; i++) {
    img.fillRect(im, x1: 90, y1: 360 + i * 56, x2: 90 + 260 + (i * 97 % 380), y2: 380 + i * 56, color: img.ColorRgb8(60, 60, 75), radius: 8);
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
    for (final w in [600, null]) {
      final provider = w == null ? FileImage(File(photoPath)) as ImageProvider : ResizeImage(FileImage(File(photoPath)), width: w);
      final done = Completer<void>();
      provider.resolve(ImageConfiguration.empty).addListener(ImageStreamListener((_, _) {
        if (!done.isCompleted) done.complete();
      }, onError: (_, _) {
        if (!done.isCompleted) done.complete();
      }));
      await done.future;
    }
  });
  await t.pumpWidget(RepaintBoundary(
    key: const ValueKey('shot'),
    child: MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => VaultModel(listen: false)),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildVsTheme(Brightness.light),
        darkTheme: buildVsTheme(Brightness.dark),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        home: home,
      ),
    ),
  ));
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

  for (var p = 0; p < 4; p++) {
    testWidgets('onboarding_${p + 1}', (t) async {
      await loadFonts();
      await pumpApp(t, OnboardingScreen(initialPage: p));
      await shot(t, 'onboarding_${p + 1}');
    });
  }

  testWidgets('stream', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const AppShell());
    await shot(t, 'stream');
    await t.drag(find.byType(CustomScrollView).first, const Offset(0, -700));
    await settle(t, ms: 100);
    await shot(t, 'stream_scrolled');
  });

  testWidgets('stream_night', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const AppShell(), dark: true);
    await shot(t, 'stream_night');
  });

  testWidgets('stream_empty', (t) async {
    await loadFonts();
    await pumpApp(t, const AppShell());
    await shot(t, 'stream_empty');
  });

  testWidgets('stream_select', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const AppShell());
    final vault = Provider.of<VaultModel>(ctxOf<StreamScreen>(t), listen: false);
    vault.toggle('1');
    vault.toggle('3');
    await settle(t, ms: 100);
    await shot(t, 'stream_select');
  });

  testWidgets('capture', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const AppShell());
    openCapture(ctxOf<StreamScreen>(t), initialText: 'https://sqlite.org/lang_upsert.html');
    await settle(t);
    await shot(t, 'capture');
  });

  testWidgets('capture_note', (t) async {
    await loadFonts();
    await pumpApp(t, const AppShell());
    openCapture(ctxOf<StreamScreen>(t), initialText: 'Book the dentist for after the 20th.\nAsk about the night guard.');
    await settle(t);
    await shot(t, 'capture_note');
  });

  testWidgets('recall', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const AppShell(initialTab: 1));
    await shot(t, 'recall');
  });

  testWidgets('recall_night', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const AppShell(initialTab: 1), dark: true);
    await shot(t, 'recall_night');
  });

  testWidgets('recall_results', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const AppShell(initialTab: 1));
    await t.enterText(find.descendant(of: find.byType(RecallScreen), matching: find.byType(TextField)), 'work');
    await settle(t);
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t, ms: 100);
    await shot(t, 'recall_results');
  });

  testWidgets('collection_shelf', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const CollectionScreen(shelf: 'work'));
    await shot(t, 'collection_shelf');
  });

  testWidgets('collection_kind', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const CollectionScreen(kind: Kind.link));
    await shot(t, 'collection_kind');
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
    await t.tap(find.byTooltip('Edit'));
    await settle(t, ms: 100);
    await shot(t, 'item_edit');
  });

  testWidgets('shelf_picker', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, ItemScreen(item: sample()[1]));
    pickShelf(ctxOf<ItemScreen>(t), title: 'Add to a shelf');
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
    await pumpApp(t, const AppShell(initialTab: 2));
    await shot(t, 'vault');
    await t.drag(find.byType(ListView).first, const Offset(0, -1200));
    await settle(t, ms: 100);
    await shot(t, 'vault_scrolled');
  });

  testWidgets('vault_night', (t) async {
    await loadFonts();
    await withItems();
    await pumpApp(t, const AppShell(initialTab: 2), dark: true);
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

  testWidgets('about', (t) async {
    await loadFonts();
    await pumpApp(t, const AboutScreen());
    await shot(t, 'about');
  });

  testWidgets('share_drop', (t) async {
    await loadFonts();
    await pumpApp(t, const ShareDropScreen(preview: (DropPhase.dropped, 'SQLite WAL mode explained', Kind.link)));
    await shot(t, 'share_drop');
  });

  testWidgets('share_drop_duplicate', (t) async {
    await loadFonts();
    await pumpApp(t, const ShareDropScreen(preview: (DropPhase.duplicate, 'How Flutter renders a frame', Kind.link)));
    await shot(t, 'share_drop_duplicate');
  });
}
