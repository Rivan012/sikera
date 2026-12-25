import 'dart:convert';

import 'package:get/get.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/admin_module_model.dart';
import '../../../data/models/module_model.dart';
import '../services/admin_file_helper.dart';
import '../widgets/admin_ui_components.dart';

class AdminModulesController extends GetxController {
  final modules = <AdminModuleModel>[].obs;
  final selectedModule = Rxn<AdminModuleModel>();
  final totalTopics = 0.obs;
  final pdfTopicsCount = 0.obs;
  final nextModuleNumber = 1.obs;

  final isLoading = false.obs;
  final isLoadingDetail = false.obs;
  final isSaving = false.obs;
  final isDownloadingTemplate = false.obs;
  final isImporting = false.obs;
  final isReordering = false.obs;
  final isLoadingPreview = false.obs;
  final deletingModuleId = RxnInt();
  final deletingTopicId = RxnInt();

  final errorMessage = ''.obs;
  final detailError = ''.obs;
  final formError = ''.obs;
  final previewBannerSvg = ''.obs;

  // Topic Video state
  final topicVideo = Rxn<TopicVideoModel>();
  final isLoadingVideo = false.obs;
  final isSavingVideo = false.obs;
  final isDeletingVideo = false.obs;
  final videoError = ''.obs;

  static const List<String> bannerThemes = [
    'teal',
    'amber',
    'rose',
    'indigo',
    'emerald',
    'purple',
  ];

  Future<void> fetchModules({bool forceRefresh = false}) async {
    if (modules.isEmpty || forceRefresh) {
      isLoading.value = true;
    }
    errorMessage.value = '';

    final response = await ApiService.get(ApiConstants.adminModules);
    isLoading.value = false;

    if (response.success && response.data is Map) {
      final map = Map<String, dynamic>.from(response.data as Map);
      final rawModules = map['modules'];
      final parsed = rawModules is List
          ? rawModules
                .whereType<Map>()
                .map(
                  (e) =>
                      AdminModuleModel.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const <AdminModuleModel>[];
      parsed.sort((a, b) => a.moduleNumber.compareTo(b.moduleNumber));
      modules.value = parsed;

      totalTopics.value = map['total_topics'] is int
          ? map['total_topics'] as int
          : int.tryParse(map['total_topics']?.toString() ?? '') ??
                parsed.fold(0, (s, m) => s + m.topics.length);
      pdfTopicsCount.value = map['pdf_topics_count'] is int
          ? map['pdf_topics_count'] as int
          : int.tryParse(map['pdf_topics_count']?.toString() ?? '') ??
                parsed.fold(0, (s, m) => s + m.pdfTopicsCount);
      nextModuleNumber.value = map['next_module_number'] is int
          ? map['next_module_number'] as int
          : int.tryParse(map['next_module_number']?.toString() ?? '') ??
                (parsed.isEmpty ? 1 : parsed.last.moduleNumber + 1);

      if (selectedModule.value != null) {
        final refreshed = parsed.firstWhereOrNull(
          (m) => m.id == selectedModule.value!.id,
        );
        if (refreshed != null) {
          selectedModule.value = refreshed;
        }
      }
    } else if (modules.isEmpty || forceRefresh) {
      errorMessage.value =
          response.message ??
          'Daftar modul admin belum dapat dimuat. Periksa koneksi lalu coba lagi.';
    }
  }

  Future<AdminModuleModel?> fetchModuleDetail(int moduleId) async {
    isLoadingDetail.value = true;
    detailError.value = '';

    final response = await ApiService.get(
      ApiConstants.adminModuleItem(moduleId),
    );
    isLoadingDetail.value = false;

    if (response.success && response.data is Map) {
      final map = Map<String, dynamic>.from(response.data as Map);
      final modMap = map['module'] is Map
          ? Map<String, dynamic>.from(map['module'] as Map)
          : map;
      final parsed = AdminModuleModel.fromJson(modMap);
      selectedModule.value = parsed;
      final idx = modules.indexWhere((m) => m.id == parsed.id);
      if (idx >= 0) {
        modules[idx] = parsed;
      }
      return parsed;
    }

    detailError.value =
        response.message ?? 'Detail modul belum dapat dimuat.';
    return null;
  }

  Future<bool> createModule({
    required int moduleNumber,
    required String title,
    String? subtitle,
    required String description,
    required String estimatedTime,
    required String bannerMode,
    required String bannerTheme,
    String? bannerImageUrl,
    PickedAdminFile? bannerFile,
    required String topicCode,
    required String topicTitle,
    required PickedAdminFile pdfFile,
  }) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    formError.value = '';

    final fields = <String, String>{
      'module_number': moduleNumber.toString(),
      'title': title.trim(),
      if (subtitle != null && subtitle.trim().isNotEmpty)
        'subtitle': subtitle.trim(),
      'description': description.trim(),
      'estimated_time': estimatedTime.trim(),
      'banner_mode': bannerMode,
      'banner_theme': bannerTheme,
      if (bannerMode == 'url' &&
          bannerImageUrl != null &&
          bannerImageUrl.trim().isNotEmpty)
        'banner_image': bannerImageUrl.trim(),
      'topic_code': topicCode.trim(),
      'topic_title': topicTitle.trim(),
    };

    final files = <MultipartFileData>[
      MultipartFileData(
        field: 'pdf_file',
        bytes: pdfFile.bytes,
        filename: pdfFile.name,
      ),
      if (bannerMode == 'upload' && bannerFile != null)
        MultipartFileData(
          field: 'banner_file',
          bytes: bannerFile.bytes,
          filename: bannerFile.name,
        ),
    ];

    final response = await ApiService.multipart(
      ApiConstants.adminModules,
      fields: fields,
      files: files,
    );
    isSaving.value = false;

    if (response.success) {
      await fetchModules(forceRefresh: true);
      return true;
    }

    formError.value =
        response.message ?? 'Modul baru gagal dibuat. Periksa isian dan berkas PDF.';
    return false;
  }

