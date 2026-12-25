import 'dart:convert';

import 'package:get/get.dart';

import '../../core/services/local_notification_service.dart';
import '../../core/services/storage_service.dart';
import '../../data/models/user_model.dart';
import '../admin/admin_assessment_controller.dart';
import '../admin/controllers/admin_dashboard_controller.dart';
import '../admin/controllers/admin_evaluations_controller.dart';
import '../admin/controllers/admin_hotlines_controller.dart';
import '../admin/controllers/admin_modules_controller.dart';
import '../admin/controllers/admin_ratings_controller.dart';
import '../admin/controllers/admin_users_controller.dart';
import '../education/education_controller.dart';
import '../home/home_controller.dart';
import '../profile/profile_controller.dart';

class MainNavController extends GetxController {
  final currentIndex = 0.obs;
  final isAdmin = false.obs;

  int get tabCount => isAdmin.value ? 9 : 3;
  int get profileTabIndex => isAdmin.value ? 3 : 2;

  @override
  void onInit() {
    super.onInit();
    syncRoleFromStorage();
  }

  @override
  void onReady() {
    super.onReady();
    if (!isAdmin.value &&
        LocalNotificationService.instance.consumePendingPosttestNavigation()) {
      LocalNotificationService.instance.openPosttestDestination();
    }
  }

  void syncRoleFromStorage() {
    final raw = StorageService.getUserJson();
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        syncUserRole(UserModel.fromJson(decoded));
      }
    } catch (_) {}
  }

  void syncUserRole(UserModel? user) {
    final admin = user?.isAdmin ?? false;
    if (isAdmin.value != admin) {
      isAdmin.value = admin;
      if (currentIndex.value >= tabCount) {
        currentIndex.value = 0;
      }
    }
  }

  void changeTab(int index) {
    final clamped = index.clamp(0, tabCount - 1);
    currentIndex.value = clamped;

    try {
      if (isAdmin.value) {
        switch (clamped) {
          case 0:
            if (Get.isRegistered<AdminDashboardController>()) {
              Get.find<AdminDashboardController>().fetchDashboard(
                forceRefresh: true,
              );
            }
          case 1:
            if (Get.isRegistered<AdminAssessmentController>()) {
              Get.find<AdminAssessmentController>().loadPretestTab(
                forceRefresh: true,
              );
            }
          case 2:
            if (Get.isRegistered<AdminAssessmentController>()) {
              Get.find<AdminAssessmentController>().fetchPosttestQuestions(
                forceRefresh: true,
              );
            }
          case 3:
            if (Get.isRegistered<ProfileController>()) {
              Get.find<ProfileController>().fetchProfile(forceRefresh: true);
            }
          case 4:
            if (Get.isRegistered<AdminModulesController>()) {
              Get.find<AdminModulesController>().fetchModules(
                forceRefresh: true,
              );
            }
          case 5:
            if (Get.isRegistered<AdminUsersController>()) {
              Get.find<AdminUsersController>().fetchUsers(forceRefresh: true);
            }
          case 6:
            if (Get.isRegistered<AdminEvaluationsController>()) {
              Get.find<AdminEvaluationsController>().fetchEvaluations(
                forceRefresh: true,
              );
            }
          case 7:
            if (Get.isRegistered<AdminRatingsController>()) {
              Get.find<AdminRatingsController>().fetchRatings(
                forceRefresh: true,
              );
            }
          case 8:
            if (Get.isRegistered<AdminHotlinesController>()) {
              Get.find<AdminHotlinesController>().fetchHotlines(
                forceRefresh: true,
              );
            }
        }
      } else {
        if (clamped == 0 && Get.isRegistered<HomeController>()) {
          Get.find<HomeController>().fetchDashboard(forceRefresh: true);
        } else if (clamped == 1 && Get.isRegistered<EducationController>()) {
          Get.find<EducationController>().fetchModules(forceRefresh: true);
        } else if (clamped == 2 && Get.isRegistered<ProfileController>()) {
          Get.find<ProfileController>().fetchProfile(forceRefresh: true);
        }
      }
    } catch (_) {}
  }
}
