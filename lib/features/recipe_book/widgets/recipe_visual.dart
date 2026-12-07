import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';

import '../data/recipe_models.dart';

/// Kelompok visual masakan Nusantara untuk menentukan ilustrasi vektor & kurasi foto.
enum CulinaryCategory {
  seafood('Hidangan Ikan & Laut'),
  poultry('Hidangan Ayam & Unggas'),
  greensSoup('Sayur & Kuah Segar'),
  tofuTempehEgg('Tahu, Tempe & Telur'),
  riceNoodleWok('Nasi, Mie & Tumisan'),
  general('Masakan Rumahan');

  const CulinaryCategory(this.label);
  final String label;
}

/// Hasil resolusi visual satu resep: kategori kuliner, URL foto (bila cocok), serta teks kredit.
class ResolvedRecipeVisual {
  const ResolvedRecipeVisual({
    required this.category,
    this.imageUrl,
    this.creditLabel,
    this.isIllustrative = false,
  });

  final CulinaryCategory category;
  final String? imageUrl;
  final String? creditLabel;

  /// True bila foto berasal dari kurasi hidangan sejenis ("Ilustrasi penyajian"),
  /// bukan foto spesifik per kode resep dari API.
  final bool isIllustrative;

  bool get hasPhoto => imageUrl != null && imageUrl!.trim().isNotEmpty;
}

class _CuratedDishPhoto {
  const _CuratedDishPhoto({
    required this.keywords,
    required this.imageUrl,
    required this.creator,
    required this.license,
  });

  final List<String> keywords;
  final String imageUrl;
  final String creator;
  final String license;
}

// Foto dokumentasi API tertentu yang kurang fokus pada satu hidangan (mis. foto meja kereta/minuman)
// digantikan dengan foto kurasi hidangan yang lebih bersih & relevan.
const _noisyApiSubstrings = <String>[
  'Indonesian_Train_Restaurant',
  'dengan_minuman_es_teh',
  'Nasi_Padang_Lauk_Ayam_Bakar',
];

// Katalog terverifikasi foto masakan khas Indonesia berlisensi terbuka (CC0 / CC BY / CC BY-SA).
const _curatedIndonesianPhotos = <_CuratedDishPhoto>[
  _CuratedDishPhoto(
    keywords: ['nasi goreng'],
    imageUrl: 'https://live.staticflickr.com/2837/9598345367_a9f0ab4952_b.jpg',
    creator: 'BPPrice',
    license: 'CC BY 2.0',
  ),
  _CuratedDishPhoto(
    keywords: ['bubur ayam'],
    imageUrl: 'https://pd.w.org/2023/10/274653ca2cf5b2350.23649344-1536x2048.jpg',
    creator: 'Ahmad Syarifuddin Latif',
    license: 'CC0',
  ),
  _CuratedDishPhoto(
    keywords: ['soto ayam', 'soto '],
    imageUrl: 'https://upload.wikimedia.org/wikipedia/commons/6/69/Soto_Ayam_home-made.JPG',
    creator: 'Gunawan Kartapranata',
    license: 'CC BY-SA 3.0',
  ),
  _CuratedDishPhoto(
    keywords: ['ayam bakar', 'ayam panggang'],
    imageUrl: 'https://upload.wikimedia.org/wikipedia/commons/5/58/Ayam_bakar_kecap.jpg',
    creator: 'Cendy00',
    license: 'CC BY 4.0',
  ),
  _CuratedDishPhoto(
    keywords: ['gulai ayam', 'opor ayam', 'kari ayam'],
    imageUrl: 'https://upload.wikimedia.org/wikipedia/commons/f/f5/Gulai_ayam_masakan_Padang.JPG',
    creator: 'Midori',
    license: 'CC BY 3.0',
  ),
  _CuratedDishPhoto(
    keywords: ['ayam goreng', 'ayam geprek', 'ayam penyet', 'ayam sambal', 'ayam balado', 'ayam rica'],
    imageUrl: 'https://upload.wikimedia.org/wikipedia/commons/0/0b/Ayam_Goreng_Sambal_Matah.jpg',
    creator: 'Kresnanta',
    license: 'CC BY-SA 4.0',
  ),
  _CuratedDishPhoto(
    keywords: ['asam padeh', 'gulai ikan', 'gulai tongkol', 'pindang patin', 'pindang ikan'],
    imageUrl: 'https://upload.wikimedia.org/wikipedia/commons/5/5d/Asam_padeh_ikan_1.jpg',
    creator: 'Onyaso',
    license: 'CC BY-SA 4.0',
  ),
  _CuratedDishPhoto(
    keywords: ['ikan bakar', 'ikan goreng', 'tongkol balado', 'lele goreng'],
    imageUrl: 'https://live.staticflickr.com/2606/4221478099_d51f5391c3_b.jpg',
    creator: 'Charles Haynes',
    license: 'CC BY-SA 2.0',
  ),
  _CuratedDishPhoto(
    keywords: ['tumis kangkung', 'cah kangkung', 'oseng kangkung'],
    imageUrl: 'https://live.staticflickr.com/4455/23713940788_3c76111bea_b.jpg',
    creator: 'Black_Claw',
    license: 'CC BY 2.0',
  ),
  _CuratedDishPhoto(
    keywords: ['sayur bening', 'bening bayam'],
    imageUrl: 'https://upload.wikimedia.org/wikipedia/commons/f/fc/Sayur_bening_bayam_jagung.JPG',
    creator: 'Midori',
    license: 'CC BY 3.0',
  ),
  _CuratedDishPhoto(
    keywords: ['telur balado', 'balado telur'],
    imageUrl: 'https://live.staticflickr.com/1396/1088225259_7080a9f1e5_b.jpg',
    creator: 'Gary Soup',
    license: 'CC BY 2.0',
  ),
  _CuratedDishPhoto(
    keywords: ['telur dadar', 'omelet', 'orak arik telur', 'telur ceplok'],
    imageUrl: 'https://upload.wikimedia.org/wikipedia/commons/c/cf/Telur_Dadar_Barendo.jpg',
    creator: 'Arif Zanielgo',
    license: 'CC BY 4.0',
  ),
  _CuratedDishPhoto(
    keywords: ['tempe goreng', 'orek tempe', 'oseng tempe', 'sambal tempe'],
    imageUrl: 'https://upload.wikimedia.org/wikipedia/commons/7/78/Tempe_goreng_snack.JPG',
    creator: 'Midori',
    license: 'CC BY-SA 3.0',
  ),
  _CuratedDishPhoto(
    keywords: ['tahu goreng', 'tumis tahu', 'tahu kecap', 'semur tahu', 'pepes tahu'],
    imageUrl: 'https://upload.wikimedia.org/wikipedia/commons/7/71/Indonesia_Tahu_goreng.JPG',
    creator: 'Banej',
    license: 'CC BY-SA 3.0',
  ),
];

