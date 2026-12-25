import 'package:get/get.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/admin_hotline_model.dart';
import '../widgets/admin_ui_components.dart';

class AdminHotlinesController extends GetxController {
  final hotlines = <AdminHotlineModel>[].obs;
  final categories = <String>[].obs;
  final summary = const AdminHotlineSummary().obs;

  final categoryFilter = 'all'.obs;
  final searchQuery = ''.obs;

  final isLoading = false.obs;
  final isSaving = false.obs;
  final deletingHotlineId = RxnInt();

  final errorMessage = ''.obs;
  final formError = ''.obs;

  Future<void> fetchHotlines({bool forceRefresh = false}) async {
    if (hotlines.isEmpty || forceRefresh) {
      isLoading.value = true;
    }
    errorMessage.value = '';

    final params = <String, String>{};
    if (categoryFilter.value != 'all') {
      params['category'] = categoryFilter.value;
    }
    final q = searchQuery.value.trim();
    if (q.isNotEmpty) {
      params['q'] = q;
    }

    final response = await ApiService.get(
      ApiConstants.adminHotlines,
      queryParams: params.isEmpty ? null : params,
    );
    isLoading.value = false;

    if (response.success && response.data is Map) {
      final map = Map<String, dynamic>.from(response.data as Map);
      final rawList = map['hotlines'];
      hotlines.value = rawList is List
          ? rawList
                .whereType<Map>()
                .map((e) => AdminHotlineModel.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [];
      final rawCats = map['categories'];
      if (rawCats is List) {
        categories.value = rawCats
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
      if (map['summary'] is Map) {
        summary.value = AdminHotlineSummary.fromJson(
          Map<String, dynamic>.from(map['summary'] as Map),
        );
      }
    } else if (hotlines.isEmpty || forceRefresh) {
      errorMessage.value =
          response.message ??
          'Daftar direktori layanan belum dapat dimuat. Periksa koneksi lalu coba lagi.';
    }
  }

  Future<void> setCategoryFilter(String category) async {
    if (categoryFilter.value == category) return;
    categoryFilter.value = category;
    await fetchHotlines(forceRefresh: true);
  }

  Future<void> setSearchQuery(String query) async {
    searchQuery.value = query.trim();
    await fetchHotlines(forceRefresh: true);
  }

  Future<bool> saveHotline({
    int? editingId,
    required String name,
    required String category,
    required String phoneNumber,
    String? whatsappNumber,
    String? address,
    String? operatingHours,
    String? description,
  }) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    formError.value = '';

    final payload = <String, dynamic>{
      'name': name.trim(),
      'category': category.trim(),
      'phone_number': phoneNumber.trim(),
      if (whatsappNumber != null) 'whatsapp_number': whatsappNumber.trim(),
      if (address != null) 'address': address.trim(),
      'operating_hours': (operatingHours == null || operatingHours.trim().isEmpty)
          ? '24 Jam'
          : operatingHours.trim(),
      if (description != null) 'description': description.trim(),
    };

    final response = editingId == null
        ? await ApiService.post(ApiConstants.adminHotlines, body: payload)
        : await ApiService.put(
            ApiConstants.adminHotlineItem(editingId),
            body: payload,
          );
    isSaving.value = false;

    if (response.success) {
      await fetchHotlines(forceRefresh: true);
      return true;
    }

    formError.value =
        response.message ?? 'Data layanan gagal disimpan. Periksa isian formulir.';
    return false;
  }

  Future<bool> deleteHotline(AdminHotlineModel hotline) async {
    if (deletingHotlineId.value != null) return false;
    deletingHotlineId.value = hotline.id;

    final response = await ApiService.delete(
      ApiConstants.adminHotlineItem(hotline.id),
    );
    deletingHotlineId.value = null;

    if (response.success) {
      hotlines.removeWhere((h) => h.id == hotline.id);
      await fetchHotlines(forceRefresh: true);
      showAdminSnackbar(
        title: 'Layanan Dihapus',
        message: '${hotline.name} berhasil dihapus dari direktori.',
        backgroundColor: AppTheme.success,
      );
      return true;
    }

    showAdminSnackbar(
      title: 'Gagal Menghapus',
      message: response.message ?? 'Layanan gagal dihapus.',
      backgroundColor: AppTheme.error,
    );
    return false;
  }
}
