import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/network/network_simulator.dart';
import '../controllers/visits_controller.dart';

/// Lets a reviewer switch the stub endpoint between online, flaky and offline.
class NetworkSimulatorSheet extends GetView<VisitsController> {
  const NetworkSimulatorSheet({super.key});

  static Future<void> show() => Get.bottomSheet<void>(const NetworkSimulatorSheet(), isScrollControlled: true);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Network simulator', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Visits upload to a local stub endpoint. Pick how it behaves, the way a phone would out in the field.',
              style: TextStyle(color: AppColors.inkSoft, height: 1.4),
            ),
            const SizedBox(height: AppSpacing.xl),
            Obx(
              () => Column(
                children: [
                  for (final mode in NetworkMode.values) ...[
                    _ModeTile(
                      mode: mode,
                      selected: controller.networkMode.value == mode,
                      onTap: () => controller.setNetworkMode(mode),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({required this.mode, required this.selected, required this.onTap});

  final NetworkMode mode;
  final bool selected;
  final VoidCallback onTap;

  (IconData, Color) get _style => switch (mode) {
    NetworkMode.online => (Icons.wifi_rounded, AppColors.success),
    NetworkMode.flaky => (Icons.network_check_rounded, AppColors.warning),
    NetworkMode.offline => (Icons.wifi_off_rounded, AppColors.danger),
  };

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _style;
    return Material(
      color: selected ? color.withValues(alpha: 0.08) : AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: selected ? color : AppColors.line, width: selected ? 1.6 : 1),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(mode.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(mode.description, style: const TextStyle(color: AppColors.inkSoft, fontSize: 13)),
                  ],
                ),
              ),
              AnimatedOpacity(
                opacity: selected ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(Icons.check_circle_rounded, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
