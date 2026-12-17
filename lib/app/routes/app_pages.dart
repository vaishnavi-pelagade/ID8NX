import 'package:get/get.dart';

import '../../presentation/modules/log_visit/bindings/log_visit_binding.dart';
import '../../presentation/modules/log_visit/views/log_visit_view.dart';
import '../../presentation/modules/visits/bindings/visits_binding.dart';
import '../../presentation/modules/visits/views/visits_view.dart';
import 'app_routes.dart';

abstract final class AppPages {
  static const String initial = AppRoutes.visits;

  static final List<GetPage<dynamic>> routes = [
    GetPage(name: AppRoutes.visits, page: () => const VisitsView(), binding: VisitsBinding()),
    GetPage(
      name: AppRoutes.logVisit,
      page: () => const LogVisitView(),
      binding: LogVisitBinding(),
      transition: Transition.downToUp,
      fullscreenDialog: true,
    ),
  ];
}
