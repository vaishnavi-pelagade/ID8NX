import 'package:get/get.dart';

import '../controllers/log_visit_controller.dart';

class LogVisitBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => LogVisitController(repository: Get.find(), syncService: Get.find(), photoStore: Get.find()));
  }
}
