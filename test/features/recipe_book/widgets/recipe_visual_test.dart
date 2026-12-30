import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_models.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_photo_catalog.dart';
import 'package:takarkuy_apk/features/recipe_book/widgets/recipe_visual.dart';

void main() {
  setUp(() {
    RecipeVisualRegistry.instance.clear();
    RecipeAssetPhotos.instance.debugSetPhotos(const {});
  });
  tearDown(() => RecipeAssetPhotos.instance.debugReset());

  group('detectCulinaryCategory & resolveRecipeVisual', () {
    test('mengenali kategori masakan Indonesia dari judul resep', () {
      expect(
        detectCulinaryCategory('Asam Padeh Ikan Tongkol'),
        CulinaryCategory.seafood,
      );
      expect(
        detectCulinaryCategory('Ayam Bakar Kecap Manis'),
        CulinaryCategory.poultry,
      );
      expect(
        detectCulinaryCategory('Sayur Bening Bayam Jagung'),
        CulinaryCategory.greensSoup,
      );
      expect(
        detectCulinaryCategory('Orek Tahu Tempe'),
        CulinaryCategory.tofuTempehEgg,
      );
      expect(
        detectCulinaryCategory('Nasi Goreng Kampung'),
        CulinaryCategory.riceNoodleWok,
      );
    });

    test('mencocokkan kata utuh: bayam bukan ayam', () {
      expect(
        detectCulinaryCategory('Tumis Bayam Bawang Putih'),
        CulinaryCategory.greensSoup,
      );
    });

    test('foto terverifikasi dipakai per kode', () {
      final byCode = resolveRecipeVisual(
        recipeName: 'Asam Padeh Ikan Tongkol',
        recipeCode: 'RCP-MDL-0790',
      );
      expect(byCode.imageUrl, contains('Asam_padeh_ikan_1.jpg'));
      expect(byCode.creditLabel, 'Foto: Onyaso (CC BY-SA 4.0)');
    });

    test('tidak ada foto kembar dari kata kunci mirip', () {
      final similar = resolveRecipeVisual(
        recipeName: 'Asam Padeh Tahu Patin Buncis',
        recipeCode: 'RCP-MDL-0208',
      );
      expect(similar.hasPhoto, isFalse);

      final nasiGoreng = resolveRecipeVisual(
        recipeName: 'Nasi Goreng Kampung Pedas',
      );
      expect(nasiGoreng.hasPhoto, isFalse);
    });

    test('foto scraper eksternal dari server yang belum diverifikasi diblokir penuh', () {
      const badPhoto = RecipePhoto(
        imageUrl:
            'https://upload.wikimedia.org/wikipedia/commons/1/1a/Ayam_Bakar_Taliwang_Bang_Tangu.jpg',
        creator: 'X',
        licenseName: 'CC BY-SA 4.0',
      );
      final taliwang = resolveRecipeVisual(
        recipeName: 'Ayam Bakar Taliwang',
        recipeCode: 'RCP-MDL-1157',
        apiPhoto: badPhoto,
      );
      expect(taliwang.imageUrl, isNot(badPhoto.imageUrl));
      expect(isAcceptableApiPhoto(badPhoto.imageUrl), isFalse);

      // Foto scraper acak (mis. roti Thali India pada Nasi Goreng / daging pada buah) juga ditolak.
      const mismatchedScraper = RecipePhoto(
        imageUrl:
            'https://upload.wikimedia.org/wikipedia/commons/4/4a/Indian_Fish_Thali.jpg',
        creator: 'Y',
        licenseName: 'CC BY-SA 4.0',
      );
      final unmappedCombo = resolveRecipeVisual(
        recipeName: 'Nasi + Tumis Pakcoy Telur',
        recipeCode: 'RCP-MVP-033',
        apiPhoto: mismatchedScraper,
      );
      expect(unmappedCombo.hasPhoto, isFalse);
      expect(isAcceptableApiPhoto(mismatchedScraper.imageUrl), isFalse);
    });

    test('satu URL server hanya dipakai satu resep dan path relatif dinormalisasi', () {
      const shared = RecipePhoto(imageUrl: '/resep/ulasan/foto/12/?v=1');
      final first = resolveRecipeVisual(
        recipeName: 'Sop Ayam Kampung',
        apiPhoto: shared,
      );
      expect(first.imageUrl, startsWith('http'));
      expect(first.imageUrl, endsWith('/resep/ulasan/foto/12/?v=1'));

      // Resep yang sama boleh memakai lagi; resep lain tidak.
      expect(
        resolveRecipeVisual(recipeName: 'Sop Ayam Kampung', apiPhoto: shared)
            .imageUrl,
        first.imageUrl,
      );
      expect(
        resolveRecipeVisual(recipeName: 'Sop Ayam Bening', apiPhoto: shared)
            .hasPhoto,
        isFalse,
      );
    });

    test('foto lokal assets/images/recipes/ menjadi prioritas utama (1-297)', () {
      final mapped = mapAssetFilesToCodes(const [
        'assets/images/recipes/1.jpeg',
        'assets/images/recipes/202.jpg',
        'assets/images/recipes/297.jpg',
        'assets/images/recipes/RCP-MDL-1157.png',
        'assets/images/recipes/catatan.txt',
        'assets/images/recipes/999.jpg',
        'assets/images/logo.png',
      ]);
      expect(mapped, {
        'RCP-MDL-0790': 'assets/images/recipes/1.jpeg',
        'RCP-MDL-0550': 'assets/images/recipes/202.jpg',
        'RCP-MDL-0090': 'assets/images/recipes/297.jpg',
        'RCP-MDL-1157': 'assets/images/recipes/RCP-MDL-1157.png',
      });

      RecipeAssetPhotos.instance.debugSetPhotos(mapped);
      final local = resolveRecipeVisual(recipeName: 'Ayam Bakar Taliwang', recipeCode: 'RCP-MDL-1157');
      expect(local.assetPath, 'assets/images/recipes/RCP-MDL-1157.png');
      expect(local.hasPhoto, isTrue);
      expect(local.creditLabel, isNull);

      final rendang = resolveRecipeVisual(recipeName: 'Rendang Daging Sapi', recipeCode: 'RCP-MDL-0550');
      expect(rendang.assetPath, 'assets/images/recipes/202.jpg');

      final last = resolveRecipeVisual(recipeName: 'Woku Telur Tahu Tempe', recipeCode: 'RCP-MDL-0090');
      expect(last.assetPath, 'assets/images/recipes/297.jpg');
    });

    test('tabel katalog berisi 297 kode unik', () {
      expect(catalogRecipeCodes, hasLength(297));
      expect(catalogRecipeCodes.toSet(), hasLength(297));
    });

    test('75 foto bundel langsung tersedia sinkron sejak startup (untuk Beranda)', () {
      RecipeAssetPhotos.instance.debugReset();
      expect(RecipeAssetPhotos.instance.photosByCode.value, hasLength(75));
      final rendang = resolveRecipeVisual(recipeName: 'Rendang Daging Sapi', recipeCode: 'RCP-MDL-0550');
      expect(rendang.assetPath, 'assets/images/recipes/202.jpg');
    });

    test('foto yang dikoreksi sama dengan web dan menampilkan kredit', () {
      RecipeAssetPhotos.instance.debugReset();
      final taliwang = resolveRecipeVisual(recipeName: 'Ayam Bakar Taliwang', recipeCode: 'RCP-MDL-1157');
      expect(taliwang.hasAssetPhoto, isFalse);
      expect(taliwang.imageUrl, startsWith('http'));
      expect(taliwang.imageUrl, endsWith('/static/catalog/recipe_photos/775e93150c-Ayam_bakar_khas_Taliwang_2.jpg'));
      expect(taliwang.creditLabel, 'Foto: Midori (CC BY 3.0)');
    });

    test('foto terverifikasi berkredit, satu URL satu resep, tidak tertutup foto bundel', () {
      final urls = verifiedPhotosByCode.values.map((photo) => photo.imageUrl).toList();
      expect(urls.toSet(), hasLength(urls.length));
      final bundled = mapAssetFilesToCodes(bundledRecipePhotoAssets);
      for (final MapEntry(key: code, value: photo) in verifiedPhotosByCode.entries) {
        expect(catalogRecipeCodes, contains(code));
        expect(photo.creator, isNotEmpty, reason: code);
        expect(photo.licenseName, isNotEmpty, reason: code);
        if (photo.imageUrl.startsWith('/static/')) expect(bundled, isNot(contains(code)));
      }
    });
  });

  testWidgets('RecipeVisual merender kanvas CustomPaint dengan label kategori saat tidak ada foto', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            height: 170,
            child: RecipeVisual(
              recipeName: 'Sup Labu Air Segar',
            ),
          ),
        ),
      ),
    );

    expect(find.byType(RecipeArtworkCanvas), findsOneWidget);
    expect(find.text('Sayur & Kuah Segar'), findsOneWidget);
  });
}
