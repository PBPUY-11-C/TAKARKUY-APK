import 'package:flutter/material.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';

import '../data/recipe_models.dart';

/// Kartu resep interaktif dengan efek tekan halus (`AnimatedScale`), indikator
/// kecocokan stok Pantry, harga yang menghormati nilai `null`, serta tombol favorit beranimasi.
class RecipeCard extends StatefulWidget {
  const RecipeCard({
    super.key,
    required this.recipe,
    required this.isFavorite,
    required this.onTap,
    required this.onToggleFavorite,
    this.selected = false,
  });

  final RecipeSummary recipe;
  final bool isFavorite;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  State<RecipeCard> createState() => _RecipeCardState();
}

class _RecipeCardState extends State<RecipeCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final stock = recipe.stockMatch;

    return AnimatedScale(
      scale: _pressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: Material(
        color: widget.selected ? AppColors.soft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: widget.selected ? AppColors.green : AppColors.border,
            width: widget.selected ? 1.6 : 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (value) => setState(() => _pressed = value),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _RecipeThumbnail(photoUrl: recipe.photo?.imageUrl),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            recipe.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _Badge(
                                label: recipe.mealLabel,
                                background: AppColors.soft,
                                foreground: AppColors.green,
                              ),
                              if (recipe.guidance)
                                const _Badge(
                                  icon: Icons.timer_outlined,
                                  label: 'Panduan siap',
                                  background: AppColors.canvas,
                                  foreground: AppColors.greenMid,
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            recipe.cost != null
                                ? '${formatRupiah(recipe.cost!)} estimasi belanja'
                                : 'Estimasi harga belum tersedia',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: recipe.cost != null
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: recipe.cost != null
                                  ? AppColors.green
                                  : AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: widget.isFavorite
                          ? 'Hapus dari favorit'
                          : 'Simpan ke favorit',
                      onPressed: widget.onToggleFavorite,
                      visualDensity: VisualDensity.compact,
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(scale: animation, child: child),
                        child: Icon(
                          widget.isFavorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          key: ValueKey<bool>(widget.isFavorite),
                          color: widget.isFavorite
                              ? AppColors.danger
                              : AppColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
                if (stock != null) ...[
                  const SizedBox(height: 10),
                  _StockMatchBar(stock: stock),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecipeThumbnail extends StatelessWidget {
  const _RecipeThumbnail({this.photoUrl});

  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl?.trim() ?? '';
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: url.isEmpty
          ? const Icon(Icons.restaurant_menu_rounded, color: AppColors.green)
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Icon(
                Icons.restaurant_menu_rounded,
                color: AppColors.green,
              ),
            ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StockMatchBar extends StatelessWidget {
  const _StockMatchBar({required this.stock});

  final StockMatch stock;

  @override
  Widget build(BuildContext context) {
    final percent = (stock.coverage.clamp(0.0, 1.0) * 100).round();
    final isSoon = stock.soon;
    final bg = stock.complete
        ? AppColors.soft
        : (isSoon ? AppColors.warnSoft : AppColors.canvas);
    final fg = stock.complete
        ? AppColors.green
        : (isSoon ? AppColors.warn : AppColors.ink);

    final label = stock.complete
        ? 'Stok Pantry lengkap (hingga ${stock.maxServings} porsi)'
        : isSoon
        ? 'Memakai bahan segera kedaluwarsa • $percent% stok cocok'
        : '$percent% bahan tersedia di Pantry';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                stock.complete
                    ? Icons.check_circle_outline_rounded
                    : (isSoon
                          ? Icons.schedule_rounded
                          : Icons.kitchen_outlined),
                size: 15,
                color: fg,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
          if (!stock.complete) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: stock.coverage.clamp(0.0, 1.0),
                minHeight: 4,
                backgroundColor: AppColors.border,
                color: isSoon ? AppColors.warn : AppColors.greenMid,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
