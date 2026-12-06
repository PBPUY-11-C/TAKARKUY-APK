import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';

/// Kerangka layar login/daftar: kanvas putih dengan cahaya lime-mint lembut dari atas.
class AmbientAuthScaffold extends StatelessWidget {
  const AmbientAuthScaffold({
    super.key,
    required this.body,
    this.showBackButton = false,
    this.onBack,
  });

  final Widget body;
  final bool showBackButton;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -1.1),
            radius: 1.1,
            colors: [Color(0x66D4F45A), Color(0x33E6F5EC), Color(0x00FFFFFF)],
            stops: [0, 0.45, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showBackButton)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4, top: 4),
                    child: IconButton(
                      tooltip: 'Kembali',
                      icon: const Icon(Icons.arrow_back),
                      color: AppColors.ink,
                      onPressed: onBack ?? () => Navigator.maybePop(context),
                    ),
                  ),
                ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}