  Future<bool> deleteModule(AdminModuleModel module) async {
    if (deletingModuleId.value != null) return false;
    deletingModuleId.value = module.id;

    final response = await ApiService.delete(
      ApiConstants.adminModuleItem(module.id),
    );
    deletingModuleId.value = null;

    if (response.success) {
      modules.removeWhere((m) => m.id == module.id);
      if (selectedModule.value?.id == module.id) {
        selectedModule.value = null;
      }
      await fetchModules(forceRefresh: true);
      showAdminSnackbar(
        title: 'Modul Dihapus',
        message:
            'Modul ${module.moduleNumber} beserta seluruh subbabnya telah dihapus.',
        backgroundColor: AppTheme.success,
      );
      return true;
    }

    showAdminSnackbar(
      title: 'Gagal Menghapus',
      message: response.message ?? 'Modul gagal dihapus.',
      backgroundColor: AppTheme.error,
    );
    return false;
  }

  Future<void> downloadModuleTemplate() async {
    if (isDownloadingTemplate.value) return;
    isDownloadingTemplate.value = true;

    final response = await ApiService.getBytes(
      ApiConstants.adminModulesTemplate,
      accept:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
    isDownloadingTemplate.value = false;

    if (!response.success || response.bytes == null) {
      showAdminSnackbar(
        title: 'Gagal Mengunduh',
        message: response.message ?? 'Template Excel modul gagal diunduh.',
        backgroundColor: AppTheme.error,
      );
      return;
    }

    final saved = await AdminFileHelper.saveExcel(
      fileName: response.filename ?? 'Format_Modul_Edukasi_SIKERA.xlsx',
      bytes: response.bytes!,
    );
    if (saved.canceled) return;

    showAdminSnackbar(
      title: saved.success ? 'Template Disimpan' : 'Gagal Menyimpan',
      message: saved.success
          ? 'Berkas disimpan: ${saved.location ?? 'Format_Modul_Edukasi_SIKERA.xlsx'}'
          : (saved.error ?? 'Template tidak dapat disimpan.'),
      backgroundColor: saved.success ? AppTheme.success : AppTheme.error,
    );
  }

  Future<AdminImportResult?> importModulesExcel({
    required PickedAdminFile file,
    required bool overwrite,
  }) async {
    if (isImporting.value) return null;
    isImporting.value = true;
    formError.value = '';

    final response = await ApiService.multipart(
      ApiConstants.adminModulesImport,
      fields: {'overwrite': overwrite ? '1' : '0'},
      files: [
        MultipartFileData(
          field: 'excel_file',
          bytes: file.bytes,
          filename: file.name,
        ),
      ],
    );
    isImporting.value = false;

    if (response.success) {
      await fetchModules(forceRefresh: true);
      final stats = response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : const <String, dynamic>{};
      return AdminImportResult(
        message: response.message ?? 'Impor modul Excel berhasil diproses.',
        stats: stats,
      );
    }

    formError.value =
        response.message ?? 'Berkas Excel modul gagal diimpor. Periksa format workbook.';
    return null;
  }

  Future<void> loadPreviewBanner({
    required int number,
    required String title,
    String? subtitle,
    required String theme,
  }) async {
    isLoadingPreview.value = true;
    final response = await ApiService.getBytes(
      ApiConstants.adminModulesPreviewBanner,
      queryParams: {
        'number': number.toString(),
        'title': title.trim().isEmpty ? 'Modul $number' : title.trim(),
        if (subtitle != null && subtitle.trim().isNotEmpty)
          'subtitle': subtitle.trim(),
        'theme': theme,
      },
      accept: 'image/svg+xml',
    );
    isLoadingPreview.value = false;

    if (response.success && response.bytes != null && response.bytes!.isNotEmpty) {
      previewBannerSvg.value = utf8.decode(
        response.bytes!,
        allowMalformed: true,
      );
    }
  }

  Future<bool> updateModuleBanner({
    required int moduleId,
    required String bannerMode,
    required String bannerTheme,
    String? bannerImageUrl,
    PickedAdminFile? bannerFile,
  }) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    formError.value = '';

    ApiResponse<dynamic> response;
    if (bannerMode == 'upload' && bannerFile != null) {
      response = await ApiService.multipart(
        ApiConstants.adminModuleBanner(moduleId),
        fields: {
          'banner_mode': 'upload',
          'banner_theme': bannerTheme,
        },
        files: [
          MultipartFileData(
            field: 'banner_file',
            bytes: bannerFile.bytes,
            filename: bannerFile.name,
          ),
        ],
      );
    } else {
      response = await ApiService.post(
        ApiConstants.adminModuleBanner(moduleId),
        body: {
          'banner_mode': bannerMode,
          'banner_theme': bannerTheme,
          if (bannerMode == 'url' &&
              bannerImageUrl != null &&
              bannerImageUrl.trim().isNotEmpty)
            'banner_image': bannerImageUrl.trim(),
        },
      );
    }
    isSaving.value = false;

    if (response.success) {
      await fetchModuleDetail(moduleId);
      return true;
    }

    formError.value = response.message ?? 'Banner modul gagal diperbarui.';
    return false;
  }

