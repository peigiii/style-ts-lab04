// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:style_ts/database.dart';
import 'package:style_ts/main.dart';
import 'package:style_ts/theme_prefs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  final values = <String, String>{};
  bool failWrite = false;
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    db = await AppDatabase.open(inMemoryDatabasePath);
  });
  tearDownAll(() => db.close());
  testWidgets('signup, validation, style, theme, back, logout and reload', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          final args = call.arguments as Map;
          if (call.method == 'read') return values[args['key']];
          if (call.method == 'write') {
            if (failWrite) throw PlatformException(code: 'failed');
            values[args['key'] as String] = args['value'] as String;
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
      }
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const StyleApp());
    await settle();
    await tester.tap(find.text('Sign up'));
    await settle();
    await tester.enterText(find.byType(TextField).at(0), 'student');
    await tester.enterText(find.byType(TextField).at(1), 'secret1');
    await tester.tap(find.text('Create account'));
    await settle();
    expect(find.text('Please enter a valid email.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'demo@test.com');
    await tester.tap(find.text('Create account'));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await settle();
    expect(find.text('Pick an aesthetic'), findsOneWidget);
    await tester.ensureVisible(find.text('Rock Punk'));
    await tester.tap(find.text('Rock Punk'));
    await settle();
    await tester.tap(find.text('Save my aesthetic'));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await settle();
    expect(find.text('My Wardrobe'), findsOneWidget);
    await tester.tap(find.text('Add your first fit'));
    await settle();
    await tester.ensureVisible(find.text('Save outfit'));
    await tester.tap(find.text('Save outfit'));
    await settle();
    expect(find.text('Take a photo of your outfit first.'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle();
    await tester.tap(find.byTooltip('Switch to light theme'));
    await settle();
    expect(values[ThemePrefs.key], 'light');
    expect(
      Theme.of(tester.element(find.text('My Wardrobe'))).brightness,
      Brightness.light,
    );
    failWrite = true;
    await tester.tap(find.byTooltip('Switch to dark theme'));
    await settle();
    expect(
      find.text('Could not save theme. Please try again.'),
      findsOneWidget,
    );
    expect(values[ThemePrefs.key], 'light');
    failWrite = false;
    await tester.binding.handlePopRoute();
    await settle();
    expect(find.text('Save my aesthetic'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('Save my aesthetic'))).brightness,
      Brightness.light,
    );
    await tester.tap(find.byTooltip('Back to my wardrobe'));
    await settle();
    await tester.tap(find.byTooltip('Log out'));
    await settle();
    expect(find.text('Log in'), findsWidgets);
    expect(
      Theme.of(tester.element(find.byType(TextField).first)).brightness,
      Brightness.light,
    );
    await tester.pumpWidget(const SizedBox());
    await settle();
    final loaded = await ThemePrefs.loadThemeMode();
    await tester.pumpWidget(StyleApp(initialIsDarkMode: loaded));
    await settle();
    expect(
      Theme.of(tester.element(find.byType(TextField).first)).brightness,
      Brightness.light,
    );
    expect(tester.takeException(), isNull);
  });
}
