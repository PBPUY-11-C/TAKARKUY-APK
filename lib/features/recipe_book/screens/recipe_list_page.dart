import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/utils/debouncer.dart';
import 'package:takarkuy_apk/core/utils/format_utils.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';
import 'package:takarkuy_apk/core/widgets/recipe_grid_card.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';

import '../data/recipe_models.dart';
import '../data/recipe_repository.dart';
import '../providers/recipe_book_provider.dart';
import '../widgets/cooking_history_sheet.dart';
import '../widgets/recipe_visual.dart';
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
  bool? _wasVisible;
  String? _selectedCode;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (_wasVisible == false && visible) {
      final provider = context.read<RecipeBookProvider>();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          provider.loadRecipes();
          provider.loadFavorites();
        }
      });
    }
    _wasVisible = visible;
  }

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
            onLoadMore: p.loadMoreHistory,
            loadingMore: p.historyLoadingMore,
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
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'Buku Resep',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Riwayat masak',
            style: _roundButton,
            onPressed: () => _openHistorySheet(provider),
            icon: Badge(
              isLabelVisible: weekCount > 0,
              label: Text('$weekCount'),
              textStyle: const TextStyle(fontSize: 12),
              backgroundColor: AppColors.green,
              textColor: AppColors.surface,
              child: const Icon(Icons.history_rounded),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Filter stok & harga',
            style: _roundButton,
            onPressed: () => _openAdvancedFilterSheet(provider),
            icon: Badge(
              isLabelVisible: hasExtraFilter,
              backgroundColor: AppColors.green,
              child: const Icon(Icons.tune_rounded),
            ),
          ),
          const SizedBox(width: 12),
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
              VerticalDivider(width: 1, color: AppColors.line),
              Expanded(
                child: selectedCode == null
                    ? const _EmptyDetailPlaceholder()
                    : RecipeDetailPage(
                        key: ValueKey<String>(selectedCode),
                        recipeCode: selectedCode,
                        embedded: true,
                        onFavoriteChanged: (code, fav, name) =>
                            provider.syncFavoriteState(
                              code,
                              favorite: fav,
                              recipeName: name,
                            ),
                        onCooked: provider.loadHistory,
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
    final rowCount = (recipes.length + 1) ~/ 2;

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
                Icon(
                  Icons.wifi_off_rounded,
                  size: 18,
                  color: AppColors.warn,
                ),
                const SizedBox(width: 8),
                Expanded(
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
                  prefixIcon: Icon(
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
                  showCheckmark: false,
                  selectedColor: AppColors.green,
                  backgroundColor: AppColors.surface,
                  side: BorderSide(
                    color: activeMeal == value
                        ? AppColors.green
                        : AppColors.border,
                  ),
                  labelStyle: TextStyle(
                    color: activeMeal == value
                        ? AppColors.surface
                        : AppColors.ink,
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
                      ? AppColors.surface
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
                      ? AppColors.surface
                      : AppColors.ink,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: provider.setFavoritesOnly,
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Panduan lengkap'),
                selected: provider.query.guidanceOnly,
                showCheckmark: false,
                selectedColor: AppColors.green,
                backgroundColor: AppColors.surface,
                side: BorderSide(
                  color: provider.query.guidanceOnly
                      ? AppColors.green
                      : AppColors.border,
                ),
                labelStyle: TextStyle(
                  color: provider.query.guidanceOnly
                      ? AppColors.surface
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
          child: TakarAnimatedSwitcher(
            child: KeyedSubtree(
              key: ValueKey(
                '$activeMeal|${provider.query.favoritesOnly}|${provider.query.guidanceOnly}',
              ),
              child: AsyncStateView(
                loading: provider.loading,
                hasData: recipes.isNotEmpty,
                error: provider.error,
                onRetry: provider.loadInitial,
                empty: recipes.isEmpty,
                emptyMessage:
                    'Tidak ada resep yang cocok dengan filter saat ini.',
                builder: (context) => RefreshIndicator(
                  color: AppColors.green,
                  onRefresh: provider.loadInitial,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 104),
                    itemCount:
                        rowCount +
                        (provider.hasNext && !provider.offline ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= rowCount) {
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
                      // Grid 2 kolom manual: tinggi kartu ikut ukuran teks pengguna, tanpa rasio tetap.
                      final right = index * 2 + 1;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _gridCard(provider, recipes[index * 2]),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: right < recipes.length
                                  ? _gridCard(provider, recipes[right])
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _gridCard(RecipeBookProvider provider, RecipeSummary recipe) {
    final stock = recipe.stockMatch;
    // stock_match hanya dikirim server saat filter stok aktif.
    final (label, tone, icon) = stock == null
        ? (
            'Lihat resep →',
            StatusPillTone.neutral,
            Icons.menu_book_outlined,
          )
        : stock.complete
        ? ('Semua bahan tersedia', StatusPillTone.safe, Icons.check_circle)
        : (
            'butuh ${stock.missingIngredients.length} bahan tambahan',
            StatusPillTone.warn,
            Icons.add_circle,
          );
    final visual = RecipeVisual(
      recipeName: recipe.name,
      mealType: recipe.mealType,
      apiPhoto: recipe.photo,
      compact: true,
    );
    final price = recipe.cost == null
        ? 'Harga belum tersedia'
        : formatRupiah(recipe.cost!);
    return RecipeGridCard(
      title: recipe.name,
      subtitle: '${recipe.mealLabel} · $price',
      statusLabel: label,
      statusTone: tone,
      statusIcon: icon,
      imageWidget: _isWide
          ? visual
          // Hanya di HP: di tablet panel detail berada di rute yang sama, tag Hero tidak boleh kembar.
          : Hero(tag: 'recipe-photo-${recipe.recipeCode}', child: visual),
      onTap: () => _openRecipe(provider, recipe.recipeCode),
    );
  }

  ButtonStyle get _roundButton => IconButton.styleFrom(
    backgroundColor: AppColors.surface,
    foregroundColor: AppColors.green,
    side: BorderSide(color: AppColors.border),
    minimumSize: const Size(44, 44),
  );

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
              child: Icon(
                Icons.menu_book_rounded,
                size: 32,
                color: AppColors.green,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Pilih Resep di Panel Kiri',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Takaran bahan, rincian gizi, serta langkah memasak akan tampil di sini.',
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

  // Preset sama dengan PRICE_LIMITS web; nominal sendiri tetap boleh (Rp 1.000–10.000.000).
  static const _presetPrices = [10000, 15000, 25000, 50000];
  static const _minPrice = 1000;
  static const _maxPrice = 10000000;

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
      if (parsedPrice == null || parsedPrice < _minPrice) {
        setState(() {
          _priceError =
              'Masukkan batas harga minimal ${formatRupiah(_minPrice)}.';
        });
        return;
      }
      if (parsedPrice > _maxPrice) {
        setState(() {
          _priceError = 'Batas harga maksimal ${formatRupiah(_maxPrice)}.';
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
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          Text(
            'Kecocokan Stok Pantry',
            style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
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
                  showCheckmark: false,
                  selectedColor: AppColors.green,
                  backgroundColor: AppColors.surface,
                  side: BorderSide(
                    color: _stock == value ? AppColors.green : AppColors.border,
                  ),
                  labelStyle: TextStyle(
                    color: _stock == value ? AppColors.surface : AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _stock = value),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Batas Estimasi Harga (Rp)',
            style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
          ),
          const SizedBox(height: 4),
          Text(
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
