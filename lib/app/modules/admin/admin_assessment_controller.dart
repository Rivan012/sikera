import 'package:get/get.dart';

import '../../core/constants/api_constants.dart';
import '../../core/services/api_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/admin_assessment_model.dart';
import '../../data/models/admin_module_model.dart';
import '../../data/models/dashboard_model.dart';
import '../../data/models/module_model.dart';
import 'services/admin_file_helper.dart';
import 'widgets/admin_ui_components.dart';

class AdminAssessmentController extends GetxController {
  // Modules for Topic Quiz selection
  final modules = <DashboardModuleModel>[].obs;
  final isLoadingModules = false.obs;
  final modulesError = ''.obs;
  final selectedModuleId = RxnInt();

  // Pre-Test questions (general bank)
  final pretestQuestions = <AdminQuestionModel>[].obs;
  final isLoadingPretests = false.obs;
  final pretestError = ''.obs;

  // Post-Test questions (general bank)
  final posttestQuestions = <AdminQuestionModel>[].obs;
  final isLoadingPosttests = false.obs;
  final posttestError = ''.obs;
  final posttestDelayDays = GlobalPosttestStatus.requiredDelayDays.obs;
  final posttestDelayDuration = const Duration(
    days: GlobalPosttestStatus.requiredDelayDays,
  ).obs;

  // Mutation, template, and import states
  final isSaving = false.obs;
  final isDownloadingTemplate = false.obs;
  final isImportingExcel = false.obs;
  final formErrorMessage = ''.obs;
  final deletingQuestionId = RxnInt();

  // Topic Quiz management (per module + topic)
  final selectedQuizModuleId = RxnInt();
  final topicQuizTopics = <TopicModel>[].obs;
  final isLoadingQuizTopics = false.obs;
  final quizTopicsError = ''.obs;
  final selectedQuizTopicId = RxnInt();
  final adminTopicQuiz = Rxn<TopicQuizModel>();
  final isLoadingTopicQuiz = false.obs;
  final topicQuizError = ''.obs;
  final isSavingTopicQuiz = false.obs;
  final isDeletingTopicQuiz = false.obs;
  final topicQuizFormError = ''.obs;

  DashboardModuleModel? get selectedQuizModule {
    final id = selectedQuizModuleId.value;
    if (id == null) return modules.firstOrNull;
    return modules.firstWhereOrNull((m) => m.id == id) ?? modules.firstOrNull;
  }

  TopicModel? get selectedQuizTopic {
    final id = selectedQuizTopicId.value;
    if (id == null) return topicQuizTopics.firstOrNull;
    return topicQuizTopics.firstWhereOrNull((t) => t.id == id) ??
        topicQuizTopics.firstOrNull;
  }

  DashboardModuleModel? get selectedModule {
    final id = selectedModuleId.value;
    if (id == null) return modules.firstOrNull;
    return modules.firstWhereOrNull((m) => m.id == id) ?? modules.firstOrNull;
  }

  Future<void> loadPretestTab({bool forceRefresh = false}) async {
    await fetchPretestQuestions(forceRefresh: forceRefresh);
  }

