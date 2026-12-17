import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../controllers/visits_controller.dart';
import '../widgets/empty_visits.dart';
import '../widgets/network_simulator_sheet.dart';
import '../widgets/visit_card.dart';
import '../widgets/visits_header.dart';

class VisitsView extends GetView<VisitsController> {
  const VisitsView({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: RefreshIndicator(
          onRefresh: controller.syncNow,
          color: AppColors.primary,
          edgeOffset: MediaQuery.paddingOf(context).top,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const SliverToBoxAdapter(child: VisitsHeader(onConnectivityTap: NetworkSimulatorSheet.show)),
              Obx(() {
                final visits = controller.todayVisits;
                // SliverList builds its items lazily, after this builder has
                // returned, so anything the items read must be subscribed here.
                controller.now.value;
                controller.isOnline.value;
                if (visits.isEmpty) {
                  return const SliverFillRemaining(hasScrollBody: false, child: EmptyVisits());
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, 110),
                  sliver: SliverList.separated(
                    itemCount: visits.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      if (index == 0) return _SectionTitle(count: visits.length);
                      final visit = visits[index - 1];
                      return VisitCard(
                        key: ValueKey(visit.id),
                        visit: visit,
                        photo: controller.photoFor(visit),
                        retryLabel: controller.retryLabelFor(visit),
                        onRetry: () => controller.retry(visit),
                      );
                    },
                  ),
                );
              }),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: controller.openLogVisit,
          icon: const Icon(Icons.add_location_alt_rounded),
          label: const Text('Log visit'),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.xs),
      child: Row(
        children: [
          Text('Timeline', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$count',
              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
