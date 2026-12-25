import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/constants/api_constants.dart';
import '../../core/services/api_service.dart';
import '../../core/services/google_auth_service.dart';
import '../../core/services/local_notification_service.dart';
import '../../core/services/storage_service.dart';
import '../../data/models/dashboard_model.dart';
import '../../data/models/module_model.dart';
import '../../data/models/user_model.dart';
import '../../routes/app_pages.dart';
import '../education/education_controller.dart';
import '../main_nav/main_nav_controller.dart';
import 'widgets/rating_popup.dart';

class HomeController extends GetxController {
  final isLoading = true.obs;
  final errorMessage = ''.obs;
  final dashboardData = Rxn<DashboardDataModel>();
  final currentUser = Rxn<UserModel>();

  final searchController = TextEditingController();
  final searchQuery = ''.obs;
  final posttestPopupStatus = ValueNotifier<GlobalPosttestStatus?>(null);

  DateTime Function() nowProvider = DateTime.now;
  math.Random? popupRandom;

  GlobalPosttestStatus? get activePosttestStatus {
    final fromDashboard = dashboardData.value?.posttestStatus;
    if (fromDashboard != null) return fromDashboard;
    if (Get.isRegistered<EducationController>()) {
      return Get.find<EducationController>().posttestStatus.value;
    }
    return null;
  }

  void syncPopupPosttestStatus() {
    posttestPopupStatus.value = activePosttestStatus;
  }

  Future<void> refreshPosttestStatusQuietly() async {
    await fetchDashboard(forceRefresh: false);
    if (Get.isRegistered<EducationController>()) {
      await Get.find<EducationController>().fetchGlobalPosttestStatus(
        forceRefresh: true,
      );
    }
    syncPopupPosttestStatus();
  }

  @override
  void onInit() {
    super.onInit();
    _loadLocalUser();
    fetchDashboard();
  }

  @override
  void onClose() {
    searchController.dispose();
    posttestPopupStatus.dispose();
    super.onClose();
  }

  void _loadLocalUser() {
    final userJson = StorageService.getUserJson();
    if (userJson != null && userJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(userJson);
        if (decoded is Map<String, dynamic>) {
          currentUser.value = UserModel.fromJson(decoded);
          if (Get.isRegistered<MainNavController>()) {
            Get.find<MainNavController>().syncUserRole(currentUser.value);
          }
        }
      } catch (_) {}
    }
  }

  Future<void> fetchDashboard({bool forceRefresh = false}) async {
    if (!StorageService.hasToken) {
      Get.offAllNamed(Routes.LOGIN);
      return;
    }

    if (dashboardData.value == null || forceRefresh) {
      isLoading.value = true;
    }
    errorMessage.value = '';

    final response = await ApiService.get(ApiConstants.dashboard);

    isLoading.value = false;

    if (response.success && response.data != null) {
      if (response.data is Map<String, dynamic>) {
        final syncedAt = Get.isRegistered<EducationController>()
            ? Get.find<EducationController>().nowProvider()
            : nowProvider();
        dashboardData.value = DashboardDataModel.fromJson(
          response.data,
          serverTime: response.serverTime,
          syncedAt: syncedAt,
        );
        syncPopupPosttestStatus();
        if (dashboardData.value?.user != null) {
          currentUser.value = dashboardData.value!.user;
          if (Get.isRegistered<MainNavController>()) {
            Get.find<MainNavController>().syncUserRole(currentUser.value);
          }
        }
        if (dashboardData.value?.pretestStatus != null &&
            Get.isRegistered<EducationController>()) {
          Get.find<EducationController>().applyServerPretestStatus(
            dashboardData.value!.pretestStatus!,
          );
        }
        if (dashboardData.value?.posttestStatus != null) {
          if (Get.isRegistered<EducationController>()) {
            Get.find<EducationController>().applyDashboardPosttestStatus(
              dashboardData.value!.posttestStatus!,
              serverTime: response.serverTime,
            );
          } else {
            await LocalNotificationService.instance.syncPosttestCountdown(
              dashboardData.value!.posttestStatus!,
              now: syncedAt,
            );
          }
        }
      }
    } else {
      if (dashboardData.value == null) {
        errorMessage.value = response.message ?? 'Gagal memuat ringkasan beranda.';
      }
    }
  }

  Future<RatingSubmitResult> submitRating(int rating) async {
    final response = await ApiService.post(
      ApiConstants.rating,
      body: {'rating': rating},
    );
    if (response.success) {
      return const RatingSubmitResult(success: true);
    }
    return RatingSubmitResult(
      success: false,
      message: response.message?.trim().isNotEmpty == true
          ? response.message!.trim()
          : 'Penilaian belum dapat dikirim. Coba lagi nanti.',
    );
  }

  Future<void> logout() async {
    await ApiService.post(ApiConstants.logout);
    await GoogleAuthService.signOut();
    await LocalNotificationService.instance.cancelPosttestNotifications();
    await StorageService.clearAuth();
    Get.offAllNamed(Routes.LOGIN);
  }
}
