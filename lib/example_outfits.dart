import 'dart:convert';

import 'package:flutter/services.dart';

import 'database.dart';

/// Explicit, optional imports; camera captures remain a separate workflow.
/// Sources and credits travel with each persisted SQLite outfit.
Future<int> importExampleOutfits(
  AppDatabase store,
  int userId,
  String category, {
  AssetBundle? bundle,
}) async {
  final assets = bundle ?? rootBundle;
  final manifest = jsonDecode(
    await assets.loadString('assets/example_outfits/sources.json'),
  ) as List<dynamic>;
  // Read every asset before writing so missing bundled files cannot leave
  // a half-imported set. A retry skips any records saved before a DB error.
  final photos = await Future.wait(
    manifest.map((raw) async {
      final item = raw as Map<String, dynamic>;
      final data = await assets.load(item['asset'] as String);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    }),
  );
  final existing = await store.outfits(userId, category: category);
  var count = 0;
  for (var i = 0; i < manifest.length; i++) {
    final item = manifest[i] as Map<String, dynamic>;
    final marker = '[Pexels example ${item['id']}]';
    if (existing.any((outfit) => outfit.notes.startsWith(marker))) continue;
    await store.addOutfit(
      userId: userId,
      category: category,
      title: item['title'] as String,
      notes:
          '$marker\nImported example photo by ${item['author']}.\n'
          '${item['source']}\nLicense: ${item['license']}\n'
          'Internet example; not a camera capture.',
      image: photos[i],
    );
    count++;
  }
  return count;
}
