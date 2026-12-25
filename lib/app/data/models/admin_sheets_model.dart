int _shInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString().trim() ?? '') ?? 0;
}

int? _shNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim());
}

double? _shNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim());
}

String? _shOpt(dynamic value) {
  final s = value?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

class AdminSheetsSummary {
  final int totalSyncCount;
  final int successSyncCount;

  const AdminSheetsSummary({
    this.totalSyncCount = 0,
    this.successSyncCount = 0,
  });

  int get failedSyncCount =>
      (totalSyncCount - successSyncCount).clamp(0, totalSyncCount);

  factory AdminSheetsSummary.fromJson(Map<String, dynamic> json) {
    return AdminSheetsSummary(
      totalSyncCount: _shInt(json['total_sync_count']),
      successSyncCount: _shInt(json['success_sync_count']),
    );
  }
}

class AdminSyncLogUser {
  final int id;
  final String name;
  final String? nim;
  final String? email;

  const AdminSyncLogUser({
    required this.id,
    required this.name,
    this.nim,
    this.email,
  });

  factory AdminSyncLogUser.fromJson(Map<String, dynamic> json) {
    return AdminSyncLogUser(
      id: _shInt(json['id']),
      name: (json['name'] ?? '').toString().trim(),
      nim: _shOpt(json['nim']),
      email: _shOpt(json['email']),
    );
  }
}

class AdminSyncLog {
  final int id;
  final int? userId;
  final String eventType;
  final String? studentIdentifier;
  final String? fakultasProdi;
  final Map<String, dynamic> payloadData;
  final String syncStatus;
  final String? sheetRange;
  final String? syncedAt;
  final AdminSyncLogUser? user;

  const AdminSyncLog({
    required this.id,
    this.userId,
    required this.eventType,
    this.studentIdentifier,
    this.fakultasProdi,
    this.payloadData = const {},
    required this.syncStatus,
    this.sheetRange,
    this.syncedAt,
    this.user,
  });

  bool get isSuccess => syncStatus.toLowerCase() == 'success';

  factory AdminSyncLog.fromJson(Map<String, dynamic> json) {
    final payload = json['payload_data'];
    final userMap = json['user'];
    return AdminSyncLog(
      id: _shInt(json['id']),
      userId: _shNullableInt(json['user_id']),
      eventType: (json['event_type'] ?? '').toString().trim(),
      studentIdentifier: _shOpt(json['student_identifier']),
      fakultasProdi: _shOpt(json['fakultas_prodi']),
      payloadData: payload is Map
          ? Map<String, dynamic>.from(payload)
          : const {},
      syncStatus: (json['sync_status'] ?? 'unknown').toString().trim(),
      sheetRange: _shOpt(json['sheet_range']),
      syncedAt: _shOpt(json['synced_at']),
      user: userMap is Map
          ? AdminSyncLogUser.fromJson(Map<String, dynamic>.from(userMap))
          : null,
    );
  }
}

class AdminRespondenItem {
  final int userId;
  final String? nim;
  final String namaInisial;
  final int? usia;
  final String? gender;
  final String? agama;
  final String? prodi;
  final String? fakultas;
  final String? pendidikanTerakhir;
  final double? skorPretest;
  final double? skorPosttest;
  final double? nGain;
  final String status;

  const AdminRespondenItem({
    required this.userId,
    this.nim,
    required this.namaInisial,
    this.usia,
    this.gender,
    this.agama,
    this.prodi,
    this.fakultas,
    this.pendidikanTerakhir,
    this.skorPretest,
    this.skorPosttest,
    this.nGain,
    required this.status,
  });

  factory AdminRespondenItem.fromJson(Map<String, dynamic> json) {
    return AdminRespondenItem(
      userId: _shInt(json['user_id']),
      nim: _shOpt(json['nim']),
      namaInisial: (json['nama_inisial'] ?? '-').toString().trim(),
      usia: _shNullableInt(json['usia']),
      gender: _shOpt(json['gender']),
      agama: _shOpt(json['agama']),
      prodi: _shOpt(json['prodi']),
      fakultas: _shOpt(json['fakultas']),
      pendidikanTerakhir: _shOpt(json['pendidikan_terakhir']),
      skorPretest: _shNullableDouble(json['skor_pretest']),
      skorPosttest: _shNullableDouble(json['skor_posttest']),
      nGain: _shNullableDouble(json['n_gain']),
      status: (json['status'] ?? 'Belum Mulai').toString().trim(),
    );
  }
}

class AdminSheetsResponse {
  final AdminSheetsSummary summary;
  final List<AdminSyncLog> syncLogs;
  final List<AdminRespondenItem> respondenData;

  const AdminSheetsResponse({
    this.summary = const AdminSheetsSummary(),
    this.syncLogs = const [],
    this.respondenData = const [],
  });

  factory AdminSheetsResponse.fromJson(Map<String, dynamic> json) {
    final summaryRaw = json['summary'];
    final logsRaw = json['sync_logs'];
    final respRaw = json['responden_data'];

    return AdminSheetsResponse(
      summary: summaryRaw is Map
          ? AdminSheetsSummary.fromJson(Map<String, dynamic>.from(summaryRaw))
          : const AdminSheetsSummary(),
      syncLogs: logsRaw is List
          ? logsRaw
                .whereType<Map>()
                .map((e) => AdminSyncLog.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
      respondenData: respRaw is List
          ? respRaw
                .whereType<Map>()
                .map(
                  (e) =>
                      AdminRespondenItem.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const [],
    );
  }
}
