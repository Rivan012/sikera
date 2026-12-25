import 'package:get/get.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/admin_user_model.dart';
import '../widgets/admin_ui_components.dart';

class AdminUsersController extends GetxController {
  final users = <AdminUserModel>[].obs;
  final summary = const AdminUserSummary().obs;
  final selectedUser = Rxn<AdminUserModel>();

  final roleFilter = 'all'.obs;
  final searchQuery = ''.obs;

  final isLoading = false.obs;
  final isLoadingDetail = false.obs;
  final isSaving = false.obs;
  final deletingUserId = RxnInt();

  final errorMessage = ''.obs;
  final detailError = ''.obs;
  final formError = ''.obs;

  Future<void> fetchUsers({bool forceRefresh = false}) async {
    if (users.isEmpty || forceRefresh) {
      isLoading.value = true;
    }
    errorMessage.value = '';

    final params = <String, String>{};
    if (roleFilter.value != 'all') {
      params['role'] = roleFilter.value;
    }
    final q = searchQuery.value.trim();
    if (q.isNotEmpty) {
      params['q'] = q;
    }

    final response = await ApiService.get(
      ApiConstants.adminUsers,
      queryParams: params.isEmpty ? null : params,
    );

    isLoading.value = false;

    if (response.success && response.data is Map) {
      final map = Map<String, dynamic>.from(response.data as Map);
      final rawUsers = map['users'];
      users.value = rawUsers is List
          ? rawUsers
                .whereType<Map>()
                .map((e) => AdminUserModel.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [];
      if (map['summary'] is Map) {
        summary.value = AdminUserSummary.fromJson(
          Map<String, dynamic>.from(map['summary'] as Map),
        );
      }
    } else {
      if (users.isEmpty || forceRefresh) {
        errorMessage.value =
            response.message ??
            'Daftar pengguna belum dapat dimuat. Periksa koneksi lalu coba lagi.';
      }
    }
  }

  Future<void> setRoleFilter(String role) async {
    if (roleFilter.value == role) return;
    roleFilter.value = role;
    await fetchUsers(forceRefresh: true);
  }

  Future<void> setSearchQuery(String query) async {
    searchQuery.value = query.trim();
    await fetchUsers(forceRefresh: true);
  }

  Future<AdminUserModel?> fetchUserDetail(int userId) async {
    isLoadingDetail.value = true;
    detailError.value = '';

    final response = await ApiService.get(ApiConstants.adminUserItem(userId));
    isLoadingDetail.value = false;

    if (response.success && response.data is Map) {
      final map = Map<String, dynamic>.from(response.data as Map);
      final userRaw = map['user'] is Map
          ? Map<String, dynamic>.from(map['user'] as Map)
          : map;
      final parsed = AdminUserModel.fromJson(userRaw);
      selectedUser.value = parsed;
      return parsed;
    }

    detailError.value =
        response.message ?? 'Detail pengguna belum dapat dimuat.';
    return null;
  }

  Future<bool> createUser(Map<String, dynamic> payload) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    formError.value = '';

    final response = await ApiService.post(
      ApiConstants.adminUsers,
      body: payload,
    );
    isSaving.value = false;

    if (response.success) {
      await fetchUsers(forceRefresh: true);
      return true;
    }

    formError.value =
        response.message ?? 'Pengguna gagal ditambahkan. Periksa isian formulir.';
    return false;
  }

  Future<bool> updateUser(
    int userId,
    Map<String, dynamic> payload, {
    bool partial = false,
  }) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    formError.value = '';

    final response = partial
        ? await ApiService.patch(
            ApiConstants.adminUserItem(userId),
            body: payload,
          )
        : await ApiService.put(
            ApiConstants.adminUserItem(userId),
            body: payload,
          );
    isSaving.value = false;

    if (response.success) {
      await fetchUsers(forceRefresh: true);
      return true;
    }

    formError.value =
        response.message ?? 'Data pengguna gagal diperbarui. Periksa isian formulir.';
    return false;
  }

  Future<bool> deleteUser(AdminUserModel user) async {
    if (deletingUserId.value != null) return false;
    deletingUserId.value = user.id;

    final response = await ApiService.delete(ApiConstants.adminUserItem(user.id));
    deletingUserId.value = null;

    if (response.success) {
      users.removeWhere((item) => item.id == user.id);
      await fetchUsers(forceRefresh: true);
      showAdminSnackbar(
        title: 'Pengguna Dihapus',
        message: 'Akun ${user.name} berhasil dihapus.',
        backgroundColor: AppTheme.success,
      );
      return true;
    }

    showAdminSnackbar(
      title: 'Gagal Menghapus',
      message: response.message ?? 'Pengguna gagal dihapus.',
      backgroundColor: AppTheme.error,
    );
    return false;
  }
}
