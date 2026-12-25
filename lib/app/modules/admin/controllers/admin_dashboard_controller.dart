import 'package:get/get.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../data/models/admin_dashboard_model.dart';

class AdminDashboardController extends GetxController {
  final dashboard = Rxn<AdminDashboardModel>();
  final isLoading = false.obs;
  final errorMessage = ''.obs;

  Future<void> fetchDashboard({bool forceRefresh = false}) async {
    if (dashboard.value != null && !forceRefresh) return;
    if (dashboard.value == null || forceRefresh) {
      isLoading.value = true;
    }
    errorMessage.value = '';

    final response = await ApiService.get(ApiConstants.adminDashboard);
    isLoading.value = false;

    if (response.success && response.data is Map) {
      dashboard.value = AdminDashboardModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } else if (dashboard.value == null) {
      errorMessage.value =
          response.message ??
          'Data ringkasan dashboard admin belum dapat dimuat. Periksa koneksi lalu coba lagi.';
    }
  }
}
