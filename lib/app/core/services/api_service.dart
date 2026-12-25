import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../../routes/app_pages.dart';
import '../constants/api_constants.dart';
import '../utils/api_date_parser.dart';
import 'storage_service.dart';

class MultipartFileData {
  final String field;
  final Uint8List bytes;
  final String filename;

  const MultipartFileData({
    required this.field,
    required this.bytes,
    required this.filename,
  });
}

class ApiBinaryResponse {
  final bool success;
  final Uint8List? bytes;
  final String? contentType;
  final String? filename;
  final String? message;
  final int statusCode;

  const ApiBinaryResponse({
    required this.success,
    this.bytes,
    this.contentType,
    this.filename,
    this.message,
    required this.statusCode,
  });
}

class ApiResponse<T> {
  final bool success;
  final String? message;
  final T? data;
  final int statusCode;
  final bool isMalformed;
  final DateTime? serverTime;
  final Map<String, List<String>> fieldErrors;

  ApiResponse({
    required this.success,
    this.message,
    this.data,
    required this.statusCode,
    this.isMalformed = false,
    this.serverTime,
    this.fieldErrors = const {},
  });
}

class ApiService {
  ApiService._();

  @visibleForTesting
  static http.Client? testClient;

  static http.Client _client() => testClient ?? http.Client();

  static void _closeIfOwned(http.Client client) {
    if (client != testClient) {
      client.close();
    }
  }

