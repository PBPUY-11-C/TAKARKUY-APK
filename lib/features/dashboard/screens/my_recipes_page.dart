import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/takar_aurora_background.dart';
import 'package:takarkuy_apk/core/utils/format_utils.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

import '../data/my_recipe.dart';
import '../providers/my_recipes_provider.dart';
import '../widgets/recipe_form_sheet.dart';

/// Tab Resep Saya (Modul 5): daftar resep pribadi dari API beserta tambah, ubah, dan hapus.
class MyRecipesPage extends StatelessWidget {
  const MyRecipesPage({super.key, this.repository});

  /// Opsional untuk tes widget; kosongkan untuk memakai `ApiClient` dari Provider.
  final MyRecipeRepository? repository;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      // ApiClient bisa tidak ada saat halaman dibuka dari layar yang dites sendirian.
      create: (context) => MyRecipesProvider(
        repository ?? MyRecipeRepository(context.read<ApiClient?>() ?? ApiClient()),
      )..load(),
      child: const _MyRecipesView(),
    );
  }
}

class _MyRecipesView extends StatelessWidget {
  const _MyRecipesView();

  Future<void> _add(BuildContext context) async {
    final recipes = context.read<MyRecipesProvider>();
    final saved = await showRecipeFormSheet(
      context,
      onSubmit: (input) async {
        await recipes.create(input);
      },
    );
    if (saved && context.mounted) {
      showAppSnackBar(context, 'Resep tersimpan.', success: true);
    }
  }

  Future<void> _edit(BuildContext context, MyRecipe recipe) async {
    final recipes = context.read<MyRecipesProvider>();
    final saved = await showRecipeFormSheet(
      context,
      recipe: recipe,
      onSubmit: (input) async {
        await recipes.update(recipe.id, input);
      },
    );
    if (saved && context.mounted) {
      showAppSnackBar(context, 'Resep diperbarui.', success: true);
    }
  }

  Future<void> _delete(BuildContext context, MyRecipe recipe) async {
    final recipes = context.read<MyRecipesProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus resep?'),
        content: Text('"${recipe.nama}" bakal dihapus permanen dan nggak bisa dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await recipes.delete(recipe.id);
      if (context.mounted) {
        showAppSnackBar(context, 'Resep dihapus.', success: true);
      }
    } on ApiException catch (error) {
      if (context.mounted) showAppSnackBar(context, error.message, error: true);
    }
  }

  void _open(BuildContext context, MyRecipe recipe) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 720),
      builder: (sheetContext) => _RecipeDetail(
        recipe: recipe,
        onEdit: () {
          Navigator.of(sheetContext).pop();
          _edit(context, recipe);
        },
        onDelete: () {
          Navigator.of(sheetContext).pop();
          _delete(context, recipe);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recipes = context.watch<MyRecipesProvider>();
    return TakarAuroraBackground(
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Resepku')),
      floatingActionButton: recipes.recipes.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _add(context),
              backgroundColor: AppColors.green,
              foregroundColor: AppColors.surface,
              icon: const Icon(Icons.add),
              label: const Text('Tambah Resep'),
            ),
      body: AsyncStateView(
        loading: recipes.loading,
        hasData: recipes.recipes.isNotEmpty,
        error: recipes.error,
        onRetry: recipes.load,
        builder: (context) => RefreshIndicator(
          onRefresh: recipes.load,
          child: recipes.recipes.isEmpty
              ? _EmptyRecipes(onAdd: () => _add(context))
              : _RecipeList(
                  recipes: recipes.recipes,
                  onOpen: (recipe) => _open(context, recipe),
                ),
        ),
      ),
    ),
    );
  }
}

class _RecipeList extends StatelessWidget {
  const _RecipeList({required this.recipes, required this.onOpen});

  final List<MyRecipe> recipes;
  final ValueChanged<MyRecipe> onOpen;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: recipes.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) =>
              _RecipeCard(recipe: recipes[index], onTap: () => onOpen(recipes[index])),
        ),
      ),
    );
  }
}

class _RecipeCard extends StatelessWidget {
  const _RecipeCard({required this.recipe, required this.onTap});

  final MyRecipe recipe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final meta = [
      '${recipe.daftarBahan.length} bahan',
      '${recipe.daftarLangkah.length} langkah',
      if (recipe.estimasiHarga != null) formatRupiah(recipe.estimasiHarga!),
    ].join(' - ');
    return TakarCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${recipe.waktuMakanLabel} - ${recipe.porsi} porsi',
            style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 4),
          Text(
            recipe.nama,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(meta, style: textTheme.bodySmall?.copyWith(color: AppColors.muted)),
          const SizedBox(height: 8),
          Text(
            'Lihat',
            style: textTheme.labelLarge?.copyWith(
              color: AppColors.greenMid,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyRecipes extends StatelessWidget {
  const _EmptyRecipes({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    // ListView supaya tarik-untuk-muat-ulang tetap bisa dipakai saat daftar kosong.
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 64),
        Icon(Icons.menu_book_outlined, size: 40, color: AppColors.muted),
        const SizedBox(height: 12),
        Text(
          'Belum ada resep. Yuk, simpan resep andalanmu!',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.ink),
        ),
        const SizedBox(height: 16),
        Center(
          child: OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('Tambah Resep'),
          ),
        ),
      ],
    );
  }
}

class _RecipeDetail extends StatelessWidget {
  const _RecipeDetail({required this.recipe, required this.onEdit, required this.onDelete});

  final MyRecipe recipe;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final meta = [
      recipe.waktuMakanLabel,
      '${recipe.porsi} porsi',
      if (recipe.estimasiHarga != null) formatRupiah(recipe.estimasiHarga!),
    ].join(' - ');
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(recipe.nama, style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(meta, style: textTheme.bodyMedium?.copyWith(color: AppColors.muted)),
          const SizedBox(height: 18),
          Text('Bahan', style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final item in recipe.daftarBahan)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [const Text('• '), Expanded(child: Text(item))],
              ),
            ),
          const SizedBox(height: 14),
          Text('Cara Memasak', style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (var i = 0; i < recipe.daftarLangkah.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 28, child: Text('${i + 1}.')),
                  Expanded(child: Text(recipe.daftarLangkah[i])),
                ],
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus'),
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}