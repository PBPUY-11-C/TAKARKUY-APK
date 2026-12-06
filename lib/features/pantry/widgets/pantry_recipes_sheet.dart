import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';
import 'package:takarkuy_apk/core/widgets/recipe_grid_card.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';

import '../data/pantry_models.dart';

/// Bottom sheet Ide Menu dari Stok Pantry (`GET /api/pantry/recipes/?servings=...`).
Future<void> showPantryRecipesSheet(
  BuildContext context, {
  required Future<List<PantryRecipeMatch>> Function(int servings) loadRecipes,
  required ValueChanged<String> onSelectRecipe,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: AppColors.canvas,
    constraints: const BoxConstraints(maxWidth: 720),
    builder: (sheetContext) => _PantryRecipesContent(
      loadRecipes: loadRecipes,
      onSelectRecipe: (code) {
        Navigator.pop(sheetContext);
        onSelectRecipe(code);
      },
    ),
  );
}

class _PantryRecipesContent extends StatefulWidget {
  const _PantryRecipesContent({
    required this.loadRecipes,
    required this.onSelectRecipe,
  });

  final Future<List<PantryRecipeMatch>> Function(int servings) loadRecipes;
  final ValueChanged<String> onSelectRecipe;

  @override
  State<_PantryRecipesContent> createState() => _PantryRecipesContentState();
}

class _PantryRecipesContentState extends State<_PantryRecipesContent> {
  int _servings = 2;
  List<PantryRecipeMatch> _recipes = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.loadRecipes(_servings);
      if (!mounted) return;
      setState(() => _recipes = data);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _setServings(int value) {
    if (value == _servings) return;
    setState(() => _servings = value);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.82,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 12, 12),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ide Menu dari Stok',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Resep paling cocok dengan bahan yang belum kedaluwarsa.',
                        style: TextStyle(fontSize: 13, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColors.ink),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
              children: [
                const Text(
                  'Porsi:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(width: 10),
                for (final p in const [1, 2, 4, 6]) ...[
                  ChoiceChip(
                    label: Text(
                      '$p',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.green,
                      ),
                    ),
                    selected: _servings == p,
                    onSelected: (_) => _setServings(p),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: AsyncStateView(
              loading: _loading,
              hasData: _recipes.isNotEmpty,
              error: _error,
              onRetry: _load,
              empty: !_loading && _recipes.isEmpty,
              emptyMessage:
                  'Belum ada rekomendasi resep dari stok saat ini. Tambah bahan dulu ya!',
              builder: (_) => GridView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _recipes.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 256,
                ),
                itemBuilder: (_, index) {
                  final recipe = _recipes[index];
                  final complete = recipe.complete;
                  return RecipeGridCard(
                    title: recipe.name,
                    subtitle:
                        'Cocok ${recipe.coveragePercent}% · maks ${recipe.maxServings} porsi',
                    statusLabel: complete
                        ? 'Semua bahan tersedia'
                        : 'butuh ${recipe.missingIngredients} bahan tambahan',
                    statusTone: complete
                        ? StatusPillTone.safe
                        : StatusPillTone.warn,
                    statusIcon: complete
                        ? Icons.check_circle
                        : Icons.add_circle,
                    onTap: () => widget.onSelectRecipe(recipe.recipeCode),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
