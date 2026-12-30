import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:takarkuy_apk/core/api/api_config.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';

import '../data/recipe_models.dart';

/// Kelompok visual masakan Nusantara untuk menentukan ilustrasi vektor.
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

/// Mengubah path relatif foto server (mis. `/resep/ulasan/foto/12/`) menjadi URL absolut.
String resolveBackendPhotoUrl(String rawUrl) {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed.startsWith('/') && !trimmed.startsWith('//')) {
    return ApiConfig.url(trimmed);
  }
  return trimmed;
}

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

/// Foto resep dari server (thumbnail kartu maupun banner Detail Resep), atau ilustrasi vektor
/// bila resep tidak punya foto, offline, atau fotonya gagal dimuat.
class RecipeVisual extends StatelessWidget {
  const RecipeVisual({
    super.key,
    required this.recipeName,
    this.mealType = '',
    this.photo,
    this.compact = false,
  });

  final String recipeName;
  final String mealType;
  final RecipePhoto? photo;

  /// `true` untuk thumbnail kartu daftar resep; `false` untuk banner lebar di Detail Resep.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final artwork = RecipeArtworkCanvas(
      category: detectCulinaryCategory(recipeName, mealType),
      compact: compact,
    );
    final url = resolveBackendPhotoUrl(photo?.imageUrl ?? '');
    if (url.isEmpty) return artwork;

    return Stack(
      fit: StackFit.expand,
      children: [
        artwork,
        Image.network(
          url,
          fit: BoxFit.cover,
          cacheWidth: compact ? 480 : 1200,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => artwork,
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
