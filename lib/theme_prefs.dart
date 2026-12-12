import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Final practical: one encrypted app-wide preference, independent of login.
class ThemePrefs {
  static const key = 'app_theme_mode';
  // RSA OAEP wraps the AES-GCM storage key using Android Keystore.
  // A key error must not silently erase existing secure values.
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: false),
  );

  static Future<bool> loadThemeMode() async {
    try {
      return await _storage.read(key: key) != 'light';
    } on PlatformException {
      debugPrint('Secure theme preference unavailable; using dark mode.');
      return true;
    } on MissingPluginException {
      debugPrint('Secure storage plugin unavailable; using dark mode.');
      return true;
    }
  }

  /// Propagate write errors so the UI can report that persistence failed.
  static Future<void> saveThemeMode(bool isDarkMode) =>
      _storage.write(key: key, value: isDarkMode ? 'dark' : 'light');
}
