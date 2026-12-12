// Flutter 3.50 deprecates this facade; retained for the lecturer's lab API.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'aesthetic_screen.dart';
import 'auth_screen.dart';
import 'database.dart';
import 'models.dart';
import 'theme.dart';
import 'theme_prefs.dart';
import 'wardrobe_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  db = await AppDatabase.open();
  final isDarkMode = await ThemePrefs.loadThemeMode();
  runApp(StyleApp(initialIsDarkMode: isDarkMode));
}

class StyleApp extends StatefulWidget {
  const StyleApp({super.key, this.initialIsDarkMode = true});
  final bool initialIsDarkMode;
  @override
  State<StyleApp> createState() => _StyleAppState();
}

class _StyleAppState extends State<StyleApp> {
  User? _user;
  bool _changingStyle = false;
  late bool _isDarkMode = widget.initialIsDarkMode;
  bool _themeSaving = false;
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  void _onLogin(User u) => setState(() {
    _user = u;
    _changingStyle = false;
  });
  void _onAestheticSaved(String id) => setState(() {
    _user = User(_user!.id, _user!.email, id);
    _changingStyle = false;
  });
  void _logout() => setState(() => _user = null);

  Future<void> _toggleTheme() async {
    if (_themeSaving) return;
    final next = !_isDarkMode;
    setState(() => _themeSaving = true);
    try {
      await ThemePrefs.saveThemeMode(next);
      if (mounted) setState(() => _isDarkMode = next);
    } catch (_) {
      _messenger.currentState?.showSnackBar(
        const SnackBar(
          content: Text('Could not save theme. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _themeSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = aestheticById(_user?.aesthetic);
    final accent = a == null ? AppColors.brand : Color(a.color);
    Widget screen;
    if (_user == null) {
      screen = AuthScreen(onLogin: _onLogin);
    } else if (_user!.aesthetic == null || _changingStyle) {
      screen = AestheticPickerScreen(
        user: _user!,
        onSaved: _onAestheticSaved,
        onCancel: _user!.aesthetic == null
            ? null
            : () => setState(() => _changingStyle = false),
        onLogout: _logout,
      );
    } else {
      screen = WardrobeScreen(
        key: ValueKey('${_user!.id}-${_user!.aesthetic}'),
        user: _user!,
        onChangeStyle: () => setState(() => _changingStyle = true),
        onLogout: _logout,
        isDarkMode: _isDarkMode,
        onToggleTheme: _themeSaving ? null : _toggleTheme,
      );
    }
    return MaterialApp(
      title: 'StyleTS',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messenger,
      theme: appTheme(accent, brightness: Brightness.light),
      darkTheme: appTheme(accent),
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
              .copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: pageBackground(context),
                systemNavigationBarIconBrightness: dark
                    ? Brightness.light
                    : Brightness.dark,
              ),
          child: child!,
        );
      },
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.03),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: screen,
      ),
    );
  }
}
