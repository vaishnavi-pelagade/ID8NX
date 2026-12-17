import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';

class EmptyVisits extends StatelessWidget {
  const EmptyVisits({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [AppColors.primary.withValues(alpha: 0.14), AppColors.accent.withValues(alpha: 0.08)],
              ),
            ),
            child: const Icon(Icons.storefront_rounded, size: 46, color: AppColors.primary),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('No visits yet today', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Log each shop as you leave it. Visits save on your phone, even with no signal.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.inkSoft, height: 1.45),
          ),
        ],
      ),
    );
  }
}
