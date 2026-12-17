import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/connectivity_pill.dart';
import '../controllers/visits_controller.dart';
import 'sync_banner.dart';

/// Gradient hero at the top of today's visits: brand, date, stats, sync state.
class VisitsHeader extends GetView<VisitsController> {
  const VisitsHeader({super.key, required this.onConnectivityTap});

  final VoidCallback onConnectivityTap;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final topInset = MediaQuery.paddingOf(context).top;

    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppRadius.xl + 4)),
      ),
      padding: EdgeInsets.fromLTRB(AppSpacing.xl, topInset + AppSpacing.md, AppSpacing.xl, AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _Wordmark(),
              const Spacer(),
              Obx(() => ConnectivityPill(isOnline: controller.isOnline.value, onTap: onConnectivityTap)),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text(
            '${DateFormatter.greeting(today)} 👋',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            "Today's visits",
            style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.8),
          ),
          const SizedBox(height: 2),
          Text(DateFormatter.day(today), style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 14)),
          const SizedBox(height: AppSpacing.xl),
          Obx(
            () => Row(
              children: [
                _StatTile(label: 'Visits', value: '${controller.todayVisits.length}', icon: Icons.storefront_rounded),
                const SizedBox(width: AppSpacing.sm),
                _StatTile(label: 'Orders', value: '${controller.ordersCount}', icon: Icons.shopping_bag_rounded),
                const SizedBox(width: AppSpacing.sm),
                _StatTile(
                  label: 'Synced',
                  value: '${controller.syncedCount}/${controller.todayVisits.length}',
                  icon: Icons.cloud_done_rounded,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const SyncBanner(),
        ],
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(9)),
          child: const Icon(Icons.route_rounded, size: 18, color: AppColors.primary),
        ),
        const SizedBox(width: AppSpacing.sm),
        const Text(
          'ID8NX',
          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 2.4),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: Colors.white.withValues(alpha: 0.85)),
            const SizedBox(height: AppSpacing.sm),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                value,
                key: ValueKey(value),
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
              ),
            ),
            Text(
              label,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
