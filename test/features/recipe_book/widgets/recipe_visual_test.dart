import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takarkuy_apk/core/api/api_config.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_models.dart';
import 'package:takarkuy_apk/features/recipe_book/widgets/recipe_visual.dart';

void main() {
  group('detectCulinaryCategory', () {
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
  });

  testWidgets('foto dari server dimuat dari alamat backend', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RecipeVisual(
          recipeName: 'Ayam Bakar Taliwang',
          photo: RecipePhoto(imageUrl: '/static/catalog/recipe_photos/taliwang.jpg'),
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image)).image as ResizeImage;
    expect(
      (image.imageProvider as NetworkImage).url,
      ApiConfig.url('/static/catalog/recipe_photos/taliwang.jpg'),
    );
    // Pengambilan foto gagal di tes, jadi ilustrasi yang tampil.
    await tester.pumpAndSettle();
    expect(find.byType(RecipeArtworkCanvas), findsWidgets);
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
