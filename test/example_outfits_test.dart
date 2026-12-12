import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:style_ts/database.dart';
import 'package:style_ts/example_outfits.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  test(
    'bundled photos import once per user/category with JPEG bytes and credits',
    () async {
      final store = await AppDatabase.open(inMemoryDatabasePath);
      addTearDown(store.close);
      final a = await store.register('examples@test.com', 'secret1');
      final b = await store.register('other@test.com', 'secret1');
      expect(await importExampleOutfits(store, a.id, 'rock_punk'), 4);
      expect(await importExampleOutfits(store, a.id, 'rock_punk'), 0);
      final outfits = await store.outfits(a.id, category: 'rock_punk');
      expect(outfits.length, 4);
      for (final outfit in outfits) {
        expect(outfit.image.take(3), [255, 216, 255]);
        expect(outfit.image.length, greaterThan(10000));
        expect(outfit.notes, contains('https://www.pexels.com/photo/'));
        expect(outfit.notes, contains('not a camera capture'));
      }
      expect(await store.outfits(b.id), isEmpty);
      expect(await importExampleOutfits(store, b.id, 'rock_punk'), 4);
      expect(await importExampleOutfits(store, a.id, 'grunge'), 4);
      expect((await store.outfits(a.id, category: 'rock_punk')).length, 4);
    },
  );
}
