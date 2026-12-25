import 'package:get/get.dart';

import 'admin_assessment_controller.dart';
import 'controllers/admin_dashboard_controller.dart';
import 'controllers/admin_evaluations_controller.dart';
import 'controllers/admin_hotlines_controller.dart';
import 'controllers/admin_modules_controller.dart';
import 'controllers/admin_posters_controller.dart';
import 'controllers/admin_ratings_controller.dart';
import 'controllers/admin_sheets_controller.dart';
import 'controllers/admin_users_controller.dart';

class AdminBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AdminDashboardController>(
      () => AdminDashboardController(),
      fenix: true,
    );
    Get.lazyPut<AdminUsersController>(
      () => AdminUsersController(),
      fenix: true,
    );
    Get.lazyPut<AdminModulesController>(
      () => AdminModulesController(),
      fenix: true,
    );
    Get.lazyPut<AdminAssessmentController>(
      () => AdminAssessmentController(),
      fenix: true,
    );
    Get.lazyPut<AdminPostersController>(
      () => AdminPostersController(),
      fenix: true,
    );
    Get.lazyPut<AdminEvaluationsController>(
      () => AdminEvaluationsController(),
      fenix: true,
    );
    Get.lazyPut<AdminSheetsController>(
      () => AdminSheetsController(),
      fenix: true,
    );
    Get.lazyPut<AdminRatingsController>(
      () => AdminRatingsController(),
      fenix: true,
    );
    Get.lazyPut<AdminHotlinesController>(
      () => AdminHotlinesController(),
      fenix: true,
    );
  }
}