/// Mengenali kategori kuliner berdasarkan nama resep dan waktu makan.
CulinaryCategory detectCulinaryCategory(String recipeName, [String mealType = '']) {
  final lower = recipeName.toLowerCase();
  if (_containsAny(lower, const [
    'ikan',
    'tongkol',
    'patin',
    'lele',
    'udang',
    'cumi',
    'tuna',
    'bandeng',
    'teri',
    'gurame',
    'cakalang',
    'mujair',
  ])) {
    return CulinaryCategory.seafood;
  }
  if (_containsAny(lower, const ['ayam', 'bebek', 'ati ampela'])) {
    return CulinaryCategory.poultry;
  }
  if (_containsAny(lower, const [
    'tahu',
    'tempe',
    'telur',
    'omelet',
    'dadar',
  ])) {
    return CulinaryCategory.tofuTempehEgg;
  }
  if (_containsAny(lower, const [
    'sayur',
    'bening',
    'sop',
    'sup',
    'soto',
    'bayam',
    'kangkung',
    'capcay',
    'lodeh',
    'asem',
  ])) {
    return CulinaryCategory.greensSoup;
  }
  if (_containsAny(lower, const [
    'nasi',
    'mie',
    'mi ',
    'bihun',
    'kwetiau',
    'tumis',
    'oseng',
    'cah ',
    'bubur',
  ])) {
    return CulinaryCategory.riceNoodleWok;
  }
  if (mealType == 'sarapan') return CulinaryCategory.tofuTempehEgg;
  return CulinaryCategory.general;
}

/// Mencocokkan kata/frasa utuh agar `bayam` tidak terbaca sebagai `ayam`,
/// atau `tahun` sebagai `tahu`.
bool _containsAny(String haystack, List<String> needles) {
  for (final needle in needles) {
    final phrase = RegExp.escape(needle.trim());
    if (phrase.isEmpty) continue;
    if (RegExp('(^|[^a-z])$phrase(\$|[^a-z])').hasMatch(haystack)) {
      return true;
    }
  }
  return false;
}

/// Menentukan sumber visual terbaik beserta kredit atribusi yang jujur.
ResolvedRecipeVisual resolveRecipeVisual({
  required String recipeName,
  String mealType = '',
  RecipePhoto? apiPhoto,
}) {
  final category = detectCulinaryCategory(recipeName, mealType);
  final rawApiUrl = apiPhoto?.imageUrl.trim() ?? '';
  final isNoisyApiPhoto = _noisyApiSubstrings.any(rawApiUrl.contains);

  if (rawApiUrl.isNotEmpty && !isNoisyApiPhoto) {
    final creator = apiPhoto?.creator;
    final license = apiPhoto?.licenseName;
    final credit = (creator != null || license != null)
        ? 'Foto: ${creator ?? 'Kontributor'}'
              '${license != null ? ' ($license)' : ''}'
        : null;
    return ResolvedRecipeVisual(
      category: category,
      imageUrl: rawApiUrl,
      creditLabel: credit,
      isIllustrative: false,
    );
  }

  final lowerName = recipeName.toLowerCase();
  for (final item in _curatedIndonesianPhotos) {
    if (_containsAny(lowerName, item.keywords)) {
      return ResolvedRecipeVisual(
        category: category,
        imageUrl: item.imageUrl,
        creditLabel:
            'Ilustrasi penyajian • Foto: ${item.creator} (${item.license})',
        isIllustrative: true,
      );
    }
  }

  return ResolvedRecipeVisual(category: category);
}

