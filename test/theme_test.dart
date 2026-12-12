import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:style_ts/theme.dart';
import 'package:style_ts/theme_prefs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  final values = <String, String>{};
  bool readFails = false, writeFails = false;
  setUp(() {
    values.clear();
    readFails = false;
    writeFails = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          final args = call.arguments as Map;
          if (call.method == 'read') {
            if (readFails) throw PlatformException(code: 'key_unavailable');
            return values[args['key']];
          }
          if (call.method == 'write') {
            if (writeFails) throw PlatformException(code: 'write_failed');
            values[args['key'] as String] = args['value'] as String;
          }
          return null;
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  test('missing and invalid preferences default to dark', () async {
    expect(await ThemePrefs.loadThemeMode(), isTrue);
    values[ThemePrefs.key] = 'invalid';
    expect(await ThemePrefs.loadThemeMode(), isTrue);
  });
  test('light preference is loaded', () async {
    values[ThemePrefs.key] = 'light';
    expect(await ThemePrefs.loadThemeMode(), isFalse);
  });
  test('both modes round trip through the exact secure storage key', () async {
    await ThemePrefs.saveThemeMode(false);
    expect(values, {'app_theme_mode': 'light'});
    expect(await ThemePrefs.loadThemeMode(), isFalse);
    await ThemePrefs.saveThemeMode(true);
    expect(values, {'app_theme_mode': 'dark'});
    expect(await ThemePrefs.loadThemeMode(), isTrue);
  });
  test('unavailable storage has a safe startup default', () async {
    readFails = true;
    expect(await ThemePrefs.loadThemeMode(), isTrue);
  });
  test('write failure is reported without a plaintext fallback', () async {
    writeFails = true;
    await expectLater(
      ThemePrefs.saveThemeMode(false),
      throwsA(isA<PlatformException>()),
    );
    expect(values, isEmpty);
  });
  test('every aesthetic has readable text in both theme modes', () {
    for (final brightness in Brightness.values) {
      for (final raw in [
        0xFF8D7B5A,
        0xFFD9A441,
        0xFFE0383E,
        0xFFB8A1E3,
        0xFF4FC3F7,
        0xFF7B5E3B,
        0xFF66BB6A,
      ]) {
        final theme = appTheme(Color(raw), brightness: brightness);
        final bg = theme.scaffoldBackgroundColor.computeLuminance();
        final fg = readable(
          Color(raw),
          brightness: brightness,
        ).computeLuminance();
        final ratio = fg > bg
            ? (fg + .05) / (bg + .05)
            : (bg + .05) / (fg + .05);
        expect(ratio, greaterThanOrEqualTo(4.5));
        expect(theme.brightness, brightness);
      }
    }
  });
}