  static Map<String, String> _buildHeaders({
    bool auth = true,
    bool jsonContentType = true,
    String accept = 'application/json',
  }) {
    final headers = <String, String>{
      'Accept': accept,
      if (jsonContentType) 'Content-Type': 'application/json',
    };
    if (auth) {
      final token = StorageService.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  static Future<ApiResponse<dynamic>> get(
    String endpoint, {
    bool auth = true,
    Map<String, String>? queryParams,
  }) async {
    final client = _client();
    try {
      var uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      if (queryParams != null && queryParams.isNotEmpty) {
        uri = uri.replace(queryParameters: queryParams);
      }
      final response = await client
          .get(uri, headers: _buildHeaders(auth: auth))
          .timeout(const Duration(seconds: 25));
      return _handleResponse(response, auth: auth);
    } on TimeoutException {
      return ApiResponse(
        success: false,
        message: 'Server belum merespons. Silakan coba lagi.',
        statusCode: 0,
      );
    } on SocketException {
      return ApiResponse(
        success: false,
        message: 'Koneksi internet bermasalah. Periksa koneksi Anda.',
        statusCode: 0,
      );
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Terjadi kesalahan sistem: $e',
        statusCode: 500,
      );
    } finally {
      _closeIfOwned(client);
    }
  }

  static Future<ApiResponse<dynamic>> post(
    String endpoint, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    final client = _client();
    try {
      final uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      final response = await client
          .post(
            uri,
            headers: _buildHeaders(auth: auth),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 25));
      return _handleResponse(response, auth: auth);
    } on TimeoutException {
      return ApiResponse(
        success: false,
        message:
            'Server belum merespons. Permintaan mungkin sudah diproses; periksa hasil sebelum mengirim ulang.',
        statusCode: 0,
      );
    } on SocketException {
      return ApiResponse(
        success: false,
        message: 'Koneksi internet bermasalah. Periksa koneksi Anda.',
        statusCode: 0,
      );
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Terjadi kesalahan sistem: $e',
        statusCode: 500,
      );
    } finally {
      _closeIfOwned(client);
    }
  }

  static Future<ApiResponse<dynamic>> put(
    String endpoint, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    final client = _client();
    try {
      final uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      final response = await client
          .put(
            uri,
            headers: _buildHeaders(auth: auth),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 25));
      return _handleResponse(response, auth: auth);
    } on TimeoutException {
      return ApiResponse(
        success: false,
        message:
            'Server belum merespons. Permintaan mungkin sudah diproses; periksa hasil sebelum mengirim ulang.',
        statusCode: 0,
      );
    } on SocketException {
      return ApiResponse(
        success: false,
        message: 'Koneksi internet bermasalah. Periksa koneksi Anda.',
        statusCode: 0,
      );
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Terjadi kesalahan sistem: $e',
        statusCode: 500,
      );
    } finally {
      _closeIfOwned(client);
    }
  }

  static Future<ApiResponse<dynamic>> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    final client = _client();
    try {
      final uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      final response = await client
          .patch(
            uri,
            headers: _buildHeaders(auth: auth),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 25));
      return _handleResponse(response, auth: auth);
    } on TimeoutException {
      return ApiResponse(
        success: false,
        message:
            'Server belum merespons. Permintaan mungkin sudah diproses; periksa hasil sebelum mengirim ulang.',
        statusCode: 0,
      );
    } on SocketException {
      return ApiResponse(
        success: false,
        message: 'Koneksi internet bermasalah. Periksa koneksi Anda.',
        statusCode: 0,
      );
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Terjadi kesalahan sistem: $e',
        statusCode: 500,
      );
    } finally {
      _closeIfOwned(client);
    }
  }

  /// Sends a `multipart/form-data` request without JSON Content-Type header.
  /// Pass [methodOverride] (e.g. `'PUT'` or `'PATCH'`) when updating with files.
  static Future<ApiResponse<dynamic>> multipart(
    String endpoint, {
    Map<String, String> fields = const {},
    List<MultipartFileData> files = const [],
    String? methodOverride,
    bool auth = true,
    Duration timeout = const Duration(seconds: 60),
  }) async {
    final client = _client();
    try {
      final uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(
        _buildHeaders(auth: auth, jsonContentType: false),
      );
      request.fields.addAll(fields);
      if (methodOverride != null && methodOverride.trim().isNotEmpty) {
        request.fields['_method'] = methodOverride.trim().toUpperCase();
      }
      for (final file in files) {
        request.files.add(
          http.MultipartFile.fromBytes(
            file.field,
            file.bytes,
            filename: file.filename,
          ),
        );
      }
      final streamed = await client.send(request).timeout(timeout);
      final response = await http.Response.fromStream(streamed);
      return _handleResponse(response, auth: auth);
    } on TimeoutException {
      return ApiResponse(
        success: false,
        message:
            'Unggahan melampaui batas waktu. Periksa koneksi lalu coba lagi.',
        statusCode: 0,
      );
    } on SocketException {
      return ApiResponse(
        success: false,
        message: 'Koneksi internet bermasalah. Periksa koneksi Anda.',
        statusCode: 0,
      );
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Terjadi kesalahan saat mengunggah berkas: $e',
        statusCode: 500,
      );
    } finally {
      _closeIfOwned(client);
    }
  }

  /// Fetches binary or SVG payloads such as Excel templates, exports, and SVG previews.
  static Future<ApiBinaryResponse> getBytes(
    String endpoint, {
    Map<String, String>? queryParams,
    bool auth = true,
    String accept = '*/*',
    Duration timeout = const Duration(seconds: 40),
  }) async {
    final client = _client();
    try {
      var uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      if (queryParams != null && queryParams.isNotEmpty) {
        uri = uri.replace(queryParameters: queryParams);
      }
      final response = await client
          .get(
            uri,
            headers: _buildHeaders(
              auth: auth,
              jsonContentType: false,
              accept: accept,
            ),
          )
          .timeout(timeout);

      if (auth && response.statusCode == 401) {
        StorageService.clearAuth();
        if (Get.currentRoute != Routes.LOGIN) {
          Get.offAllNamed(Routes.LOGIN);
        }
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final contentDisposition = response.headers['content-disposition'];
        String? filename;
        if (contentDisposition != null) {
          final match = RegExp(
            r'''filename\*?=(?:UTF-8'')?"?([^";\r\n]+)"?''',
            caseSensitive: false,
          ).firstMatch(contentDisposition);
          if (match != null) {
            filename = Uri.decodeComponent(match.group(1)!.trim());
          }
        }
        return ApiBinaryResponse(
          success: true,
          bytes: response.bodyBytes,
          contentType: response.headers['content-type'],
          filename: filename,
          statusCode: response.statusCode,
        );
      }

      String? errorMsg;
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['message'] != null) {
          errorMsg = decoded['message'].toString();
        }
      } catch (_) {}

      return ApiBinaryResponse(
        success: false,
        message: errorMsg ?? 'Gagal mengunduh berkas (Kode: ${response.statusCode})',
        statusCode: response.statusCode,
      );
    } on TimeoutException {
      return const ApiBinaryResponse(
        success: false,
        message: 'Server belum merespons saat mengunduh berkas. Coba lagi.',
        statusCode: 0,
      );
    } on SocketException {
      return const ApiBinaryResponse(
        success: false,
        message: 'Koneksi internet bermasalah. Periksa koneksi Anda.',
        statusCode: 0,
      );
    } catch (e) {
      return ApiBinaryResponse(
        success: false,
        message: 'Terjadi kesalahan saat mengunduh berkas: $e',
        statusCode: 500,
      );
    } finally {
      _closeIfOwned(client);
    }
  }

  static Future<ApiResponse<dynamic>> delete(
    String endpoint, {
    bool auth = true,
  }) async {
    final client = _client();
    try {
      final uri = Uri.parse('${ApiConstants.baseUrl}$endpoint');
      final response = await client
          .delete(uri, headers: _buildHeaders(auth: auth))
          .timeout(const Duration(seconds: 25));
      return _handleResponse(response, auth: auth);
    } on TimeoutException {
      return ApiResponse(
        success: false,
        message: 'Server belum merespons. Silakan coba lagi.',
        statusCode: 0,
      );
    } on SocketException {
      return ApiResponse(
        success: false,
        message: 'Koneksi internet bermasalah. Periksa koneksi Anda.',
        statusCode: 0,
      );
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Terjadi kesalahan sistem: $e',
        statusCode: 500,
      );
    } finally {
      _closeIfOwned(client);
    }
  }

  static DateTime? _extractServerTime(
    http.Response response,
    dynamic decoded,
  ) {
    const keys = ['server_time', 'current_time', 'server_now', 'now', 'timestamp'];
    if (decoded is Map) {
      final inner = decoded['data'];
      if (inner is Map) {
        for (final key in keys) {
          final parsed = parseApiDateTime(inner[key]);
          if (parsed != null) return parsed;
        }
      }
      for (final key in keys) {
        final parsed = parseApiDateTime(decoded[key]);
        if (parsed != null) return parsed;
      }
    }
    String? dateHeader = response.headers['date'];
    if (dateHeader == null) {
      for (final entry in response.headers.entries) {
        if (entry.key.toLowerCase() == 'date') {
          dateHeader = entry.value;
          break;
        }
      }
    }
    return parseHttpDateHeader(dateHeader);
  }

  static ApiResponse<dynamic> _handleResponse(
    http.Response response, {
    required bool auth,
  }) {
    if (auth && response.statusCode == 401) {
      StorageService.clearAuth();
      if (Get.currentRoute != Routes.LOGIN) {
        Get.offAllNamed(Routes.LOGIN);
      }
    }
    final headerServerTime = _extractServerTime(response, null);
    try {
      final decoded = jsonDecode(response.body);
      final serverTime = _extractServerTime(response, decoded) ?? headerServerTime;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return ApiResponse(
          success: decoded is Map && decoded.containsKey('success')
              ? decoded['success'] == true
              : true,
          message: decoded is Map ? decoded['message']?.toString() : null,
          data: decoded is Map && decoded.containsKey('data')
              ? decoded['data']
              : decoded,
          statusCode: response.statusCode,
          serverTime: serverTime,
        );
      } else {
        String? errorMsg;
        final fieldErrors = <String, List<String>>{};
        if (decoded is Map) {
          if (decoded['errors'] is Map) {
            final errorsMap = decoded['errors'] as Map;
            final errorList = <String>[];
            errorsMap.forEach((key, value) {
              final k = key.toString();
              if (value is List) {
                final messages = value.map((e) => e.toString()).toList();
                fieldErrors[k] = messages;
                errorList.addAll(messages);
              } else {
                final msg = value.toString();
                fieldErrors[k] = [msg];
                errorList.add(msg);
              }
            });
            if (errorList.isNotEmpty) {
              errorMsg = errorList.join('\n');
            }
          }
          errorMsg ??= decoded['message']?.toString();
        }

        if (errorMsg != null) {
          if (errorMsg.contains('users.nim') ||
              errorMsg.contains('UNIQUE constraint failed: users.nim')) {
            errorMsg =
                'NIM ini sudah terdaftar. Silakan gunakan NIM lain atau masuk ke akun Anda.';
          } else if (errorMsg.contains('users.email') ||
              errorMsg.contains('UNIQUE constraint failed: users.email')) {
            errorMsg =
                'Email ini sudah terdaftar. Silakan masuk menggunakan akun Anda.';
          } else if (errorMsg.contains('SQLSTATE')) {
            errorMsg =
                'Terjadi kendala pada basis data server. Silakan coba beberapa saat lagi.';
          }
        }

        return ApiResponse(
          success: false,
          message:
              errorMsg ?? 'Permintaan gagal (Kode: ${response.statusCode})',
          data: decoded,
          statusCode: response.statusCode,
          serverTime: serverTime,
          fieldErrors: fieldErrors,
        );
      }
    } catch (_) {
      return ApiResponse(
        success: false,
        message: 'Respon server tidak valid.',
        statusCode: response.statusCode,
        isMalformed: true,
        serverTime: headerServerTime,
      );
    }
  }
}
