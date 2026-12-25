import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sikera/app/core/constants/api_constants.dart';
import 'package:sikera/app/core/services/api_service.dart';
import 'package:sikera/app/core/theme/app_theme.dart';
import 'package:sikera/app/data/models/admin_assessment_model.dart';
import 'package:sikera/app/data/models/admin_dashboard_model.dart';
import 'package:sikera/app/data/models/admin_evaluation_model.dart';
import 'package:sikera/app/data/models/admin_hotline_model.dart';
import 'package:sikera/app/data/models/admin_module_model.dart';
import 'package:sikera/app/data/models/admin_poster_model.dart';
import 'package:sikera/app/data/models/admin_rating_model.dart';
import 'package:sikera/app/data/models/admin_sheets_model.dart';
import 'package:sikera/app/data/models/admin_user_model.dart';
import 'package:sikera/app/data/models/module_model.dart';
import 'package:sikera/app/data/models/user_model.dart';
import 'package:sikera/app/modules/admin/admin_assessment_controller.dart';
import 'package:sikera/app/modules/admin/admin_dashboard_page.dart';
import 'package:sikera/app/modules/admin/admin_evaluation_detail_page.dart';
import 'package:sikera/app/modules/admin/admin_evaluations_page.dart';
import 'package:sikera/app/modules/admin/admin_hotlines_page.dart';
import 'package:sikera/app/modules/admin/admin_module_detail_page.dart';
import 'package:sikera/app/modules/admin/admin_modules_page.dart';
import 'package:sikera/app/modules/admin/admin_posters_page.dart';
import 'package:sikera/app/modules/admin/admin_ratings_page.dart';
import 'package:sikera/app/modules/admin/admin_sheets_page.dart';
import 'package:sikera/app/modules/admin/admin_users_page.dart';
import 'package:sikera/app/modules/admin/controllers/admin_dashboard_controller.dart';
import 'package:sikera/app/modules/admin/controllers/admin_evaluations_controller.dart';
import 'package:sikera/app/modules/admin/controllers/admin_hotlines_controller.dart';
import 'package:sikera/app/modules/admin/controllers/admin_modules_controller.dart';
import 'package:sikera/app/modules/admin/controllers/admin_posters_controller.dart';
import 'package:sikera/app/modules/admin/controllers/admin_ratings_controller.dart';
import 'package:sikera/app/modules/admin/controllers/admin_sheets_controller.dart';
import 'package:sikera/app/modules/admin/controllers/admin_users_controller.dart';
import 'package:sikera/app/modules/admin/services/admin_file_helper.dart';
import 'package:sikera/app/modules/education/widgets/module_banner.dart';
import 'package:sikera/app/modules/main_nav/main_nav_controller.dart';
import 'package:sikera/app/modules/main_nav/main_nav_page.dart';
import 'package:sikera/app/modules/profile/profile_controller.dart';

class _FakeProfileController extends ProfileController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> fetchProfile({bool forceRefresh = false}) async {}
}

class _FakeNavController extends MainNavController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  void changeTab(int index) {
    currentIndex.value = index.clamp(0, tabCount - 1);
  }
}

