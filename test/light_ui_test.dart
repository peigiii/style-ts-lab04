import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:style_ts/add_outfit_sheet.dart';
import 'package:style_ts/aesthetic_screen.dart';
import 'package:style_ts/auth_screen.dart';
import 'package:style_ts/models.dart';
import 'package:style_ts/outfit_view_page.dart';
import 'package:style_ts/theme.dart';

void main() {
  final user = User(1, 'demo@test.com', 'rock_punk');
  final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
  );
  final screens = <String, Widget Function()>{
    'login': () => AuthScreen(onLogin: (_) {}),
    'picker': () =>
        AestheticPickerScreen(user: user, onSaved: (_) {}, onLogout: () {}),
    'new fit': () => Scaffold(
      body: AddOutfitSheet(user: user, category: 'rock_punk'),
    ),
    'viewer': () => OutfitViewPage(
      outfit: Outfit(
        id: 1,
        userId: 1,
        category: 'rock_punk',
        title: 'Friday gig fit',
        notes: 'Leather, chains and boots',
        image: png,
        createdAt: '2026-11-27T15:39:00.000',
      ),
    ),
  };
  for (final size in {
    'small phone': const Size(375, 812),
    'landscape': const Size(915, 412),
    'desktop': const Size(1280, 800),
  }.entries) {
    for (final screen in screens.entries) {
      testWidgets('light ${screen.key} fits on ${size.key}', (tester) async {
        tester.view.physicalSize = size.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: appTheme(AppColors.brand, brightness: Brightness.light),
            home: MediaQuery(
              data: MediaQueryData(
                size: size.value,
                textScaler: TextScaler.linear(
                  size.key == 'small phone' ? 1.3 : 1,
                ),
                disableAnimations: true,
              ),
              child: screen.value(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
