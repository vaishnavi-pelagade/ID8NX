import 'package:get/get.dart';

import '../controllers/visits_controller.dart';

class VisitsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
      () => VisitsController(
        repository: Get.find(),
        syncService: Get.find(),
        simulator: Get.find(),
        photoStore: Get.find(),
      ),
    );
  }
}
