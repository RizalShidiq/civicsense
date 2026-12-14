class MaintenanceModel {
  final bool isActive;
  final String message;
  final String? startTime;
  final String? endTime;
  final String maintenanceType;
  final bool bypassEnabled;
  final String? bypassPin;
  final ContactInfo? contactInfo;

  MaintenanceModel({
    required this.isActive,
    required this.message,
    this.startTime,
    this.endTime,
    this.maintenanceType = 'scheduled',
    this.bypassEnabled = false,
    this.bypassPin,
    this.contactInfo,
  });

  factory MaintenanceModel.fromJson(Map<String, dynamic> json) {
    return MaintenanceModel(
      isActive: (json['is_active'] as bool?) ?? false,
      message: (json['message'] as String?) ?? 'App is under maintenance',
      startTime: json['start_time'] as String?,
      endTime: json['end_time'] as String?,
      maintenanceType: (json['maintenance_type'] as String?) ?? 'scheduled',
      bypassEnabled: (json['bypass_enabled'] as bool?) ?? false,
      bypassPin: json['bypass_pin'] as String?,
      contactInfo: json['contact_info'] is Map
          ? ContactInfo.fromJson(
              Map<String, dynamic>.from(json['contact_info'] as Map<dynamic, dynamic>),
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'is_active': isActive,
      'message': message,
      'start_time': startTime,
      'end_time': endTime,
      'maintenance_type': maintenanceType,
      'bypass_enabled': bypassEnabled,
      'bypass_pin': bypassPin,
      'contact_info': contactInfo?.toJson(),
    };
  }
}

class ContactInfo {
  final String? email;
  final String? phone;

  ContactInfo({this.email, this.phone});

  factory ContactInfo.fromJson(Map<String, dynamic> json) {
    return ContactInfo(
      email: json['email'] as String?,
      phone: json['phone'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'phone': phone,
    };
  }
}