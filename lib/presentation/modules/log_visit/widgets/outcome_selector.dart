import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../domain/entities/visit_outcome.dart';
import '../../../shared/extensions/visit_outcome_ui.dart';

/// 2×2 grid of large tap targets, easy to hit one-handed on the move.
class OutcomeSelector extends StatelessWidget {
  const OutcomeSelector({super.key, required this.selected, required this.onSelected, required this.showError});

  final VisitOutcome? selected;
  final ValueChanged<VisitOutcome> onSelected;
  final bool showError;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppSpacing.sm + 2,
          crossAxisSpacing: AppSpacing.sm + 2,
          childAspectRatio: 1.9,
          children: [
            for (final outcome in VisitOutcome.values)
              _OutcomeTile(outcome: outcome, selected: selected == outcome, onTap: () => onSelected(outcome)),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: showError
              ? const Padding(
                  padding: EdgeInsets.only(top: AppSpacing.sm, left: AppSpacing.xs),
                  child: Text(
                    'Pick what happened at the shop',
                    style: TextStyle(color: AppColors.danger, fontSize: 12.5),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _OutcomeTile extends StatelessWidget {
  const _OutcomeTile({required this.outcome, required this.selected, required this.onTap});

  final VisitOutcome outcome;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? outcome.softColor : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: selected ? outcome.color : AppColors.line, width: selected ? 1.8 : 1),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: selected ? outcome.color : outcome.softColor,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(outcome.icon, size: 20, color: selected ? Colors.white : outcome.color),
                ),
                const SizedBox(width: AppSpacing.sm + 2),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        outcome.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: selected ? outcome.color : AppColors.ink,
                        ),
                      ),
                      Text(
                        outcome.hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.inkMuted, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
