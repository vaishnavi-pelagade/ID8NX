import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/spinning_icon.dart';
import '../controllers/visits_controller.dart';

/// One line, in the header, that tells the agent whether their work is safe.
class SyncBanner extends GetView<VisitsController> {
  const SyncBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final state = _resolve();
      return AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.sm, AppSpacing.sm),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            state.spinning
                ? SpinningIcon(child: Icon(state.icon, color: Colors.white, size: 20))
                : Icon(state.icon, color: Colors.white, size: 20),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.title,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  if (state.subtitle != null)
                    Text(state.subtitle!, style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 12)),
                ],
              ),
            ),
            if (state.showAction)
              TextButton(
                onPressed: controller.syncNow,
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.18),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  minimumSize: const Size(0, 36),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
                ),
                child: const Text('Sync now', style: TextStyle(fontWeight: FontWeight.w700)),
              )
            else
              const SizedBox(height: 36),
          ],
        ),
      );
    });
  }

  _BannerState _resolve() {
    final unsynced = controller.unsyncedCount;
    final visitsWord = unsynced == 1 ? 'visit' : 'visits';
    final older = controller.olderUnsyncedCount.value;
    final olderNote = older > 0 ? ' (incl. $older from earlier days)' : '';

    if (!controller.isOnline.value) {
      return _BannerState(
        icon: Icons.cloud_off_rounded,
        title: unsynced == 0 ? "You're offline" : '$unsynced $visitsWord saved on this phone$olderNote',
        subtitle: unsynced == 0 ? 'New visits are saved on this phone' : 'They will sync when you are back online',
      );
    }

    if (controller.isSyncing.value) {
      return _BannerState(icon: Icons.sync_rounded, title: 'Syncing $unsynced $visitsWord…', spinning: true);
    }

    if (unsynced == 0) {
      return const _BannerState(
        icon: Icons.verified_rounded,
        title: 'All visits synced',
        subtitle: 'Nothing is waiting on this phone',
      );
    }

    final next = controller.nextRetryAt.value;
    return _BannerState(
      icon: Icons.schedule_rounded,
      title: '$unsynced $visitsWord waiting to sync$olderNote',
      subtitle: next == null ? null : 'Next retry ${DateFormatter.countdown(next, controller.now.value)}',
      showAction: true,
    );
  }
}

class _BannerState {
  const _BannerState({
    required this.icon,
    required this.title,
    this.subtitle,
    this.spinning = false,
    this.showAction = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool spinning;
  final bool showAction;
}
