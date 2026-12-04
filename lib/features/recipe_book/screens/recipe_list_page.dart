import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/utils/debouncer.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';
import 'package:takarkuy_apk/core/widgets/left_drawer.dart';

import '../data/recipe_models.dart';
import '../data/recipe_repository.dart';
import '../providers/recipe_book_provider.dart';
import '../widgets/cooking_history_sheet.dart';
import '../widgets/recipe_card.dart';
import 'recipe_detail_page.dart';

/// Halaman utama Modul 4 (Recipe Book & Cooking Tracker):
/// pencarian ber-debounce, filter waktu makan/favorit/stok/harga, riwayat masak,
/// dukungan cache offline, serta layout 2-panel responsif untuk layar Tablet.
class RecipeListPage extends StatelessWidget {
  const RecipeListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => RecipeBookProvider(
        RecipeRepository(context.read<ApiClient?>() ?? ApiClient()),
      )..loadInitial(),
      child: const _RecipeBookView(),
    );
  }
}

class _RecipeBookView extends StatefulWidget {
  const _RecipeBookView();

  @override
  State<_RecipeBookView> createState() => _RecipeBookViewState();
}

class _RecipeBookViewState extends State<_RecipeBookView> {
  static const _tabletBreakpoint = 840.0;

  static const _mealOptions = <(String, String)>[
    ('Semua Waktu', 'semua'),
    ('Sarapan', 'sarapan'),
    ('Makan Siang', 'makan_siang'),
    ('Makan Malam', 'makan_malam'),
  ];

  final _searchController = TextEditingController();
  final _debouncer = Debouncer(delay: const Duration(milliseconds: 350));
  bool _isWide = false;
  String? _selectedCode;

