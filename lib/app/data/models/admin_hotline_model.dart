int _hlInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString().trim() ?? '') ?? 0;
}

String? _hlOpt(dynamic value) {
  final s = value?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

class AdminHotlineModel {
  final int id;
  final String name;
  final String category;
  final String phoneNumber;
  final String? whatsappNumber;
  final String? address;
  final String operatingHours;
  final String? description;
  final bool isVerifiedPhone;
  final String? telHref;
  final bool isVerifiedWhatsapp;
  final String? whatsappHref;
  final String? createdAt;
  final String? updatedAt;

  const AdminHotlineModel({
    required this.id,
    required this.name,
    required this.category,
    required this.phoneNumber,
    this.whatsappNumber,
    this.address,
    this.operatingHours = '24 Jam',
    this.description,
    this.isVerifiedPhone = false,
    this.telHref,
    this.isVerifiedWhatsapp = false,
    this.whatsappHref,
    this.createdAt,
    this.updatedAt,
  });

  factory AdminHotlineModel.fromJson(Map<String, dynamic> json) {
    return AdminHotlineModel(
      id: _hlInt(json['id']),
      name: (json['name'] ?? '').toString().trim(),
      category: (json['category'] ?? '').toString().trim(),
      phoneNumber: (json['phone_number'] ?? '').toString().trim(),
      whatsappNumber: _hlOpt(json['whatsapp_number']),
      address: _hlOpt(json['address']),
      operatingHours: _hlOpt(json['operating_hours']) ?? '24 Jam',
      description: _hlOpt(json['description']),
      isVerifiedPhone: json['is_verified_phone'] == true,
      telHref: _hlOpt(json['tel_href']),
      isVerifiedWhatsapp: json['is_verified_whatsapp'] == true,
      whatsappHref: _hlOpt(json['whatsapp_href']),
      createdAt: _hlOpt(json['created_at']),
      updatedAt: _hlOpt(json['updated_at']),
    );
  }
}

class AdminHotlineSummary {
  final int totalHotlines;
  final int verifiedPhoneCount;
  final int verifiedWhatsappCount;

  const AdminHotlineSummary({
    this.totalHotlines = 0,
    this.verifiedPhoneCount = 0,
    this.verifiedWhatsappCount = 0,
  });

  factory AdminHotlineSummary.fromJson(Map<String, dynamic> json) {
    return AdminHotlineSummary(
      totalHotlines: _hlInt(json['total_hotlines']),
      verifiedPhoneCount: _hlInt(json['verified_phone_count']),
      verifiedWhatsappCount: _hlInt(json['verified_whatsapp_count']),
    );
  }
}
