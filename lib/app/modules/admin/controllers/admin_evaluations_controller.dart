import 'package:get/get.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/admin_evaluation_model.dart';
import '../services/admin_file_helper.dart';
import '../widgets/admin_ui_components.dart';

class AdminEvaluationsController extends GetxController {
  final evaluations = <AdminEvaluationItem>[].obs;
  final pagination = const AdminPagination().obs;
  final summary = const AdminEvaluationSummary().obs;
  final detail = Rxn<AdminEvaluationDetail>();

  final typeFilter = 'all'.obs;
  final moduleFilter = 'all'.obs;
  final searchQuery = ''.obs;
  final perPage = 15.obs;
  final currentPage = 1.obs;

  final isLoading = false.obs;
  final isLoadingDetail = false.obs;
  final isExporting = false.obs;

  final errorMessage = ''.obs;
  final detailError = ''.obs;

  Future<void> fetchEvaluations({int? page, bool forceRefresh = false}) async {
    if (page != null) {
      currentPage.value = page;
    }
    if (evaluations.isEmpty || forceRefresh || page != null) {
      isLoading.value = true;
    }
    errorMessage.value = '';

    final params = <String, String>{
      'page': currentPage.value.toString(),
      'per_page': perPage.value.toString(),
    };
    if (typeFilter.value != 'all') {
      params['type'] = typeFilter.value;
    }
    if (moduleFilter.value != 'all') {
      params['module'] = moduleFilter.value;
    }
    final q = searchQuery.value.trim();
    if (q.isNotEmpty) {
      params['q'] = q;
    }

    final response = await ApiService.get(
      ApiConstants.adminEvaluations,
      queryParams: params,
    );
    isLoading.value = false;

    if (response.success && response.data is Map) {
      final map = Map<String, dynamic>.from(response.data as Map);
      final rawList = map['evaluations'];
      evaluations.value = rawList is List
          ? rawList
                .whereType<Map>()
                .map(
                  (e) =>
                      AdminEvaluationItem.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const [];
      if (map['pagination'] is Map) {
        pagination.value = AdminPagination.fromJson(
          Map<String, dynamic>.from(map['pagination'] as Map),
        );
      }
      if (map['summary'] is Map) {
        summary.value = AdminEvaluationSummary.fromJson(
          Map<String, dynamic>.from(map['summary'] as Map),
        );
      }
    } else if (evaluations.isEmpty || forceRefresh) {
      errorMessage.value =
          response.message ??
          'Data evaluasi belum dapat dimuat. Periksa koneksi lalu coba lagi.';
    }
  }

  Future<void> setTypeFilter(String type) async {
    if (typeFilter.value == type) return;
    typeFilter.value = type;
    await fetchEvaluations(page: 1, forceRefresh: true);
  }

  Future<void> setModuleFilter(String module) async {
    if (moduleFilter.value == module) return;
    moduleFilter.value = module;
    await fetchEvaluations(page: 1, forceRefresh: true);
  }

  Future<void> setSearchQuery(String query) async {
    searchQuery.value = query.trim();
    await fetchEvaluations(page: 1, forceRefresh: true);
  }

  Future<void> fetchEvaluationDetail(int evaluationId) async {
    isLoadingDetail.value = true;
    detailError.value = '';
    detail.value = null;

    final response = await ApiService.get(
      ApiConstants.adminEvaluationDetail(evaluationId),
    );
    isLoadingDetail.value = false;

    if (response.success && response.data is Map) {
      detail.value = AdminEvaluationDetail.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } else {
      detailError.value =
          response.message ?? 'Detail lembar jawaban evaluasi tidak dapat dimuat.';
    }
  }

  Future<void> exportPostTestExcel() async {
    if (isExporting.value) return;
    isExporting.value = true;

    final params = <String, String>{};
    if (moduleFilter.value != 'all') {
      params['module'] = moduleFilter.value;
    }
    final q = searchQuery.value.trim();
    if (q.isNotEmpty) {
      params['q'] = q;
    }

    final response = await ApiService.getBytes(
      ApiConstants.adminEvaluationsExport,
      queryParams: params.isEmpty ? null : params,
      accept:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
    isExporting.value = false;

    if (!response.success || response.bytes == null) {
      showAdminSnackbar(
        title: 'Ekspor Gagal',
        message: response.message ?? 'Data Post-Test gagal diekspor ke Excel.',
        backgroundColor: AppTheme.error,
      );
      return;
    }

    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
    final fallbackName = 'Data_Post_Test_SIKERA_$stamp.xlsx';

    final saved = await AdminFileHelper.saveExcel(
      fileName: response.filename ?? fallbackName,
      bytes: response.bytes!,
    );
    if (saved.canceled) return;

    showAdminSnackbar(
      title: saved.success ? 'Ekspor Berhasil' : 'Gagal Menyimpan',
      message: saved.success
          ? 'Berkas Excel disimpan: ${saved.location ?? fallbackName}'
          : (saved.error ?? 'Berkas Excel gagal disimpan.'),
      backgroundColor: saved.success ? AppTheme.success : AppTheme.error,
    );
  }
}
