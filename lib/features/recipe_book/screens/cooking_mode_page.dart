import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';

import '../data/recipe_models.dart';
import '../widgets/cooking_timer_ring.dart';

/// Layar Mode Memasak Dapur:
/// - Gesture swipe kiri/kanan (`PageView`) untuk berpindah langkah.
/// - Timer cincin kustom yang otomatis mendeteksi durasi menit dari langkah aktif.
/// - Checklist bahan yang tersimpan otomatis ke `SharedPreferences`.
class CookingModePage extends StatefulWidget {
  const CookingModePage({
    super.key,
    required this.detail,
    this.onFinishToCookTracker,
  });

  final RecipeDetail detail;
  final VoidCallback? onFinishToCookTracker;

  @override
  State<CookingModePage> createState() => _CookingModePageState();
}

class _CookingModePageState extends State<CookingModePage> {
  PageController? _pageController;
  int _activeStep = 0;
  Set<String> _checkedIngredientCodes = {};
  bool _restored = false;

  List<String> get _steps => widget.detail.steps;

  String get _progressKey =>
      'takarkuy.cooking.progress.${widget.detail.recipeCode}.${widget.detail.servings}';

  @override
  void initState() {
    super.initState();
    _restoreProgress();
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  Future<void> _restoreProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_progressKey);
    var initialStep = 0;
    var checked = <String>{};
    if (raw != null) {
      try {
        final decoded = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        final savedStep = decoded['step'] as int? ?? 0;
        if (savedStep >= 0 && savedStep < _steps.length) {
          initialStep = savedStep;
        }
        checked = {
          for (final code in (decoded['checked'] as List? ?? const []))
            code.toString(),
        };
      } on FormatException {
        // Abaikan cache progres rusak.
      }
    }
    if (!mounted) return;
    setState(() {
      _activeStep = initialStep;
      _checkedIngredientCodes = checked;
      _pageController = PageController(initialPage: initialStep);
      _restored = true;
    });
  }

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _progressKey,
      jsonEncode({
        'step': _activeStep,
        'checked': _checkedIngredientCodes.toList(),
      }),
    );
  }

  Future<void> _clearProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_progressKey);
  }

  Future<void> _resetAll() async {
    await _clearProgress();
    if (!mounted) return;
    setState(() {
      _activeStep = 0;
      _checkedIngredientCodes = {};
    });
    _pageController?.animateToPage(
      0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
    showAppSnackBar(context, 'Progres mode memasak diatur ulang.');
  }

  void _goToStep(int target) {
    if (target < 0 || target >= _steps.length) return;
    _pageController?.animateToPage(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _finishCooking() async {
    await _clearProgress();
    if (!mounted) return;
    Navigator.pop(context);
    widget.onFinishToCookTracker?.call();
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    if (steps.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(title: const Text('Mode Memasak')),
        body: const Center(
          child: Text('Resep ini belum memiliki langkah memasak.'),
        ),
      );
    }

    if (!_restored || _pageController == null) {
      return Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(title: const Text('Mode Memasak')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final stepRatio = (_activeStep + 1) / steps.length;
    final isLastStep = _activeStep == steps.length - 1;
    final suggestedMinutes = extractMinutesFromStep(steps[_activeStep]);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: Text(widget.detail.name),
        actions: [
          IconButton(
            tooltip: 'Atur ulang progres masak',
            onPressed: _resetAll,
            icon: const Icon(Icons.restart_alt_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Langkah ${_activeStep + 1} dari ${steps.length}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.green,
                      ),
                    ),
                    const Text(
                      'Geser kiri/kanan untuk pindah',
                      style: TextStyle(fontSize: 11.5, color: AppColors.muted),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: stepRatio,
                    minHeight: 6,
                    backgroundColor: AppColors.soft,
                    color: AppColors.green,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
              children: [
                SizedBox(
                  height: 200,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: steps.length,
                    onPageChanged: (index) {
                      setState(() => _activeStep = index);
                      _saveProgress();
                    },
                    itemBuilder: (context, index) {
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.line, width: 1.4),
                        ),
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.lime,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'LANGKAH ${index + 1}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.green,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                steps[index],
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  height: 1.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                CookingTimerRing(
                  stepIndex: _activeStep,
                  suggestedMinutes: suggestedMinutes,
                ),
                const SizedBox(height: 14),
                Material(
                  color: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Checklist Persiapan Bahan (${_checkedIngredientCodes.length}/${widget.detail.ingredients.length})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        for (final ingredient in widget.detail.ingredients)
                          CheckboxListTile(
                            value: _checkedIngredientCodes.contains(
                              ingredient.ingredientCode,
                            ),
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            activeColor: AppColors.green,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              '${ingredient.name} • ${formatGrams(ingredient.grams)} g',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.ink,
                                decoration: _checkedIngredientCodes.contains(
                                  ingredient.ingredientCode,
                                )
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            onChanged: (checked) {
                              setState(() {
                                if (checked ?? false) {
                                  _checkedIngredientCodes.add(
                                    ingredient.ingredientCode,
                                  );
                                } else {
                                  _checkedIngredientCodes.remove(
                                    ingredient.ingredientCode,
                                  );
                                }
                              });
                              _saveProgress();
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: _activeStep > 0
                          ? () => _goToStep(_activeStep - 1)
                          : null,
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text(
                        'Sebelumnya',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: isLastStep
                          ? _finishCooking
                          : () => _goToStep(_activeStep + 1),
                      icon: Icon(
                        isLastStep
                            ? Icons.check_circle_outline_rounded
                            : Icons.arrow_forward_rounded,
                        size: 18,
                      ),
                      label: Text(
                        isLastStep ? 'Selesai & Catat' : 'Berikutnya',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
