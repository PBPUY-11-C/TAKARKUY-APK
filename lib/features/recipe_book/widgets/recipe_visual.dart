import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:takarkuy_apk/core/api/api_config.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';

import '../data/recipe_models.dart';
import '../data/recipe_photo_catalog.dart';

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

/// Hasil resolusi visual satu resep dengan aturan eksak `1 foto = 1 resep`.
class ResolvedRecipeVisual {
  const ResolvedRecipeVisual({
    required this.category,
    this.imageUrl,
    this.assetPath,
    this.creditLabel,
  });

  final CulinaryCategory category;
  final String? imageUrl;

  /// Path foto lokal di `assets/images/recipes/` (foto milik tim sendiri).
  final String? assetPath;
  final String? creditLabel;

  bool get hasAssetPhoto => assetPath != null && assetPath!.trim().isNotEmpty;
  bool get hasNetworkPhoto => imageUrl != null && imageUrl!.trim().isNotEmpty;
  bool get hasPhoto => hasAssetPhoto || hasNetworkPhoto;
}

const _recipeAssetDir = 'assets/images/recipes/';
const _assetExtensions = <String>['.jpg', '.jpeg', '.png', '.webp'];

/// Menormalisasi nama resep untuk pencocokan eksak (huruf kecil, tanpa tanda baca).
String canonicalRecipeName(String name) => name
    .toLowerCase()
    .replaceAll(RegExp('[^a-z0-9]+'), ' ')
    .trim()
    .replaceAll(RegExp(' +'), ' ');

/// Mengubah path relatif foto server (mis. `/resep/ulasan/foto/12/`) menjadi URL absolut.
String resolveBackendPhotoUrl(String rawUrl) {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed.startsWith('/') && !trimmed.startsWith('//')) {
    return ApiConfig.url(trimmed);
  }
  return trimmed;
}

/// `true` hanya untuk path foto ulasan internal backend yang telah dimoderasi
/// (`/ulasan/foto/` atau `/reviews/photo/`). Seluruh URL scraper eksternal dari
/// server yang belum diverifikasi manual di `verifiedPhotosByCode` ditolak
/// agar tidak pernah menampilkan foto hidangan yang melenceng dari nama resep.
bool isAcceptableApiPhoto(String rawUrl) {
  final resolved = resolveBackendPhotoUrl(rawUrl);
  if (resolved.isEmpty) return false;
  final lower = resolved.toLowerCase();
  if (!lower.startsWith('http://') && !lower.startsWith('https://')) {
    return false;
  }
  final path = Uri.tryParse(resolved)?.path.toLowerCase() ?? lower;
  if (path.endsWith('.svg') || path.endsWith('.gif')) return false;
  return path.contains('/ulasan/foto/') || path.contains('/reviews/photo/');
}

class RecipeAssetPhotos {
  RecipeAssetPhotos._();

  static final RecipeAssetPhotos instance = RecipeAssetPhotos._();

  static final Map<String, String> _initialPhotos = Map<String, String>.unmodifiable(
    mapAssetFilesToCodes(bundledRecipePhotoAssets),
  );

  final ValueNotifier<Map<String, String>> photosByCode =
      ValueNotifier<Map<String, String>>(_initialPhotos);
  Future<void>? _loading;

  String? assetFor(String recipeCode) => photosByCode.value[recipeCode];

  /// Memuat daftar aset sekali saja; aman dipanggil berulang.
  Future<void> ensureLoaded([AssetBundle? bundle]) {
    return _loading ??= _load(bundle ?? rootBundle);
  }

  Future<void> _load(AssetBundle bundle) async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(bundle);
      final detected = mapAssetFilesToCodes(manifest.listAssets());
      if (detected.isNotEmpty) {
        photosByCode.value = Map<String, String>.unmodifiable({
          ..._initialPhotos,
          ...detected,
        });
      }
    } catch (_) {
      // Manifest tidak tersedia (mis. sebagian lingkungan tes): tetap gunakan foto bundel awal.
    }
  }

  @visibleForTesting
  void debugSetPhotos(Map<String, String> photos) {
    _loading = Future<void>.value();
    photosByCode.value = Map<String, String>.unmodifiable(photos);
  }

  @visibleForTesting
  void debugReset() {
    _loading = null;
    photosByCode.value = _initialPhotos;
  }
}

/// Memetakan daftar path aset ke `recipe_code` (nama kode atau nomor urut 1-297).
Map<String, String> mapAssetFilesToCodes(Iterable<String> assetPaths) {
  final result = <String, String>{};
  for (final path in assetPaths) {
    if (!path.startsWith(_recipeAssetDir)) continue;
    final fileName = path.substring(_recipeAssetDir.length);
    if (fileName.contains('/')) continue;
    final lower = fileName.toLowerCase();
    final ext = _assetExtensions.where(lower.endsWith).firstOrNull;
    if (ext == null) continue;
    final stem = fileName.substring(0, fileName.length - ext.length).trim();
    final number = int.tryParse(stem);
    String? code;
    if (number != null) {
      if (number >= 1 && number <= catalogRecipeCodes.length) {
        code = catalogRecipeCodes[number - 1];
      }
    } else {
      final upper = stem.toUpperCase();
      code = upper.startsWith('RCP-') ? upper : null;
    }
    if (code != null) result.putIfAbsent(code, () => path);
  }
  return result;
}