  Future<bool> addTopic({
    required int moduleId,
    required String topicCode,
    required String title,
    required PickedAdminFile pdfFile,
  }) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    formError.value = '';

    final response = await ApiService.multipart(
      ApiConstants.adminModuleTopics(moduleId),
      fields: {
        'topic_code': topicCode.trim(),
        'title': title.trim(),
      },
      files: [
        MultipartFileData(
          field: 'pdf_file',
          bytes: pdfFile.bytes,
          filename: pdfFile.name,
        ),
      ],
    );
    isSaving.value = false;

    if (response.success) {
      await fetchModuleDetail(moduleId);
      return true;
    }

    formError.value =
        response.message ?? 'Subbab PDF gagal ditambahkan. Periksa berkas PDF.';
    return false;
  }

  Future<bool> updateTopic({
    required int moduleId,
    required int topicId,
    required String topicCode,
    required String title,
    PickedAdminFile? replacementPdf,
  }) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    formError.value = '';

    ApiResponse<dynamic> response;
    if (replacementPdf != null) {
      // PHP requires POST + _method=PATCH for multipart file replacement.
      response = await ApiService.multipart(
        ApiConstants.adminModuleTopicItem(moduleId, topicId),
        methodOverride: 'PATCH',
        fields: {
          'topic_code': topicCode.trim(),
          'title': title.trim(),
        },
        files: [
          MultipartFileData(
            field: 'pdf_file',
            bytes: replacementPdf.bytes,
            filename: replacementPdf.name,
          ),
        ],
      );
    } else {
      response = await ApiService.patch(
        ApiConstants.adminModuleTopicItem(moduleId, topicId),
        body: {
          'topic_code': topicCode.trim(),
          'title': title.trim(),
        },
      );
    }
    isSaving.value = false;

    if (response.success) {
      await fetchModuleDetail(moduleId);
      return true;
    }

    formError.value = response.message ?? 'Subbab gagal diperbarui.';
    return false;
  }

  Future<bool> deleteTopic({
    required int moduleId,
    required AdminTopicModel topic,
  }) async {
    if (deletingTopicId.value != null) return false;
    deletingTopicId.value = topic.id;

    final response = await ApiService.delete(
      ApiConstants.adminModuleTopicItem(moduleId, topic.id),
    );
    deletingTopicId.value = null;

    if (response.success) {
      await fetchModuleDetail(moduleId);
      showAdminSnackbar(
        title: 'Subbab Dihapus',
        message: 'Subbab ${topic.topicCode} berhasil dihapus.',
        backgroundColor: AppTheme.success,
      );
      return true;
    }

    showAdminSnackbar(
      title: 'Gagal Menghapus',
      message: response.message ?? 'Subbab gagal dihapus.',
      backgroundColor: AppTheme.error,
    );
    return false;
  }

  Future<bool> reorderTopics({
    required int moduleId,
    required List<int> orderedTopicIds,
  }) async {
    if (isReordering.value || orderedTopicIds.isEmpty) return false;
    isReordering.value = true;

    final response = await ApiService.put(
      ApiConstants.adminTopicsReorder(moduleId),
      body: {'topic_ids': orderedTopicIds},
    );
    isReordering.value = false;

    if (response.success) {
      await fetchModuleDetail(moduleId);
      return true;
    }

    showAdminSnackbar(
      title: 'Gagal Mengurutkan',
      message: response.message ?? 'Urutan subbab belum tersimpan.',
      backgroundColor: AppTheme.error,
    );
    return false;
  }

  Future<TopicVideoModel?> fetchTopicVideo(int moduleId, int topicId) async {
    isLoadingVideo.value = true;
    videoError.value = '';
    topicVideo.value = null;

    final response = await ApiService.get(
      ApiConstants.adminTopicVideo(moduleId, topicId),
    );
    isLoadingVideo.value = false;

    if (response.success) {
      topicVideo.value = TopicVideoModel.maybeFromJson(response.data);
      return topicVideo.value;
    }
    if (response.statusCode == 404) {
      topicVideo.value = null;
      return null;
    }
    videoError.value =
        response.message ?? 'Konfigurasi video subbab gagal dimuat.';
    return null;
  }

  Future<bool> saveTopicVideo({
    required int moduleId,
    required int topicId,
    required TopicQuizPosition position,
    required String youtubeVideoId,
    String? description,
  }) async {
    if (isSavingVideo.value) return false;
    isSavingVideo.value = true;
    videoError.value = '';

    final trimmedDesc = description?.trim();
    final response = await ApiService.put(
      ApiConstants.adminTopicVideo(moduleId, topicId),
      body: {
        'position': position.apiValue,
        'youtube_video_id': youtubeVideoId.trim(),
        if (trimmedDesc != null && trimmedDesc.isNotEmpty)
          'description': trimmedDesc,
      },
    );
    isSavingVideo.value = false;

    if (response.success) {
      topicVideo.value = TopicVideoModel.maybeFromJson(response.data);
      await fetchModuleDetail(moduleId);
      return true;
    }

    videoError.value =
        response.message ?? 'Video YouTube subbab gagal disimpan.';
    return false;
  }

  Future<bool> deleteTopicVideo({
    required int moduleId,
    required int topicId,
  }) async {
    if (isDeletingVideo.value) return false;
    isDeletingVideo.value = true;
    videoError.value = '';

    final response = await ApiService.delete(
      ApiConstants.adminTopicVideo(moduleId, topicId),
    );
    isDeletingVideo.value = false;

    if (response.success) {
      topicVideo.value = null;
      await fetchModuleDetail(moduleId);
      showAdminSnackbar(
        title: 'Video Dihapus',
        message: 'Video pendamping berhasil dihapus dari subbab ini.',
        backgroundColor: AppTheme.success,
      );
      return true;
    }

    videoError.value = response.message ?? 'Video pendamping gagal dihapus.';
    return false;
  }
}
