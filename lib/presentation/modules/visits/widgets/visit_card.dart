import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../domain/entities/sync_status.dart';
import '../../../../domain/entities/visit.dart';
import '../../../shared/extensions/visit_outcome_ui.dart';
import '../../../shared/widgets/sync_status_badge.dart';

class VisitCard extends StatelessWidget {
  const VisitCard({
    super.key,
    required this.visit,
    required this.photo,
    required this.retryLabel,
    required this.onRetry,
  });

  final Visit visit;
  final File? photo;

  /// Shown under a failed visit, e.g. "Retrying in 12s".
  final String? retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final failed = visit.syncStatus == SyncStatus.failed;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: failed ? AppColors.danger.withValues(alpha: 0.25) : AppColors.line),
        boxShadow: [
          BoxShadow(color: AppColors.ink.withValues(alpha: 0.04), blurRadius: 18, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md + 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Thumbnail(visit: visit, photo: photo),
                const SizedBox(width: AppSpacing.md + 2),
                Expanded(child: _Details(visit: visit)),
                const SizedBox(width: AppSpacing.sm),
                SyncStatusBadge(status: visit.syncStatus),
              ],
            ),
          ),
          if (failed) _FailureStrip(error: visit.lastSyncError, retryLabel: retryLabel, onRetry: onRetry),
        ],
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.visit, required this.photo});

  final Visit visit;
  final File? photo;

  @override
  Widget build(BuildContext context) {
    final outcome = visit.outcome;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: SizedBox(
        width: 58,
        height: 58,
        child: photo != null
            ? Image.file(photo!, fit: BoxFit.cover, cacheWidth: 180)
            : ColoredBox(
                color: outcome.softColor,
                child: Icon(outcome.icon, color: outcome.color, size: 26),
              ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final outcome = visit.outcome;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          visit.shopName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 3),
        Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: outcome.color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            // One shrinkable line, so a long label, the time and the photo
            // icon never overflow next to the sync badge on narrow phones.
            Flexible(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: outcome.label,
                      style: TextStyle(color: outcome.color, fontWeight: FontWeight.w700),
                    ),
                    TextSpan(
                      text: '  ·  ${DateFormatter.time(visit.createdAt)}',
                      style: const TextStyle(color: AppColors.inkMuted),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
            ),
            if (visit.hasPhoto) ...[
              const SizedBox(width: 6),
              const Icon(Icons.photo_camera_rounded, size: 13, color: AppColors.inkMuted),
            ],
          ],
        ),
        if (visit.note.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            visit.note,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.inkSoft, fontSize: 13.5, height: 1.35),
          ),
        ],
      ],
    );
  }
}

class _FailureStrip extends StatelessWidget {
  const _FailureStrip({required this.error, required this.retryLabel, required this.onRetry});

  final String? error;
  final String? retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final detail = [?error, ?retryLabel].join(' · ');
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.xs, AppSpacing.xs),
      decoration: const BoxDecoration(
        color: Color(0xFFFFF5F6),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppRadius.lg)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.danger),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.danger, fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry now'),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          ),
        ],
      ),
    );
  }
}
