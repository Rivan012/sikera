import 'package:get/get.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/admin_evaluation_model.dart';
import '../../../data/models/admin_rating_model.dart';
import '../widgets/admin_ui_components.dart';

class AdminRatingsController extends GetxController {
  final ratings = <AdminRatingModel>[].obs;
  final pagination = const AdminPagination().obs;
  final summary = const AdminRatingSummary().obs;

  final ratingFilter = 'all'.obs;
  final searchQuery = ''.obs;
  final currentPage = 1.obs;
  final perPage = 15.obs;

  final isLoading = false.obs;
  final isSaving = false.obs;
  final deletingRatingId = RxnInt();

  final errorMessage = ''.obs;
  final formError = ''.obs;

  Future<void> fetchRatings({int? page, bool forceRefresh = false}) async {
    if (page != null) currentPage.value = page;
    if (ratings.isEmpty || forceRefresh || page != null) {
      isLoading.value = true;
    }
    errorMessage.value = '';

    final params = <String, String>{
      'page': currentPage.value.toString(),
      'per_page': perPage.value.toString(),
    };
    if (ratingFilter.value != 'all') {
      params['rating'] = ratingFilter.value;
    }
    final q = searchQuery.value.trim();
    if (q.isNotEmpty) {
      params['q'] = q;
    }

    final response = await ApiService.get(
      ApiConstants.adminRatings,
      queryParams: params,
    );
    isLoading.value = false;

    if (response.success && response.data is Map) {
      final map = Map<String, dynamic>.from(response.data as Map);
      final rawList = map['ratings'];
      ratings.value = rawList is List
          ? rawList
                .whereType<Map>()
                .map((e) => AdminRatingModel.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [];
      if (map['pagination'] is Map) {
        pagination.value = AdminPagination.fromJson(
          Map<String, dynamic>.from(map['pagination'] as Map),
        );
      }
      if (map['summary'] is Map) {
        summary.value = AdminRatingSummary.fromJson(
          Map<String, dynamic>.from(map['summary'] as Map),
        );
      }
    } else if (ratings.isEmpty || forceRefresh) {
      errorMessage.value =
          response.message ??
          'Daftar rating aplikasi belum dapat dimuat. Periksa koneksi lalu coba lagi.';
    }
  }

  Future<void> setRatingFilter(String value) async {
    if (ratingFilter.value == value) return;
    ratingFilter.value = value;
    await fetchRatings(page: 1, forceRefresh: true);
  }

  Future<void> setSearchQuery(String value) async {
    searchQuery.value = value.trim();
    await fetchRatings(page: 1, forceRefresh: true);
  }

  Future<bool> saveRating({required int userId, required int rating}) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    formError.value = '';

    final response = await ApiService.post(
      ApiConstants.adminRatings,
      body: {'user_id': userId, 'rating': rating},
    );
    isSaving.value = false;

    if (response.success) {
      await fetchRatings(forceRefresh: true);
      return true;
    }

    formError.value = response.message ?? 'Rating pengguna gagal disimpan.';
    return false;
  }

  Future<bool> updateRating({
    required int ratingId,
    required int rating,
  }) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    formError.value = '';

    final response = await ApiService.patch(
      ApiConstants.adminRatingItem(ratingId),
      body: {'rating': rating},
    );
    isSaving.value = false;

    if (response.success) {
      await fetchRatings(forceRefresh: true);
      return true;
    }

    formError.value = response.message ?? 'Nilai rating gagal diperbarui.';
    return false;
  }

  Future<bool> deleteRating(AdminRatingModel item) async {
    if (deletingRatingId.value != null) return false;
    deletingRatingId.value = item.id;

    final response = await ApiService.delete(
      ApiConstants.adminRatingItem(item.id),
    );
    deletingRatingId.value = null;

    if (response.success) {
      ratings.removeWhere((r) => r.id == item.id);
      await fetchRatings(forceRefresh: true);
      showAdminSnackbar(
        title: 'Rating Dihapus',
        message: 'Data rating berhasil dihapus.',
        backgroundColor: AppTheme.success,
      );
      return true;
    }

    showAdminSnackbar(
      title: 'Gagal Menghapus',
      message: response.message ?? 'Data rating gagal dihapus.',
      backgroundColor: AppTheme.error,
    );
    return false;
  }
}
