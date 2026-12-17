import 'package:flutter/material.dart';

import '../../../domain/entities/sync_status.dart';
import '../extensions/sync_status_ui.dart';
import 'spinning_icon.dart';

/// Small pill showing a visit's sync state. Icon and color together, so it
/// reads at a glance in sunlight.
class SyncStatusBadge extends StatelessWidget {
  const SyncStatusBadge({super.key, required this.status});

  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(status.icon, size: 14, color: status.color);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: status.softColor, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          status == SyncStatus.syncing ? SpinningIcon(child: icon) : icon,
          const SizedBox(width: 5),
          Text(
            status.label,
            style: TextStyle(color: status.color, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
