import 'package:get/get.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/admin_poster_model.dart';
import '../services/admin_file_helper.dart';
import '../widgets/admin_ui_components.dart';

class AdminPostersController extends GetxController {
  final posters = <AdminPosterModel>[].obs;
  final selectedPoster = Rxn<AdminPosterModel>();

  final isLoading = false.obs;
  final isSaving = false.obs;
  final deletingPosterId = RxnInt();

  final errorMessage = ''.obs;
  final formError = ''.obs;

  Future<void> fetchPosters({bool forceRefresh = false}) async {
    if (posters.isEmpty || forceRefresh) {
      isLoading.value = true;
    }
    errorMessage.value = '';

    final response = await ApiService.get(ApiConstants.adminPosters);
    isLoading.value = false;

    if (response.success && response.data != null) {
      List? raw;
      if (response.data is List) {
        raw = response.data as List;
      } else if (response.data is Map) {
        final map = response.data as Map;
        if (map['posters'] is List) {
          raw = map['posters'] as List;
        } else if (map['data'] is List) {
          raw = map['data'] as List;
        }
      }
      posters.value = (raw ?? const [])
          .whereType<Map>()
          .map((e) => AdminPosterModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } else if (posters.isEmpty || forceRefresh) {
      errorMessage.value =
          response.message ??
          'Daftar poster belum dapat dimuat. Periksa koneksi lalu coba lagi.';
    }
  }

  Future<AdminPosterModel?> fetchPosterDetail(int posterId) async {
    final response = await ApiService.get(
      ApiConstants.adminPosterItem(posterId),
    );
    if (response.success && response.data is Map) {
      final map = Map<String, dynamic>.from(response.data as Map);
      final posterMap = map['poster'] is Map
          ? Map<String, dynamic>.from(map['poster'] as Map)
          : map;
      final parsed = AdminPosterModel.fromJson(posterMap);
      selectedPoster.value = parsed;
      return parsed;
    }
    return null;
  }

  Future<bool> savePoster({
    int? editingId,
    required String title,
    required String category,
    required String caption,
    String? shareText,
    PickedAdminFile? imageFile,
  }) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    formError.value = '';

    final trimmedShare = shareText?.trim();
    final fields = <String, String>{
      'title': title.trim(),
      'category': category.trim(),
      'caption': caption.trim(),
      if (trimmedShare != null && trimmedShare.isNotEmpty)
        'share_text': trimmedShare,
    };

    ApiResponse<dynamic> response;
    if (editingId == null) {
      if (imageFile != null) {
        response = await ApiService.multipart(
          ApiConstants.adminPosters,
          fields: fields,
          files: [
            MultipartFileData(
              field: 'image_file',
              bytes: imageFile.bytes,
              filename: imageFile.name,
            ),
          ],
        );
      } else {
        response = await ApiService.post(
          ApiConstants.adminPosters,
          body: fields,
        );
      }
    } else {
      if (imageFile != null) {
        response = await ApiService.multipart(
          ApiConstants.adminPosterItem(editingId),
          methodOverride: 'PATCH',
          fields: fields,
          files: [
            MultipartFileData(
              field: 'image_file',
              bytes: imageFile.bytes,
              filename: imageFile.name,
            ),
          ],
        );
      } else {
        response = await ApiService.patch(
          ApiConstants.adminPosterItem(editingId),
          body: fields,
        );
      }
    }

    isSaving.value = false;

    if (response.success) {
      await fetchPosters(forceRefresh: true);
      return true;
    }

    formError.value =
        response.message ?? 'Poster gagal disimpan. Periksa data lalu coba lagi.';
    return false;
  }

  Future<bool> deletePoster(AdminPosterModel poster) async {
    if (deletingPosterId.value != null) return false;
    deletingPosterId.value = poster.id;

    final response = await ApiService.delete(
      ApiConstants.adminPosterItem(poster.id),
    );
    deletingPosterId.value = null;

    if (response.success) {
      posters.removeWhere((p) => p.id == poster.id);
      showAdminSnackbar(
        title: 'Poster Dihapus',
        message: 'Poster "${poster.title}" berhasil dihapus.',
        backgroundColor: AppTheme.success,
      );
      return true;
    }

    showAdminSnackbar(
      title: 'Gagal Menghapus',
      message: response.message ?? 'Poster gagal dihapus.',
      backgroundColor: AppTheme.error,
    );
    return false;
  }
}
