import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../domain/entities/visit_outcome.dart';

/// How each outcome looks. Kept out of the domain so the entity stays plain Dart.
extension VisitOutcomeUi on VisitOutcome {
  IconData get icon => switch (this) {
    VisitOutcome.orderPlaced => Icons.shopping_bag_rounded,
    VisitOutcome.followUp => Icons.event_repeat_rounded,
    VisitOutcome.noOrder => Icons.remove_shopping_cart_rounded,
    VisitOutcome.shopClosed => Icons.door_front_door_rounded,
  };

  Color get color => switch (this) {
    VisitOutcome.orderPlaced => AppColors.success,
    VisitOutcome.followUp => AppColors.info,
    VisitOutcome.noOrder => AppColors.warning,
    VisitOutcome.shopClosed => AppColors.inkSoft,
  };

  Color get softColor => switch (this) {
    VisitOutcome.orderPlaced => AppColors.successSoft,
    VisitOutcome.followUp => AppColors.infoSoft,
    VisitOutcome.noOrder => AppColors.warningSoft,
    VisitOutcome.shopClosed => AppColors.neutralSoft,
  };

  String get hint => switch (this) {
    VisitOutcome.orderPlaced => 'Took an order',
    VisitOutcome.followUp => 'Come back later',
    VisitOutcome.noOrder => 'Visited, no sale',
    VisitOutcome.shopClosed => 'Nobody there',
  };
}
