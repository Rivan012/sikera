import 'package:get/get.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../data/models/admin_sheets_model.dart';

class AdminSheetsController extends GetxController {
  final sheetsData = Rxn<AdminSheetsResponse>();
  final isLoading = false.obs;
  final errorMessage = ''.obs;

  final activeViewIndex = 0.obs; // 0 = Responden, 1 = Log Sinkronisasi
  final statusFilter = 'all'.obs;
  final searchQuery = ''.obs;

  List<AdminRespondenItem> get filteredResponden {
    final all = sheetsData.value?.respondenData ?? const <AdminRespondenItem>[];
    final q = searchQuery.value.trim().toLowerCase();
    final st = statusFilter.value;
    return all.where((item) {
      if (st != 'all' && item.status != st) return false;
      if (q.isEmpty) return true;
      final haystack = [
        item.nim ?? '',
        item.namaInisial,
        item.prodi ?? '',
        item.fakultas ?? '',
        item.status,
      ].join(' ').toLowerCase();
      return haystack.contains(q);
    }).toList();
  }

  Future<void> fetchSheets({bool forceRefresh = false}) async {
    if (sheetsData.value != null && !forceRefresh) return;
    if (sheetsData.value == null || forceRefresh) {
      isLoading.value = true;
    }
    errorMessage.value = '';

    final response = await ApiService.get(ApiConstants.adminSheets);
    isLoading.value = false;

    if (response.success && response.data is Map) {
      sheetsData.value = AdminSheetsResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } else if (sheetsData.value == null || forceRefresh) {
      errorMessage.value =
          response.message ??
          'Data lembar Google Sheets belum dapat dimuat. Periksa koneksi lalu coba lagi.';
    }
  }
}
