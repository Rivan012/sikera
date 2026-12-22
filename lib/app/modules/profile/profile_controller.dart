import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/constants/api_constants.dart';
import '../../core/services/api_service.dart';
import '../../core/services/google_auth_service.dart';
import '../../core/services/local_notification_service.dart';
import '../../core/services/storage_service.dart';
import '../../data/models/user_model.dart';
import '../../routes/app_pages.dart';
import '../home/home_controller.dart';
import '../main_nav/main_nav_controller.dart';

class ProfileUpdateResult {
  const ProfileUpdateResult({
    required this.success,
    this.message,
    this.fieldErrors = const {},
  });

  final bool success;
  final String? message;
  final Map<String, String> fieldErrors;
}

class ProfileController extends GetxController {
  final isLoading = false.obs;
  final isSavingProfile = false.obs;
  final errorMessage = ''.obs;
  final user = Rxn<UserModel>();

  final isDarkMode = false.obs;

  static const List<String> agamaOptions = [
    'Islam',
    'Kristen Protestan',
    'Katolik',
    'Hindu',
    'Buddha',
    'Konghucu',
  ];

  static const List<String> pendidikanOptions = [
    'SMA/SMK/MA/Sederajat',
    'Diploma (D3/D4)',
    'Sarjana (S1)',
  ];

  @override
  void onInit() {
    super.onInit();
    _checkTheme();
    fetchProfile();
  }

  void _checkTheme() {
    final mode = StorageService.getThemeMode();
    isDarkMode.value = mode == 'dark' || Get.isDarkMode;
  }

  void toggleTheme(bool value) async {
    isDarkMode.value = value;
    Get.changeThemeMode(value ? ThemeMode.dark : ThemeMode.light);
    await StorageService.setThemeMode(value ? 'dark' : 'light');
  }

  Future<void> fetchProfile({bool forceRefresh = false}) async {
    if (user.value == null || forceRefresh) {
      isLoading.value = true;
    }
    errorMessage.value = '';

    final response = await ApiService.get(ApiConstants.me);

    isLoading.value = false;

    if (response.success && response.data != null) {
      if (response.data is Map<String, dynamic>) {
        final map = response.data as Map<String, dynamic>;
        final target = map['user'] is Map<String, dynamic>
            ? map['user'] as Map<String, dynamic>
            : map;
        final parsed = UserModel.fromJson(target);
        user.value = parsed;
        await _syncCachedUser(parsed);
      }
    } else {
      if (user.value == null) {
        errorMessage.value = response.message ?? 'Gagal memuat profil pengguna.';
      }
    }
  }

  Future<void> _syncCachedUser(UserModel updated) async {
    try {
      await StorageService.setUserJson(jsonEncode(updated.toJson()));
    } catch (_) {}
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().currentUser.value = updated;
    }
    if (Get.isRegistered<MainNavController>()) {
      Get.find<MainNavController>().syncUserRole(updated);
    }
  }

  Future<ProfileUpdateResult> updateBiodata({
    required String? initials,
    required int usia,
    required String gender,
    required String agama,
    required String prodi,
    required String? fakultas,
    required String pendidikanTerakhir,
  }) async {
    if (isSavingProfile.value) {
      return const ProfileUpdateResult(success: false);
    }
    isSavingProfile.value = true;
    try {
      final cleanInitials = initials?.trim() ?? '';
      final cleanFakultas = fakultas?.trim() ?? '';
      final response = await ApiService.put(
        ApiConstants.updateBiodata,
        body: {
          'initials': cleanInitials.isEmpty ? null : cleanInitials,
          'usia': usia,
          'gender': gender.trim(),
          'agama': agama.trim(),
          'prodi': prodi.trim(),
          'fakultas': cleanFakultas.isEmpty ? null : cleanFakultas,
          'pendidikan_terakhir': pendidikanTerakhir.trim(),
        },
      );

      if (response.success) {
        UserModel? updated;
        final data = response.data;
        if (data is Map) {
          final rawUser = data['user'] is Map
              ? Map<String, dynamic>.from(data['user'] as Map)
              : Map<String, dynamic>.from(data);
          if (rawUser.containsKey('id')) {
            updated = UserModel.fromJson(rawUser);
          }
        }
        if (updated != null) {
          user.value = updated;
          await _syncCachedUser(updated);
        } else {
          await fetchProfile(forceRefresh: false);
        }
        return ProfileUpdateResult(
          success: true,
          message: response.message?.trim().isNotEmpty == true
              ? response.message!.trim()
              : 'Biodata berhasil diperbarui.',
        );
      }

      final mappedErrors = <String, String>{};
      final data = response.data;
      final errors = data is Map ? data['errors'] : null;
      if (response.statusCode == 422 && errors is Map) {
        for (final entry in errors.entries) {
          mappedErrors[entry.key.toString()] = entry.value is List
              ? (entry.value as List).join('\n')
              : entry.value.toString();
        }
      }
      return ProfileUpdateResult(
        success: false,
        message: response.message?.trim().isNotEmpty == true
            ? response.message!.trim()
            : 'Biodata belum dapat diperbarui. Periksa koneksi lalu coba lagi.',
        fieldErrors: mappedErrors,
      );
    } finally {
      isSavingProfile.value = false;
    }
  }

  Future<void> logout() async {
    await ApiService.post(ApiConstants.logout);
    await GoogleAuthService.signOut();
    await LocalNotificationService.instance.cancelPosttestNotifications();
    await StorageService.clearAuth();
    Get.offAllNamed(Routes.LOGIN);
  }
}