  @override
  void dispose() {
    _debouncer.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openRecipe(RecipeBookProvider provider, String code) async {
    if (_isWide) {
      setState(() => _selectedCode = code);
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await router.push<void>(AppRoutes.resepDetail(code));
    } else {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => RecipeDetailPage(
            recipeCode: code,
            onFavoriteChanged: (recipeCode, fav, name) => provider
                .syncFavoriteState(recipeCode, favorite: fav, recipeName: name),
          ),
        ),
      );
    }
    if (mounted) {
      await provider.loadFavorites();
      await provider.loadHistory();
    }
  }

  Future<void> _openHistorySheet(RecipeBookProvider provider) async {
    await provider.loadHistory();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ChangeNotifierProvider.value(
        value: provider,
        child: Consumer<RecipeBookProvider>(
          builder: (sheetContext, p, _) => CookingHistorySheet(
            history: p.history,
            loading: p.historyLoading,
            onRefresh: p.loadHistory,
            onSelectRecipe: (code) {
              Navigator.pop(sheetContext);
              _openRecipe(provider, code);
            },
          ),
        ),
      ),
    );
  }

  Future<void> _openAdvancedFilterSheet(RecipeBookProvider provider) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AdvancedFilterSheet(provider: provider),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeBookProvider>();
    final actionError = provider.actionError;
    if (actionError != null) {
      provider.clearActionError();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showAppSnackBar(context, actionError, error: true);
      });
    }

    final weekCount = provider.history?.weekCount ?? 0;
    final hasExtraFilter =
        provider.query.stock != null || provider.query.maxPrice != null;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      drawer: const LeftDrawer(),
      appBar: AppBar(
        title: const Text('Buku Resep'),
        actions: [
          TextButton.icon(
            onPressed: () => _openHistorySheet(provider),
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            icon: const Icon(Icons.history_rounded, size: 20),
            label: Text(
              weekCount > 0 ? 'Riwayat ($weekCount)' : 'Riwayat',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            tooltip: 'Filter stok & harga',
            onPressed: () => _openAdvancedFilterSheet(provider),
            icon: Badge(
              isLabelVisible: hasExtraFilter,
              backgroundColor: AppColors.lime,
              child: const Icon(Icons.tune_rounded),
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          _isWide = constraints.maxWidth >= _tabletBreakpoint;
          final listPane = _buildListPane(provider);
          if (!_isWide) return listPane;

          final selectedCode = _selectedCode;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 400, child: listPane),
              const VerticalDivider(width: 1, color: AppColors.line),
              Expanded(
                child: selectedCode == null
                    ? const _EmptyDetailPlaceholder()
                    : RecipeDetailPage(
                        key: ValueKey<String>(selectedCode),
                        recipeCode: selectedCode,
                        embedded: true,
                        onFavoriteChanged: (code, fav, name) => provider
                            .syncFavoriteState(
                              code,
                              favorite: fav,
                              recipeName: name,
                            ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildListPane(RecipeBookProvider provider) {
    final activeMeal = provider.query.meal ?? 'semua';
    final recipes = provider.recipes;

    return Column(
      children: [
        if (provider.offline)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.warnSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.wifi_off_rounded,
                  size: 18,
                  color: AppColors.warn,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Mode offline: menampilkan katalog resep tersimpan.',
                    style: TextStyle(
                      color: AppColors.warn,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: provider.loadInitial,
                  child: const Text('Muat ulang'),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _searchController,
            builder: (context, value, _) {
              return TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Cari nama resep atau bahan...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.green,
                  ),
                  suffixIcon: value.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            _debouncer.dispose();
                            provider.setSearchQuery('');
                          },
                        )
                      : null,
                ),
                onChanged: (text) {
                  _debouncer.run(() => provider.setSearchQuery(text));
                },
                onSubmitted: (text) {
                  _debouncer.dispose();
                  provider.setSearchQuery(text);
                },
              );
            },
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final (label, value) in _mealOptions) ...[
                ChoiceChip(
                  label: Text(label),
                  selected: activeMeal == value,
                  selectedColor: AppColors.green,
                  backgroundColor: AppColors.surface,
                  side: BorderSide(
                    color: activeMeal == value
                        ? AppColors.green
                        : AppColors.border,
                  ),
                  labelStyle: TextStyle(
                    color: activeMeal == value ? Colors.white : AppColors.ink,
                    fontWeight: activeMeal == value
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                  onSelected: (_) => provider.setMealFilter(value),
                ),
                const SizedBox(width: 8),
              ],
              FilterChip(
                avatar: Icon(
                  provider.query.favoritesOnly
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 16,
                  color: provider.query.favoritesOnly
                      ? Colors.white
                      : AppColors.danger,
                ),
                label: const Text('Favorit'),
                selected: provider.query.favoritesOnly,
                showCheckmark: false,
                selectedColor: AppColors.green,
                backgroundColor: AppColors.surface,
                side: BorderSide(
                  color: provider.query.favoritesOnly
                      ? AppColors.green
                      : AppColors.border,
                ),
                labelStyle: TextStyle(
                  color: provider.query.favoritesOnly
                      ? Colors.white
                      : AppColors.ink,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: provider.setFavoritesOnly,
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Panduan lengkap'),
                selected: provider.query.guidanceOnly,
                selectedColor: AppColors.green,
                checkmarkColor: Colors.white,
                backgroundColor: AppColors.surface,
                side: BorderSide(
                  color: provider.query.guidanceOnly
                      ? AppColors.green
                      : AppColors.border,
                ),
                labelStyle: TextStyle(
                  color: provider.query.guidanceOnly
                      ? Colors.white
                      : AppColors.ink,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: provider.setGuidanceOnly,
              ),
            ],
          ),
        ),
        if (provider.query.stock != null || provider.query.maxPrice != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (provider.query.stock != null)
                        InputChip(
                          label: Text(_stockLabel(provider.query.stock!)),
                          backgroundColor: AppColors.soft,
                          onDeleted: () => provider.setStockFilter(null),
                        ),
                      if (provider.query.maxPrice != null)
                        InputChip(
                          label: Text(
                            'Maks ${formatRupiah(provider.query.maxPrice!)}',
                          ),
                          backgroundColor: AppColors.soft,
                          onDeleted: () => provider.setMaxPrice(null),
                        ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    _searchController.clear();
                    provider.resetFilters();
                  },
                  child: const Text('Reset'),
                ),
              ],
            ),
          ),
        const SizedBox(height: 6),
        Expanded(
          child: AsyncStateView(
            loading: provider.loading,
            hasData: recipes.isNotEmpty,
            error: provider.error,
            onRetry: provider.loadInitial,
            empty: recipes.isEmpty,
            emptyMessage: 'Tidak ada resep yang cocok dengan filter saat ini.',
            builder: (context) => RefreshIndicator(
              color: AppColors.green,
              onRefresh: provider.loadInitial,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                itemCount:
                    recipes.length +
                    (provider.hasNext && !provider.offline ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  if (index >= recipes.length) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Center(
                        child: provider.loadingMore
                            ? const CircularProgressIndicator()
                            : OutlinedButton.icon(
                                onPressed: provider.loadMore,
                                icon: const Icon(Icons.expand_more_rounded),
                                label: Text(
                                  'Muat lebih banyak (${recipes.length}/${provider.totalCount})',
                                ),
                              ),
                      ),
                    );
                  }
                  final recipe = recipes[index];
                  return RecipeCard(
                    recipe: recipe,
                    isFavorite: provider.isFavorite(recipe.recipeCode),
                    selected: _isWide && _selectedCode == recipe.recipeCode,
                    onTap: () => _openRecipe(provider, recipe.recipeCode),
                    onToggleFavorite: () => provider.toggleFavorite(
                      recipe.recipeCode,
                      recipeName: recipe.name,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  static String _stockLabel(String stock) => switch (stock) {
    'complete' => 'Stok lengkap',
    'soon' => 'Segera kedaluwarsa',
    'best' => 'Paling cocok stok',
    _ => stock,
  };
}

class _EmptyDetailPlaceholder extends StatelessWidget {
  const _EmptyDetailPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.menu_book_rounded,
                size: 32,
                color: AppColors.green,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Pilih Resep di Panel Kiri',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Takaran bahan, rincian gizi, catatan pribadi, serta mode memasak akan tampil di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdvancedFilterSheet extends StatefulWidget {
  const _AdvancedFilterSheet({required this.provider});

  final RecipeBookProvider provider;

  @override
  State<_AdvancedFilterSheet> createState() => _AdvancedFilterSheetState();
}

class _AdvancedFilterSheetState extends State<_AdvancedFilterSheet> {
  late String? _stock = widget.provider.query.stock;
  late final TextEditingController _priceController = TextEditingController(
    text: widget.provider.query.maxPrice?.toString() ?? '',
  );
  String? _priceError;

  static const _stockChoices = <(String, String?)>[
    ('Semua resep', null),
    ('Paling cocok stok', 'best'),
    ('Stok Pantry lengkap', 'complete'),
    ('Bahan segera kedaluwarsa', 'soon'),
  ];

  static const _presetPrices = [15000, 25000, 40000];

  @override
  void dispose() {
    _priceController.dispose();
    super.dispose();
  }

  void _apply() {
    final raw = _priceController.text.trim();
    int? parsedPrice;
    if (raw.isNotEmpty) {
      parsedPrice = int.tryParse(raw.replaceAll('.', ''));
      if (parsedPrice == null || parsedPrice < 1000) {
        setState(() {
          _priceError = 'Masukkan batas harga minimal Rp1.000.';
        });
        return;
      }
    }
    final nextQuery = widget.provider.query.copyWith(
      stock: _stock,
      clearStock: _stock == null,
      maxPrice: parsedPrice,
      clearMaxPrice: parsedPrice == null,
    );
    widget.provider.loadRecipes(newQuery: nextQuery);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Filter Stok & Batas Harga',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Kecocokan Stok Pantry',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, value) in _stockChoices)
                ChoiceChip(
                  label: Text(label),
                  selected: _stock == value,
                  selectedColor: AppColors.green,
                  labelStyle: TextStyle(
                    color: _stock == value ? Colors.white : AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _stock = value),
                ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Batas Estimasi Harga (Rp)',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Resep tanpa data harga lengkap tidak ikut dibandingkan saat filter harga aktif.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final preset in _presetPrices)
                ActionChip(
                  label: Text(formatRupiah(preset)),
                  backgroundColor: AppColors.soft,
                  onPressed: () => setState(() {
                    _priceController.text = '$preset';
                    _priceError = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _priceController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              hintText: 'Contoh: 25000 (kosongkan untuk tanpa batas)',
              errorText: _priceError,
              prefixText: 'Rp ',
            ),
            onChanged: (_) {
              if (_priceError != null) setState(() => _priceError = null);
            },
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _stock = null;
                      _priceController.clear();
                      _priceError = null;
                    });
                  },
                  child: const Text('Hapus Filter'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _apply,
                  child: const Text('Terapkan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
