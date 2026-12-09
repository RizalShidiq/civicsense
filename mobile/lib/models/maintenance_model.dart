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
      isActive: json['is_active'] ?? false,
      message: json['message'] ?? 'App is under maintenance',
      startTime: json['start_time'],
      endTime: json['end_time'],
      maintenanceType: json['maintenance_type'] ?? 'scheduled',
      bypassEnabled: json['bypass_enabled'] ?? false,
      bypassPin: json['bypass_pin'],
      contactInfo: json['contact_info'] != null 
          ? ContactInfo.fromJson(json['contact_info']) 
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
      email: json['email'],
      phone: json['phone'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'phone': phone,
    };
  }
}