/// Widget visual resep serbaguna (untuk thumbnail kartu kecil maupun banner hero Detail Resep):
/// menampilkan foto berlisensi bila cocok, atau langsung menggambar ilustrasi vektor
/// `CustomPaint` bertema `AppColors` bila offline, gagal muat, atau belum ada foto yang pas.
class RecipeVisual extends StatelessWidget {
  const RecipeVisual({
    super.key,
    required this.recipeName,
    this.mealType = '',
    this.apiPhoto,
    this.compact = false,
  });

  final String recipeName;
  final String mealType;
  final RecipePhoto? apiPhoto;

  /// `true` untuk thumbnail kartu daftar resep; `false` untuk banner lebar di Detail Resep.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final resolved = resolveRecipeVisual(
      recipeName: recipeName,
      mealType: mealType,
      apiPhoto: apiPhoto,
    );

    final artwork = RecipeArtworkCanvas(
      category: resolved.category,
      compact: compact,
    );

    if (!resolved.hasPhoto) return artwork;

    return Stack(
      fit: StackFit.expand,
      children: [
        artwork,
        Image.network(
          resolved.imageUrl!,
          fit: BoxFit.cover,
          cacheWidth: compact ? 480 : 1200,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => artwork,
        ),
        if (!compact && resolved.isIllustrative)
          Positioned(
            left: 12,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.ink.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Ilustrasi penyajian',
                style: TextStyle(
                  color: AppColors.surface,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Kanvas ilustrasi kuliner kustom berbasis `CustomPaint` dengan palet resmi `AppColors`.
class RecipeArtworkCanvas extends StatelessWidget {
  const RecipeArtworkCanvas({
    super.key,
    required this.category,
    this.compact = false,
  });

  final CulinaryCategory category;
  final bool compact;

  IconData get _categoryIcon => switch (category) {
    CulinaryCategory.seafood => Icons.set_meal_rounded,
    CulinaryCategory.poultry => Icons.dinner_dining_rounded,
    CulinaryCategory.greensSoup => Icons.soup_kitchen_rounded,
    CulinaryCategory.tofuTempehEgg => Icons.egg_alt_rounded,
    CulinaryCategory.riceNoodleWok => Icons.ramen_dining_rounded,
    CulinaryCategory.general => Icons.restaurant_menu_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CulinaryBackdropPainter(category: category),
      child: Center(
        child: compact
            ? Icon(_categoryIcon, color: AppColors.green, size: 26)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Icon(
                      _categoryIcon,
                      color: AppColors.green,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      category.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.green,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _CulinaryBackdropPainter extends CustomPainter {
  const _CulinaryBackdropPainter({required this.category});

  final CulinaryCategory category;

  @override
  void paint(Canvas canvas, Size size) {
    final bgColor = switch (category) {
      CulinaryCategory.tofuTempehEgg => AppColors.warnSoft,
      CulinaryCategory.seafood || CulinaryCategory.greensSoup => AppColors.soft,
      _ => AppColors.canvas,
    };
    final accentColor = switch (category) {
      CulinaryCategory.tofuTempehEgg => AppColors.warn.withValues(alpha: 0.14),
      CulinaryCategory.poultry => AppColors.greenMid.withValues(alpha: 0.16),
      _ => AppColors.lime.withValues(alpha: 0.55),
    };

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = bgColor,
    );

    // Lingkaran aksen dekoratif ala identitas visual header TAKARKUY.
    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.2),
      size.shortestSide * 0.42,
      Paint()..color = accentColor,
    );
    canvas.drawCircle(
      Offset(size.width * 0.14, size.height * 0.85),
      size.shortestSide * 0.34,
      Paint()..color = AppColors.line.withValues(alpha: 0.45),
    );

    // Garis lengkung mangkuk/piring minimalis di latar.
    final strokePaint = Paint()
      ..color = AppColors.green.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final arcRect = Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.62),
      width: size.shortestSide * 0.72,
      height: size.shortestSide * 0.42,
    );
    canvas.drawArc(arcRect, 0, math.pi, false, strokePaint);
  }

  @override
  bool shouldRepaint(_CulinaryBackdropPainter oldDelegate) =>
      oldDelegate.category != category;
}