http.Response _jsonOk(Map<String, dynamic> body, {int status = 200}) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  group('Admin REST API v1 contract & controller tests (all 9 modules)', () {
    setUp(() {
      Get.testMode = true;
      ModuleBanner.useStaticPlaceholderBanner = true;
    });

    tearDown(() {
      ApiService.testClient = null;
      AdminFileHelper.testPickHandler = null;
      AdminFileHelper.testSaveHandler = null;
      ModuleBanner.useStaticPlaceholderBanner = false;
      Get.reset();
    });

    test('Dashboard, Users, Modules, Topics, Video, Assessment, Posters, Evaluations, Sheets, Ratings, Hotlines API endpoints', () async {
      final calls = <String>[];
      String? multipartTopicOverrideBody;
      String? multipartTopicContentType;
      String? savedExcelName;

      AdminFileHelper.testSaveHandler = ({
        required String fileName,
        required Uint8List bytes,
        required String mimeType,
      }) async {
        savedExcelName = fileName;
        return SaveFileOutcome(success: true, location: '/downloads/$fileName');
      };

      ApiService.testClient = MockClient((request) async {
        final path = request.url.path;
        calls.add('${request.method} $path');

        if (request.method == 'GET' && path.endsWith(ApiConstants.adminDashboard)) {
          return _jsonOk({
            'success': true,
            'data': {
              'total_mahasiswa': 42,
              'pretest_done': 36,
              'posttest_done': 24,
              'participation_rate': 85.7,
              'avg_n_gain': 0.742,
              'n_gain_category': 'Tinggi',
              'avg_pre_score': 58.4,
              'avg_post_score': 89.2,
              'scores_by_module': [
                {'modul': 'Modul 1', 'pre': 58.4, 'post': 89.2},
              ],
              'fakultas_stats': [
                {'fakultas': 'FKIP', 'total': 14},
              ],
              'recent_evaluations': [
                {
                  'id': 18,
                  'type': 'post_test',
                  'total_score': 90,
                  'pre_score': 50.0,
                  'post_score': 90,
                  'paired_n_gain': 0.8,
                  'submitted_at_label': '25 Dec 2026, 10:15',
                  'user_name': 'Aisyah Putri',
                  'user_nim': 'A1A026001',
                },
              ],
              'total_pretest_questions': 12,
              'total_posttest_questions': 12,
              'total_period_logs': 65,
              'total_daily_activities': 180,
            },
          });
        }

        if (request.method == 'GET' && path.endsWith(ApiConstants.adminUsers)) {
          return _jsonOk({
            'success': true,
            'data': {
              'users': [
                {
                  'id': 12,
                  'name': 'Budi Santoso',
                  'initials': 'BS',
                  'email': 'budi@unib.ac.id',
                  'nim': 'G1A026099',
                  'role': 'mahasiswa',
                  'prodi': 'Informatika',
                  'fakultas': 'Teknik',
                  'pretest_completed': true,
                  'pretest_avg_score': 70.0,
                },
              ],
              'summary': {
                'total_all_users': 43,
                'total_mahasiswa_users': 42,
                'total_admin_users': 1,
              },
            },
          });
        }

        if (request.method == 'POST' && path.endsWith(ApiConstants.adminUsers)) {
          return _jsonOk({'success': true, 'data': {'user': {'id': 99}}}, status: 201);
        }

        if ((request.method == 'PUT' || request.method == 'PATCH') &&
            path.endsWith('/admin/users/12')) {
          return _jsonOk({'success': true});
        }

        if (request.method == 'DELETE' && path.endsWith('/admin/users/12')) {
          return _jsonOk({'success': true});
        }

        if (request.method == 'GET' && path.endsWith(ApiConstants.adminModules)) {
          return _jsonOk({
            'success': true,
            'data': {
              'modules': [
                {
                  'id': 1,
                  'module_number': 1,
                  'title': 'Anatomi Reproduksi',
                  'subtitle': 'Dasar Biologis',
                  'description': 'Penjelasan dasar',
                  'estimated_time': '15 Menit',
                  'banner_image': '/api/v1/modules/1/banner',
                  'topics': [
                    {
                      'id': 10,
                      'topic_code': '1.1',
                      'title': 'Pengantar',
                      'order_index': 1,
                      'pdf_url': '/storage/1.pdf',
                      'has_pdf': true,
                    },
                    {
                      'id': 11,
                      'topic_code': '1.2',
                      'title': 'Lanjutan',
                      'order_index': 2,
                      'pdf_url': '/storage/2.pdf',
                      'has_pdf': true,
                    },
                  ],
                },
              ],
              'total_topics': 2,
              'pdf_topics_count': 2,
              'next_module_number': 2,
            },
          });
        }

        if (request.method == 'GET' && path.endsWith('/admin/modules/1')) {
          return _jsonOk({
            'success': true,
            'data': {
              'module': {
                'id': 1,
                'module_number': 1,
                'title': 'Anatomi Reproduksi',
                'topics': [
                  {
                    'id': 10,
                    'topic_code': '1.1',
                    'title': 'Pengantar',
                    'order_index': 1,
                    'pdf_url': '/storage/1.pdf',
                  },
                ],
              },
            },
          });
        }

        if (request.method == 'GET' &&
            path.endsWith(ApiConstants.adminModulesPreviewBanner)) {
          return http.Response(
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 40"></svg>',
            200,
            headers: const {'content-type': 'image/svg+xml'},
          );
        }

        if (request.method == 'GET' &&
            (path.endsWith(ApiConstants.adminModulesTemplate) ||
                path.endsWith(ApiConstants.adminPretestTemplate) ||
                path.endsWith(ApiConstants.adminPosttestTemplate) ||
                path.endsWith(ApiConstants.adminEvaluationsExport))) {
          return http.Response.bytes(
            Uint8List.fromList([80, 75, 3, 4]),
            200,
            headers: const {
              'content-type':
                  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
              'content-disposition':
                  'attachment; filename="SIKERA_Export.xlsx"',
            },
          );
        }

        if (request.method == 'POST' && path.endsWith('/admin/modules/1/topic/10')) {
          multipartTopicOverrideBody = request.body;
          multipartTopicContentType = request.headers['content-type'];
          return _jsonOk({'success': true});
        }

        if (request.method == 'PUT' &&
            path.endsWith('/admin/modules/1/topics/reorder')) {
          return _jsonOk({'success': true});
        }

        if (request.method == 'PUT' &&
            path.endsWith('/admin/modules/1/topic/10/video')) {
          return _jsonOk({
            'success': true,
            'data': {
              'video': {
                'id': 3,
                'position': 'start',
                'youtube_video_id': 'v3F4QW_h32M',
                'description': 'Ringkasan video',
              },
            },
          }, status: 201);
        }

        if (request.method == 'POST' &&
            path.endsWith(ApiConstants.adminPosttests)) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['answer_format'], 'likert');
          expect((body['options'] as List).first['points'], 4);
          expect(body['explanation'], 'Item skala sikap.');
          return _jsonOk({'success': true}, status: 201);
        }

        if (request.method == 'GET' &&
            path.endsWith(ApiConstants.adminPosttests)) {
          return _jsonOk({'success': true, 'data': {'questions': []}});
        }

        if (request.method == 'GET' &&
            path.endsWith(ApiConstants.adminPosters)) {
          return _jsonOk({
            'success': true,
            'data': {
              'posters': [
                {
                  'id': 4,
                  'title': 'Higienitas Haid',
                  'category': 'Higienitas',
                  'caption': 'Jaga kebersihan selama siklus haid.',
                },
              ],
            },
          });
        }

        if (request.method == 'GET' &&
            path.endsWith(ApiConstants.adminEvaluations)) {
          return _jsonOk({
            'success': true,
            'data': {
              'evaluations': [
                {
                  'id': 18,
                  'type': 'post_test',
                  'total_score': 90,
                  'paired_n_gain': 0.8,
                  'user_name': 'Aisyah Putri',
                },
              ],
              'pagination': {
                'current_page': 1,
                'last_page': 1,
                'per_page': 15,
                'total': 1,
              },
              'summary': {
                'total_evaluations': 1,
                'total_posttests': 1,
                'total_pretests': 0,
                'avg_post_score': 90,
                'avg_pre_score': 50,
                'avg_n_gain': 0.8,
                'high_gain_count': 1,
                'medium_gain_count': 0,
                'low_gain_count': 0,
              },
            },
          });
        }

        if (request.method == 'GET' && path.endsWith('/admin/evaluations/18')) {
          return _jsonOk({
            'success': true,
            'data': {
              'evaluation': {
                'id': 18,
                'type': 'post_test',
                'total_score': 90,
                'user_name': 'Aisyah Putri',
              },
              'question_items': [
                {
                  'question_id': 1,
                  'number': 1,
                  'answer_format': 'multiple_choice',
                  'question_text': 'Organ penghasil ovum?',
                  'user_answer': 'A',
                  'correct_answer': 'A',
                  'is_correct': true,
                  'explanation': 'Ovarium memproduksi ovum.',
                },
              ],
              'correct_count': 1,
              'total_questions': 1,
              'mc_questions_count': 1,
              'mc_correct_count': 1,
            },
          });
        }

        if (request.method == 'GET' && path.endsWith(ApiConstants.adminSheets)) {
          return _jsonOk({
            'success': true,
            'data': {
              'summary': {'total_sync_count': 24, 'success_sync_count': 24},
              'sync_logs': [
                {
                  'id': 10,
                  'event_type': 'post_test',
                  'student_identifier': 'F1A026010',
                  'sync_status': 'success',
                  'sheet_range': 'Responden!A2:M2',
                  'payload_data': {'score': 90},
                },
              ],
              'responden_data': [
                {
                  'user_id': 5,
                  'nim': 'F1A026010',
                  'nama_inisial': 'RK',
                  'skor_pretest': 60,
                  'skor_posttest': 90,
                  'n_gain': 0.75,
                  'status': 'Lengkap',
                },
              ],
            },
          });
        }

        if (request.method == 'GET' && path.endsWith(ApiConstants.adminRatings)) {
          return _jsonOk({
            'success': true,
            'data': {
              'ratings': [
                {
                  'id': 1,
                  'user_id': 8,
                  'rating': 5,
                  'updated_at_label': '25 Dec 2026, 09:00',
                  'user': {'id': 8, 'name': 'Citra Dewi', 'nim': 'G1A026050'},
                },
              ],
              'pagination': {'current_page': 1, 'last_page': 1, 'per_page': 15, 'total': 1},
              'summary': {
                'total_ratings': 1,
                'average_rating': 5,
                'distribution': [
                  {'rating': 5, 'count': 1, 'percentage': 100},
                ],
              },
            },
          });
        }

        if (request.method == 'GET' && path.endsWith(ApiConstants.adminHotlines)) {
          return _jsonOk({
            'success': true,
            'data': {
              'hotlines': [
                {
                  'id': 1,
                  'name': 'Klinik Pratama UNIB',
                  'category': 'Faskes & Rumah Sakit',
                  'phone_number': '0736-21170',
                  'whatsapp_number': '628117365333',
                  'operating_hours': 'Senin - Jumat',
                  'is_verified_phone': true,
                  'tel_href': 'tel:073621170',
                  'is_verified_whatsapp': true,
                  'whatsapp_href': 'https://wa.me/628117365333',
                },
              ],
              'categories': ['Faskes & Rumah Sakit', 'PPKS Kampus'],
              'summary': {
                'total_hotlines': 1,
                'verified_phone_count': 1,
                'verified_whatsapp_count': 1,
              },
            },
          });
        }

        return _jsonOk({'success': true, 'data': {}});
      });

      final dash = AdminDashboardController();
      await dash.fetchDashboard(forceRefresh: true);
      expect(dash.dashboard.value?.totalMahasiswa, 42);
      expect(dash.dashboard.value?.avgNGain, 0.742);

      final users = AdminUsersController();
      await users.fetchUsers(forceRefresh: true);
      expect(users.users.length, 1);
      expect(users.summary.value.totalAllUsers, 43);
      expect(await users.createUser({'name': 'Test', 'email': 't@u.ac.id', 'role': 'mahasiswa'}), isTrue);
      expect(await users.updateUser(12, {'name': 'Updated'}, partial: true), isTrue);

      final mods = AdminModulesController();
      await mods.fetchModules(forceRefresh: true);
      expect(mods.modules.length, 1);
      expect(mods.nextModuleNumber.value, 2);
      await mods.loadPreviewBanner(number: 1, title: 'Tes', theme: 'indigo');
      expect(mods.previewBannerSvg.value, contains('<svg'));
      await mods.downloadModuleTemplate();
      expect(savedExcelName, 'SIKERA_Export.xlsx');
      expect(
        await mods.updateTopic(
          moduleId: 1,
          topicId: 10,
          topicCode: '1.1',
          title: 'Pengantar Baru',
          replacementPdf: PickedAdminFile(
            name: 'baru.pdf',
            bytes: Uint8List.fromList([37, 80, 68, 70]),
            sizeBytes: 4,
          ),
        ),
        isTrue,
      );
      expect(multipartTopicContentType, contains('multipart/form-data'));
      expect(multipartTopicOverrideBody, contains('name="_method"'));
      expect(multipartTopicOverrideBody, contains('PATCH'));
      expect(await mods.reorderTopics(moduleId: 1, orderedTopicIds: [11, 10]), isTrue);
      expect(
        await mods.saveTopicVideo(
          moduleId: 1,
          topicId: 10,
          position: TopicQuizPosition.start,
          youtubeVideoId: 'https://youtu.be/v3F4QW_h32M',
        ),
        isTrue,
      );
      expect(mods.topicVideo.value?.youtubeVideoId, 'v3F4QW_h32M');

      final assess = AdminAssessmentController();
      expect(
        await assess.saveQuestion(
          kind: AssessmentKind.posttest,
          answerFormat: 'likert',
          questionText: 'Saya memahami kebersihan reproduksi.',
          options: AdminQuestionModel.defaultAdminLikertOptions(),
          correctAnswer: '',
          explanation: 'Item skala sikap.',
        ),
        isTrue,
      );

      final posters = AdminPostersController();
      await posters.fetchPosters(forceRefresh: true);
      expect(posters.posters.single.title, 'Higienitas Haid');

      final evals = AdminEvaluationsController();
      await evals.fetchEvaluations(forceRefresh: true);
      expect(evals.evaluations.single.totalScore, 90);
      await evals.fetchEvaluationDetail(18);
      expect(evals.detail.value?.questionItems.single.isCorrect, isTrue);
      await evals.exportPostTestExcel();

      final sheets = AdminSheetsController();
      await sheets.fetchSheets(forceRefresh: true);
      expect(sheets.sheetsData.value?.summary.successSyncCount, 24);
      expect(sheets.filteredResponden.single.status, 'Lengkap');

      final ratings = AdminRatingsController();
      await ratings.fetchRatings(forceRefresh: true);
      expect(ratings.ratings.single.rating, 5);
      expect(ratings.summary.value.averageRating, 5);

      final hotlines = AdminHotlinesController();
      await hotlines.fetchHotlines(forceRefresh: true);
      expect(hotlines.hotlines.single.isVerifiedPhone, isTrue);
      expect(hotlines.hotlines.single.whatsappHref, 'https://wa.me/628117365333');

      expect(calls, contains('GET /api/v1/admin/dashboard'));
      expect(calls, contains('POST /api/v1/admin/users'));
      expect(calls, contains('PATCH /api/v1/admin/users/12'));
      expect(calls, contains('PUT /api/v1/admin/modules/1/topics/reorder'));
      expect(calls, contains('PUT /api/v1/admin/modules/1/topic/10/video'));
      expect(calls, contains('POST /api/v1/admin/posttest-questions'));
      expect(calls, contains('GET /api/v1/admin/evaluations/export'));
      expect(calls, contains('GET /api/v1/admin/sheets'));
      expect(calls, contains('GET /api/v1/admin/ratings'));
      expect(calls, contains('GET /api/v1/admin/hotlines'));
    });
  });

  group('Admin Shell & all 9 Admin UI screens: states, interactions, and 320px/tablet/desktop responsiveness', () {
    late AdminDashboardController dashCtrl;
    late AdminUsersController usersCtrl;
    late AdminModulesController modsCtrl;
    late AdminPostersController postersCtrl;
    late AdminEvaluationsController evalsCtrl;
    late AdminSheetsController sheetsCtrl;
    late AdminRatingsController ratingsCtrl;
    late AdminHotlinesController hotlinesCtrl;
    late _FakeProfileController profileCtrl;
    late _FakeNavController navCtrl;

    setUp(() {
      Get.testMode = true;
      ModuleBanner.useStaticPlaceholderBanner = true;

      dashCtrl = Get.put(AdminDashboardController());
      dashCtrl.dashboard.value = const AdminDashboardModel(
        totalMahasiswa: 42,
        pretestDone: 36,
        posttestDone: 24,
        participationRate: 85.7,
        avgNGain: 0.742,
        nGainCategory: 'Tinggi',
        avgPreScore: 58.4,
        avgPostScore: 89.2,
        scoresByModule: [
          AdminModuleScoreStat(modul: 'Modul 1', pre: 58.4, post: 89.2),
        ],
        fakultasStats: [AdminFakultasStat(fakultas: 'FKIP', total: 14)],
        recentEvaluations: [
          AdminRecentEvaluation(
            id: 18,
            type: 'post_test',
            totalScore: 90,
            pairedNGain: 0.8,
            submittedAtLabel: '25 Dec 2026, 10:15',
            userName: 'Aisyah Putri',
            userNim: 'A1A026001',
          ),
        ],
        totalPretestQuestions: 12,
        totalPosttestQuestions: 12,
        totalPeriodLogs: 65,
        totalDailyActivities: 180,
      );

      usersCtrl = Get.put(AdminUsersController());
      usersCtrl.users.assignAll([
        const AdminUserModel(
          id: 12,
          name: 'Budi Santoso',
          initials: 'BS',
          email: 'budi@unib.ac.id',
          nim: 'G1A026099',
          role: 'mahasiswa',
          prodi: 'Informatika',
          fakultas: 'Teknik',
          pretestCompleted: true,
          pretestAvgScore: 70.0,
        ),
      ]);
      usersCtrl.summary.value = const AdminUserSummary(
        totalAllUsers: 43,
        totalMahasiswaUsers: 42,
        totalAdminUsers: 1,
      );

      modsCtrl = Get.put(AdminModulesController());
      modsCtrl.modules.assignAll([
        const AdminModuleModel(
          id: 1,
          moduleNumber: 1,
          title: 'Anatomi Reproduksi',
          subtitle: 'Dasar Biologis',
          description: 'Mengenal organ reproduksi manusia.',
          estimatedTime: '15 Menit',
          topics: [
            AdminTopicModel(
              id: 10,
              topicCode: '1.1',
              title: 'Pengantar',
              orderIndex: 1,
              pdfUrl: '/storage/1.pdf',
              pdfFilename: 'pengantar.pdf',
              pdfSizeBytes: 245760,
              hasPdf: true,
            ),
            AdminTopicModel(
              id: 11,
              topicCode: '1.2',
              title: 'Higienitas',
              orderIndex: 2,
              pdfUrl: '/storage/2.pdf',
              hasPdf: true,
            ),
          ],
        ),
      ]);
      modsCtrl.selectedModule.value = modsCtrl.modules.first;
      modsCtrl.totalTopics.value = 2;
      modsCtrl.pdfTopicsCount.value = 2;
      modsCtrl.nextModuleNumber.value = 2;

      Get.put(AdminAssessmentController());

      postersCtrl = Get.put(AdminPostersController());
      postersCtrl.posters.assignAll([
        const AdminPosterModel(
          id: 4,
          title: 'Higienitas Menstruasi',
          category: 'Higienitas',
          caption: 'Langkah menjaga kebersihan organ reproduksi saat haid.',
        ),
      ]);

      evalsCtrl = Get.put(AdminEvaluationsController());
      evalsCtrl.evaluations.assignAll([
        const AdminEvaluationItem(
          id: 18,
          type: 'post_test',
          totalScore: 90,
          preScore: 50,
          postScore: 90,
          pairedNGain: 0.8,
          submittedAtLabel: '25 Dec 2026, 10:15',
          userName: 'Aisyah Putri',
          userNim: 'A1A026001',
          userProdi: 'Biologi',
        ),
      ]);
      evalsCtrl.pagination.value = const AdminPagination(
        currentPage: 1,
        lastPage: 2,
        perPage: 15,
        total: 18,
      );
      evalsCtrl.summary.value = const AdminEvaluationSummary(
        totalEvaluations: 18,
        totalPosttests: 10,
        totalPretests: 8,
        avgPostScore: 89.2,
        avgPreScore: 58.4,
        avgNGain: 0.742,
        highGainCount: 7,
        mediumGainCount: 2,
        lowGainCount: 1,
      );
      evalsCtrl.detail.value = const AdminEvaluationDetail(
        evaluation: AdminEvaluationItem(
          id: 18,
          type: 'post_test',
          totalScore: 90,
          userName: 'Aisyah Putri',
          userNim: 'A1A026001',
        ),
        questionItems: [
          AdminEvaluationQuestionItem(
            questionId: 1,
            number: 1,
            answerFormat: 'multiple_choice',
            questionText: 'Organ utama penghasil ovum adalah?',
            userAnswer: 'A',
            userAnswerText: 'Ovarium',
            correctAnswer: 'A',
            correctAnswerText: 'Ovarium',
            isCorrect: true,
            explanation: 'Ovarium menghasilkan sel telur.',
          ),
        ],
        correctCount: 1,
        totalQuestions: 1,
        mcQuestionsCount: 1,
        mcCorrectCount: 1,
        comparisonScore: 50,
      );

      sheetsCtrl = Get.put(AdminSheetsController());
      sheetsCtrl.sheetsData.value = const AdminSheetsResponse(
        summary: AdminSheetsSummary(totalSyncCount: 24, successSyncCount: 24),
        syncLogs: [
          AdminSyncLog(
            id: 10,
            eventType: 'post_test',
            studentIdentifier: 'F1A026010',
            fakultasProdi: 'FMIPA / Farmasi',
            payloadData: {'score': 90},
            syncStatus: 'success',
            sheetRange: 'Responden!A2:M2',
            syncedAt: '2026-12-25T10:20:00+07:00',
          ),
        ],
        respondenData: [
          AdminRespondenItem(
            userId: 5,
            nim: 'F1A026010',
            namaInisial: 'RK',
            usia: 19,
            gender: 'P',
            prodi: 'Farmasi',
            fakultas: 'FMIPA',
            skorPretest: 60,
            skorPosttest: 90,
            nGain: 0.75,
            status: 'Lengkap',
          ),
        ],
      );

      ratingsCtrl = Get.put(AdminRatingsController());
      ratingsCtrl.ratings.assignAll([
        const AdminRatingModel(
          id: 1,
          userId: 8,
          rating: 5,
          updatedAtLabel: '25 Dec 2026, 09:00',
          user: AdminRatingUser(
            id: 8,
            name: 'Citra Dewi',
            nim: 'G1A026050',
            prodi: 'Informatika',
            fakultas: 'FT',
          ),
        ),
      ]);
      ratingsCtrl.summary.value = const AdminRatingSummary(
        totalRatings: 1,
        averageRating: 5,
        distribution: [
          AdminRatingDistribution(rating: 5, count: 1, percentage: 100),
          AdminRatingDistribution(rating: 4, count: 0, percentage: 0),
        ],
      );

      hotlinesCtrl = Get.put(AdminHotlinesController());
      hotlinesCtrl.hotlines.assignAll([
        const AdminHotlineModel(
          id: 1,
          name: 'IGD RSUD M. Yunus Bengkulu',
          category: 'Faskes & Rumah Sakit',
          phoneNumber: '0736-52004',
          whatsappNumber: '628117365200',
          address: 'Jl. Bhayangkara, Kota Bengkulu',
          operatingHours: '24 Jam Setiap Hari',
          description: 'Fasilitas gawat darurat medis terpadu.',
          isVerifiedPhone: true,
          telHref: 'tel:073652004',
          isVerifiedWhatsapp: true,
          whatsappHref: 'https://wa.me/628117365200',
        ),
      ]);
      hotlinesCtrl.categories.assignAll([
        'Faskes & Rumah Sakit',
        'PPKS Kampus',
      ]);
      hotlinesCtrl.summary.value = const AdminHotlineSummary(
        totalHotlines: 1,
        verifiedPhoneCount: 1,
        verifiedWhatsappCount: 1,
      );

      profileCtrl = Get.put<ProfileController>(_FakeProfileController())
          as _FakeProfileController;
      profileCtrl.user.value = UserModel(
        id: 1,
        name: 'Admin SIKERA',
        email: 'admin@sikera.id',
        role: 'admin',
      );
      navCtrl = Get.put<MainNavController>(_FakeNavController())
          as _FakeNavController;
      navCtrl.isAdmin.value = true;
    });

    tearDown(() {
      ModuleBanner.useStaticPlaceholderBanner = false;
      Get.reset();
    });

    testWidgets('Admin Navigation Shell works across Mobile Drawer, Tablet collapsible Rail, and Desktop Sidebar', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Mobile: labeled Menu button opens grouped Drawer & switches to Users
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: const MainNavPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('admin-mobile-menu-btn')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('admin-mobile-menu-btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('admin-mobile-drawer')), findsOneWidget);
      expect(find.text('Riset & Evaluasi'), findsOneWidget);
      expect(find.text('Konten & Asesmen'), findsOneWidget);
      expect(find.text('Pengguna & Layanan'), findsOneWidget);
      expect(find.text('Google Sheets'), findsNothing);
      expect(find.text('Poster Kaspro'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('admin-drawer-item-5')));
      await tester.pumpAndSettle();
      expect(navCtrl.currentIndex.value, 5);
      expect(find.text('Manajemen Pengguna'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);

      // Tablet (800x900): starts collapsed, toggle button expands
      tester.view.physicalSize = const Size(800, 900);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('admin-nav-rail')), findsOneWidget);
      expect(find.byKey(const ValueKey('admin-sidebar-toggle-btn')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('admin-sidebar-toggle-btn')));
      await tester.pumpAndSettle();
      expect(find.text('SIKERA Admin'), findsOneWidget);

      // Desktop (1280x900): switch to Hotlines via grouped sidebar (Google Sheets & Poster hidden)
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pumpAndSettle();
      expect(find.text('Google Sheets'), findsNothing);
      expect(find.text('Poster Kaspro'), findsNothing);
      final hotlineNav = find.byKey(const ValueKey('admin-sidebar-item-8'));
      await tester.ensureVisible(hotlineNav);
      await tester.tap(hotlineNav);
      await tester.pumpAndSettle();
      expect(navCtrl.currentIndex.value, 8);
      expect(find.text('IGD RSUD M. Yunus Bengkulu'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('All 9 Admin pages render cleanly at 320px 2.0x text scale in both Light and Dark mode', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final pages = <Widget>[
        const AdminDashboardPage(standalone: true),
        const AdminUsersPage(standalone: true),
        const AdminModulesPage(standalone: true),
        const AdminModuleDetailPage(),
        const AdminPostersPage(standalone: true),
        const AdminEvaluationsPage(standalone: true),
        const AdminEvaluationDetailPage(),
        const AdminSheetsPage(standalone: true),
        const AdminRatingsPage(standalone: true),
        const AdminHotlinesPage(standalone: true),
      ];

      for (final dark in [false, true]) {
        for (final page in pages) {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            GetMaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(2.0),
                ),
                child: child!,
              ),
              home: page,
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow or error on ${page.runtimeType} (dark=$dark)',
          );
        }
      }
    });

    testWidgets('Interactive forms validate empty inputs and Sheets switches tabs cleanly', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 892);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Users form inline validation
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminUsersPage(standalone: true),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('admin-users-add-btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('user-form-submit-btn')));
      await tester.pumpAndSettle();
      expect(find.text('Nama wajib diisi.'), findsOneWidget);
      expect(find.text('Email wajib diisi.'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      // Sheets tab switch between Responden and Logs
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminSheetsPage(standalone: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('F1A026010'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sheets-tab-logs')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Responden!A2:M2'), findsOneWidget);

      // Hotlines form validation
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminHotlinesPage(standalone: true),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('admin-hotlines-add-btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hotline-form-submit-btn')));
      await tester.pumpAndSettle();
      expect(find.text('Nama layanan wajib diisi.'), findsOneWidget);
      expect(find.text('Kategori wajib diisi.'), findsOneWidget);
      expect(find.text('Nomor telepon wajib diisi.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