  Future<void> fetchModules({bool forceRefresh = false}) async {
    if (modules.isNotEmpty && !forceRefresh) return;
    if (modules.isEmpty || forceRefresh) {
      isLoadingModules.value = true;
    }
    modulesError.value = '';

    var response = await ApiService.get(ApiConstants.adminModules);
    if (!response.success && response.statusCode == 404) {
      response = await ApiService.get(ApiConstants.modules);
    }

    isLoadingModules.value = false;

    if (response.success && response.data != null) {
      final rawList = _extractList(
        response.data,
        preferredKeys: ['modules', 'data'],
      );
      if (rawList != null) {
        modules.value = rawList
            .whereType<Map>()
            .map((e) => DashboardModuleModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (modules.isNotEmpty &&
            (selectedModuleId.value == null ||
                !modules.any((m) => m.id == selectedModuleId.value))) {
          selectedModuleId.value = modules.first.id;
        }
      }
    } else {
      if (modules.isEmpty) {
        modulesError.value =
            response.message ?? 'Gagal memuat daftar modul.';
      }
    }
  }

  Future<void> selectModule(int moduleId) async {
    selectedModuleId.value = moduleId;
    await fetchPretestQuestions(forceRefresh: true);
  }

  Future<void> fetchPretestQuestions({
    int? moduleId,
    bool forceRefresh = false,
  }) async {
    if (pretestQuestions.isNotEmpty && !forceRefresh) {
      return;
    }
    isLoadingPretests.value = true;
    pretestError.value = '';

    var response = await ApiService.get(ApiConstants.adminPretests);
    if (!response.success && response.statusCode == 404) {
      response = await ApiService.get(ApiConstants.adminPretestsLegacy);
    }

    isLoadingPretests.value = false;

    if (response.success && response.data != null) {
      final rawList = _extractList(
        response.data,
        preferredKeys: ['questions', 'pretest_questions', 'pretests', 'data'],
      );
      pretestQuestions.value = (rawList ?? const [])
          .whereType<Map>()
          .map(
            (item) => AdminQuestionModel.fromJson(
              Map<String, dynamic>.from(item),
              defaultKind: AssessmentKind.pretest,
            ),
          )
          .toList();
    } else {
      pretestQuestions.clear();
      pretestError.value =
          response.message ?? 'Gagal memuat daftar soal Pre-Test awal.';
    }
  }

  Future<void> fetchPosttestQuestions({bool forceRefresh = false}) async {
    if (posttestQuestions.isEmpty || forceRefresh) {
      isLoadingPosttests.value = true;
    }
    posttestError.value = '';

    var response = await ApiService.get(ApiConstants.adminPosttests);
    if (!response.success && response.statusCode == 404) {
      response = await ApiService.get(ApiConstants.adminPosttestsLegacy);
    }

    isLoadingPosttests.value = false;

    if (response.success && response.data != null) {
      if (response.data is Map) {
        final map = Map<String, dynamic>.from(response.data as Map);
        final parsedDuration = GlobalPosttestStatus.parseDelayDuration(map);
        if (parsedDuration != null) {
          posttestDelayDuration.value = parsedDuration;
          posttestDelayDays.value = parsedDuration.inDays;
        }
      }

      final rawList = _extractList(
        response.data,
        preferredKeys: [
          'questions',
          'posttest_questions',
          'posttests',
          'data',
        ],
      );
      posttestQuestions.value = (rawList ?? const [])
          .whereType<Map>()
          .map(
            (item) => AdminQuestionModel.fromJson(
              Map<String, dynamic>.from(item),
              defaultKind: AssessmentKind.posttest,
            ),
          )
          .toList();
    } else {
      posttestQuestions.clear();
      posttestError.value =
          response.message ?? 'Gagal memuat daftar soal Post-Test.';
    }
  }

  Future<bool> saveQuestion({
    required AssessmentKind kind,
    int? moduleId,
    int? editingId,
    String answerFormat = 'multiple_choice',
    required String questionText,
    required List<QuestionOption> options,
    required String correctAnswer,
    String? explanation,
  }) async {
    if (isSaving.value) return false;

    isSaving.value = true;
    formErrorMessage.value = '';

    final model = AdminQuestionModel(
      id: editingId ?? 0,
      kind: kind,
      answerFormat: answerFormat,
      questionText: questionText.trim(),
      options: options,
      correctAnswer: correctAnswer.trim().toUpperCase(),
      explanation: explanation?.trim(),
    );

    final payload = model.toPayload();
    ApiResponse<dynamic> response;

    if (kind == AssessmentKind.pretest) {
      if (editingId == null) {
        response = await ApiService.post(
          ApiConstants.adminPretests,
          body: payload,
        );
        if (!response.success && response.statusCode == 404) {
          response = await ApiService.post(
            ApiConstants.adminPretestsLegacy,
            body: payload,
          );
        }
      } else {
        response = await ApiService.put(
          ApiConstants.adminPretestItem(editingId),
          body: payload,
        );
        if (!response.success && response.statusCode == 404) {
          response = await ApiService.put(
            ApiConstants.adminPretestItemLegacy(editingId),
            body: payload,
          );
        }
      }
    } else {
      if (editingId == null) {
        response = await ApiService.post(
          ApiConstants.adminPosttests,
          body: payload,
        );
        if (!response.success && response.statusCode == 404) {
          response = await ApiService.post(
            ApiConstants.adminPosttestsLegacy,
            body: payload,
          );
        }
      } else {
        response = await ApiService.put(
          ApiConstants.adminPosttestItem(editingId),
          body: payload,
        );
        if (!response.success && response.statusCode == 404) {
          response = await ApiService.put(
            ApiConstants.adminPosttestItemLegacy(editingId),
            body: payload,
          );
        }
      }
    }

    isSaving.value = false;

    if (response.success) {
      if (kind == AssessmentKind.pretest) {
        await fetchPretestQuestions(forceRefresh: true);
      } else {
        await fetchPosttestQuestions(forceRefresh: true);
      }
      return true;
    }

    formErrorMessage.value =
        response.message ??
        'Gagal menyimpan soal. Periksa koneksi lalu coba lagi.';
    return false;
  }

  Future<bool> deleteQuestion(AdminQuestionModel question) async {
    if (deletingQuestionId.value != null) return false;
    deletingQuestionId.value = question.id;

    ApiResponse<dynamic> response;
    if (question.kind == AssessmentKind.pretest) {
      response = await ApiService.delete(
        ApiConstants.adminPretestItem(question.id),
      );
      if (!response.success && response.statusCode == 404) {
        response = await ApiService.delete(
          ApiConstants.adminPretestItemLegacy(question.id),
        );
      }
    } else {
      response = await ApiService.delete(
        ApiConstants.adminPosttestItem(question.id),
      );
      if (!response.success && response.statusCode == 404) {
        response = await ApiService.delete(
          ApiConstants.adminPosttestItemLegacy(question.id),
        );
      }
    }

    deletingQuestionId.value = null;

    if (response.success) {
      if (question.kind == AssessmentKind.pretest) {
        pretestQuestions.removeWhere((q) => q.id == question.id);
      } else {
        posttestQuestions.removeWhere((q) => q.id == question.id);
      }
      showAdminSnackbar(
        title: 'Soal Dihapus',
        message: question.kind == AssessmentKind.pretest
            ? 'Soal Pre-Test berhasil dihapus.'
            : 'Soal Post-Test berhasil dihapus.',
        backgroundColor: AppTheme.success,
      );
      return true;
    }

    showAdminSnackbar(
      title: 'Gagal Menghapus',
      message: response.message ?? 'Soal gagal dihapus. Silakan coba lagi.',
      backgroundColor: AppTheme.error,
    );
    return false;
  }

  Future<void> downloadQuestionTemplate(AssessmentKind kind) async {
    if (isDownloadingTemplate.value) return;
    isDownloadingTemplate.value = true;

    final endpoint = kind == AssessmentKind.pretest
        ? ApiConstants.adminPretestTemplate
        : ApiConstants.adminPosttestTemplate;
    final defaultName = kind == AssessmentKind.pretest
        ? 'Template_Soal_PreTest_SIKERA.xlsx'
        : 'Template_Soal_PostTest_SIKERA.xlsx';

    final response = await ApiService.getBytes(
      endpoint,
      accept:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
    isDownloadingTemplate.value = false;

    if (!response.success || response.bytes == null) {
      showAdminSnackbar(
        title: 'Gagal Mengunduh',
        message: response.message ?? 'Template Excel soal gagal diunduh.',
        backgroundColor: AppTheme.error,
      );
      return;
    }

    final saved = await AdminFileHelper.saveExcel(
      fileName: response.filename ?? defaultName,
      bytes: response.bytes!,
    );
    if (saved.canceled) return;

    showAdminSnackbar(
      title: saved.success ? 'Template Disimpan' : 'Gagal Menyimpan',
      message: saved.success
          ? 'Berkas disimpan: ${saved.location ?? defaultName}'
          : (saved.error ?? 'Template tidak dapat disimpan.'),
      backgroundColor: saved.success ? AppTheme.success : AppTheme.error,
    );
  }

  Future<AdminImportResult?> importQuestionsExcel(
    AssessmentKind kind, {
    required PickedAdminFile file,
    required bool overwrite,
  }) async {
    if (isImportingExcel.value) return null;
    isImportingExcel.value = true;
    formErrorMessage.value = '';

    final endpoint = kind == AssessmentKind.pretest
        ? ApiConstants.adminPretestImport
        : ApiConstants.adminPosttestImport;

    final response = await ApiService.multipart(
      endpoint,
      fields: {'overwrite': overwrite ? '1' : '0'},
      files: [
        MultipartFileData(
          field: 'excel_file',
          bytes: file.bytes,
          filename: file.name,
        ),
      ],
    );
    isImportingExcel.value = false;

    if (response.success) {
      if (kind == AssessmentKind.pretest) {
        await fetchPretestQuestions(forceRefresh: true);
      } else {
        await fetchPosttestQuestions(forceRefresh: true);
      }
      final stats = response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : const <String, dynamic>{};
      return AdminImportResult(
        message: response.message ?? 'Impor soal Excel berhasil.',
        stats: stats,
      );
    }

    formErrorMessage.value =
        response.message ?? 'Berkas Excel soal gagal diimpor.';
    return null;
  }

  List<dynamic>? _extractList(
    dynamic data, {
    required List<String> preferredKeys,
  }) {
    if (data is List) return data;
    if (data is Map) {
      for (final key in preferredKeys) {
        if (data[key] is List) {
          return data[key] as List;
        }
      }
    }
    return null;
  }

  Future<void> loadTopicQuizTab({bool forceRefresh = false}) async {
    await fetchModules(forceRefresh: forceRefresh);
    final activeModuleId = selectedQuizModule?.id;
    if (activeModuleId != null) {
      selectedQuizModuleId.value = activeModuleId;
      await selectQuizModule(activeModuleId, forceRefresh: forceRefresh);
    }
  }

  Future<void> selectQuizModule(
    int moduleId, {
    bool forceRefresh = false,
  }) async {
    selectedQuizModuleId.value = moduleId;
    isLoadingQuizTopics.value = true;
    quizTopicsError.value = '';
    if (forceRefresh) {
      topicQuizTopics.clear();
      adminTopicQuiz.value = null;
    }

    var response = await ApiService.get(ApiConstants.adminModuleItem(moduleId));
    if (!response.success && response.statusCode == 404) {
      response = await ApiService.get(ApiConstants.moduleDetail(moduleId));
    }
    isLoadingQuizTopics.value = false;

    if (response.success && response.data is Map) {
      final map = Map<String, dynamic>.from(response.data as Map);
      final source = map['module'] is Map
          ? Map<String, dynamic>.from(map['module'] as Map)
          : map;
      final detail = ModuleDetailModel.fromJson(source);
      topicQuizTopics.value = detail.topics;
      if (detail.topics.isEmpty) {
        selectedQuizTopicId.value = null;
        adminTopicQuiz.value = null;
        topicQuizError.value = '';
        return;
      }
      final currentTopicId = selectedQuizTopicId.value;
      final resolvedTopicId =
          currentTopicId != null &&
              detail.topics.any((topic) => topic.id == currentTopicId)
          ? currentTopicId
          : detail.topics.first.id;
      selectedQuizTopicId.value = resolvedTopicId;
      await fetchAdminTopicQuiz(moduleId, resolvedTopicId);
    } else {
      topicQuizTopics.clear();
      selectedQuizTopicId.value = null;
      adminTopicQuiz.value = null;
      quizTopicsError.value =
          response.message ?? 'Gagal memuat daftar submateri modul.';
    }
  }

  Future<void> selectQuizTopic(int topicId) async {
    selectedQuizTopicId.value = topicId;
    final moduleId = selectedQuizModuleId.value;
    if (moduleId != null) {
      await fetchAdminTopicQuiz(moduleId, topicId);
    }
  }

  Future<void> fetchAdminTopicQuiz(int moduleId, int topicId) async {
    isLoadingTopicQuiz.value = true;
    topicQuizError.value = '';

    final response = await ApiService.get(
      ApiConstants.adminTopicQuiz(moduleId, topicId),
    );
    isLoadingTopicQuiz.value = false;

    if (response.success) {
      adminTopicQuiz.value = TopicQuizModel.maybeFromResponse(response.data);
    } else if (response.statusCode == 404) {
      adminTopicQuiz.value = null;
    } else {
      adminTopicQuiz.value = null;
      topicQuizError.value =
          response.message ?? 'Gagal memuat data Kuis Materi.';
    }
  }

  Future<bool> saveAdminTopicQuiz({
    required int moduleId,
    required int topicId,
    required TopicQuizPosition position,
    required List<TopicQuizQuestionModel> questions,
  }) async {
    if (isSavingTopicQuiz.value) return false;
    if (questions.isEmpty) {
      topicQuizFormError.value = 'Tambahkan minimal satu pertanyaan kuis.';
      return false;
    }

    isSavingTopicQuiz.value = true;
    topicQuizFormError.value = '';

    final payload = TopicQuizModel(
      id: adminTopicQuiz.value?.id ?? 0,
      position: position,
      totalQuestions: questions.length,
      questions: questions,
    ).toAdminPayload();

    final response = await ApiService.put(
      ApiConstants.adminTopicQuiz(moduleId, topicId),
      body: payload,
    );

    isSavingTopicQuiz.value = false;

    if (response.success) {
      final parsed = TopicQuizModel.maybeFromResponse(response.data);
      if (parsed != null) {
        adminTopicQuiz.value = parsed;
      } else {
        await fetchAdminTopicQuiz(moduleId, topicId);
      }
      return true;
    }

    topicQuizFormError.value =
        response.message ?? 'Gagal menyimpan Kuis Materi. Silakan coba lagi.';
    return false;
  }

  Future<bool> deleteAdminTopicQuiz({
    required int moduleId,
    required int topicId,
  }) async {
    if (isDeletingTopicQuiz.value) return false;
    isDeletingTopicQuiz.value = true;

    final response = await ApiService.delete(
      ApiConstants.adminTopicQuiz(moduleId, topicId),
    );

    isDeletingTopicQuiz.value = false;

    if (response.success) {
      adminTopicQuiz.value = null;
      showAdminSnackbar(
        title: 'Kuis Dihapus',
        message: 'Kuis materi berhasil dihapus dari submateri ini.',
        backgroundColor: AppTheme.success,
      );
      return true;
    }

    showAdminSnackbar(
      title: 'Gagal Menghapus',
      message:
          response.message ?? 'Kuis materi gagal dihapus. Silakan coba lagi.',
      backgroundColor: AppTheme.error,
    );
    return false;
  }
}
