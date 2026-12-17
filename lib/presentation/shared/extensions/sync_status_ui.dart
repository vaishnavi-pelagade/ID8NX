import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../domain/entities/sync_status.dart';

extension SyncStatusUi on SyncStatus {
  IconData get icon => switch (this) {
    SyncStatus.pending => Icons.schedule_rounded,
    SyncStatus.syncing => Icons.sync_rounded,
    SyncStatus.synced => Icons.cloud_done_rounded,
    SyncStatus.failed => Icons.cloud_off_rounded,
  };

  String get label => switch (this) {
    SyncStatus.pending => 'Waiting',
    SyncStatus.syncing => 'Syncing',
    SyncStatus.synced => 'Synced',
    SyncStatus.failed => 'Not synced',
  };

  Color get color => switch (this) {
    SyncStatus.pending => AppColors.warning,
    SyncStatus.syncing => AppColors.info,
    SyncStatus.synced => AppColors.success,
    SyncStatus.failed => AppColors.danger,
  };

  Color get softColor => switch (this) {
    SyncStatus.pending => AppColors.warningSoft,
    SyncStatus.syncing => AppColors.infoSoft,
    SyncStatus.synced => AppColors.successSoft,
    SyncStatus.failed => AppColors.dangerSoft,
  };
}