/// Registri anti-duplikat: satu URL foto hanya boleh dipakai oleh satu resep.
class RecipeVisualRegistry {
  RecipeVisualRegistry._();

  static final RecipeVisualRegistry instance = RecipeVisualRegistry._();

  final Map<String, String> _ownerByUrl = <String, String>{};

  /// Mengklaim [url] untuk resep [ownerKey]; `false` bila sudah dipakai resep lain.
  bool claim(String url, String ownerKey) {
    final key = url.trim().toLowerCase();
    if (key.isEmpty || ownerKey.isEmpty) return true;
    final owner = _ownerByUrl.putIfAbsent(key, () => ownerKey);
    return owner == ownerKey;
  }

  /// Mengklaim foto katalog secara berurutan (kode A-Z) agar hasilnya konsisten.
  void syncCatalog(Iterable<RecipeSummary> recipes) {
    final sorted = recipes.toList()
      ..sort((a, b) => a.recipeCode.compareTo(b.recipeCode));
    for (final recipe in sorted) {
      resolveRecipeVisual(
        recipeName: recipe.name,
        mealType: recipe.mealType,
        apiPhoto: recipe.photo,
        recipeCode: recipe.recipeCode,
      );
    }
  }

  @visibleForTesting
  void clear() => _ownerByUrl.clear();
}

String? _formatPhotoCredit(RecipePhoto photo) {
  final creator = photo.creator?.trim() ?? '';
  final license = photo.licenseName?.trim() ?? '';
  if (creator.isEmpty && license.isEmpty) return null;
  return 'Foto: ${creator.isNotEmpty ? creator : 'Kontributor'}'
      '${license.isNotEmpty ? ' ($license)' : ''}';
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

/// Menentukan foto resep dengan urutan prioritas eksak (tanpa pencocokan kata kunci):
/// 1. foto lokal `assets/images/recipes/`, 2. foto terverifikasi per kode,
/// 3. foto server yang lolos audit. Satu URL hanya untuk satu resep.
ResolvedRecipeVisual resolveRecipeVisual({
  required String recipeName,
  String mealType = '',
  RecipePhoto? apiPhoto,
  String recipeCode = '',
}) {
  final category = detectCulinaryCategory(recipeName, mealType);
  final code = recipeCode.trim();

  if (code.isNotEmpty) {
    final asset = RecipeAssetPhotos.instance.assetFor(code);
    if (asset != null) {
      return ResolvedRecipeVisual(category: category, assetPath: asset);
    }
  }

  final ownerKey = canonicalRecipeName(recipeName).isNotEmpty
      ? canonicalRecipeName(recipeName)
      : code;
  final candidates = <RecipePhoto>[
    if (code.isNotEmpty && verifiedPhotosByCode[code] != null)
      verifiedPhotosByCode[code]!,
    if (apiPhoto != null && isAcceptableApiPhoto(apiPhoto.imageUrl)) apiPhoto,
  ];
  for (final photo in candidates) {
    final url = resolveBackendPhotoUrl(photo.imageUrl);
    if (RecipeVisualRegistry.instance.claim(url, ownerKey)) {
      return ResolvedRecipeVisual(
        category: category,
        imageUrl: url,
        creditLabel: _formatPhotoCredit(photo),
      );
    }
  }

  return ResolvedRecipeVisual(category: category);
}

/// Widget visual resep serbaguna (thumbnail kartu maupun banner Detail Resep):
/// foto lokal/berlisensi bila ada, atau ilustrasi vektor `CustomPaint` bila
/// offline, gagal muat, atau belum ada foto yang cocok 1-ke-1.
class RecipeVisual extends StatelessWidget {
  const RecipeVisual({
    super.key,
    required this.recipeName,
    this.mealType = '',
    this.apiPhoto,
    this.recipeCode = '',
    this.compact = false,
  });

  final String recipeName;
  final String mealType;
  final RecipePhoto? apiPhoto;
  final String recipeCode;

  /// `true` untuk thumbnail kartu daftar resep; `false` untuk banner lebar di Detail Resep.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final assets = RecipeAssetPhotos.instance;
    assets.ensureLoaded();
    return ValueListenableBuilder<Map<String, String>>(
      valueListenable: assets.photosByCode,
      builder: (context, _, _) => _buildVisual(),
    );
  }

  Widget _buildVisual() {
    final resolved = resolveRecipeVisual(
      recipeName: recipeName,
      mealType: mealType,
      apiPhoto: apiPhoto,
      recipeCode: recipeCode,
    );

    final artwork = RecipeArtworkCanvas(
      category: resolved.category,
      compact: compact,
    );

    if (!resolved.hasPhoto) return artwork;

    final cacheWidth = compact ? 480 : 1200;
    return Stack(
      fit: StackFit.expand,
      children: [
        artwork,
        if (resolved.hasAssetPhoto)
          Image.asset(
            resolved.assetPath!,
            fit: BoxFit.cover,
            cacheWidth: cacheWidth,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) => artwork,
          )
        else
          Image.network(
            resolved.imageUrl!,
            fit: BoxFit.cover,
            cacheWidth: cacheWidth,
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
