import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_models.dart';
import 'package:takarkuy_apk/features/recipe_book/widgets/recipe_visual.dart';

void main() {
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
      expect(
        resolveRecipeVisual(recipeName: 'Sayur Bening Bayam').creditLabel,
        isNot(contains('Kresnanta')),
      );
    });

    test('mempertahankan foto API yang bersih dan mengganti foto API yang kurang fokus', () {
      const cleanApiPhoto = RecipePhoto(
        imageUrl: 'https://upload.wikimedia.org/wikipedia/commons/5/5d/Asam_padeh_ikan_1.jpg',
        creator: 'Onyaso',
        licenseName: 'CC BY-SA 4.0',
      );
      final exact = resolveRecipeVisual(
        recipeName: 'Asam Padeh Ikan Tongkol',
        apiPhoto: cleanApiPhoto,
      );
      expect(exact.isIllustrative, isFalse);
      expect(exact.imageUrl, cleanApiPhoto.imageUrl);
      expect(exact.creditLabel, 'Foto: Onyaso (CC BY-SA 4.0)');

      const noisyApiPhoto = RecipePhoto(
        imageUrl:
            'https://upload.wikimedia.org/wikipedia/commons/3/3c/Ayam_Penyet_dengan_minuman_es_teh.jpg',
        creator: 'Dicky',
        licenseName: 'CC0',
      );
      final replaced = resolveRecipeVisual(
        recipeName: 'Ayam Penyet Sambal Bawang',
        apiPhoto: noisyApiPhoto,
      );
      expect(replaced.isIllustrative, isTrue);
      expect(replaced.creditLabel, contains('Ilustrasi penyajian'));
    });

    test('memberikan foto kurasi CC untuk resep populer tanpa foto API, dan kanvas vektor untuk kombinasi unik', () {
      final nasiGoreng = resolveRecipeVisual(
        recipeName: 'Nasi Goreng Kampung Pedas',
      );
      expect(nasiGoreng.hasPhoto, isTrue);
      expect(nasiGoreng.isIllustrative, isTrue);
      expect(nasiGoreng.creditLabel, contains('BPPrice'));

      final uniqueRecipe = resolveRecipeVisual(
        recipeName: 'Perkedel Kentang Kornet Rumahan',
      );
      expect(uniqueRecipe.hasPhoto, isFalse);
      expect(uniqueRecipe.category, CulinaryCategory.general);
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
