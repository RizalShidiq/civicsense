class ApiKeyModel {
  final String id;
  final String name;
  final String key;
  final String provider;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? lastUsed;

  ApiKeyModel({
    required this.id,
    required this.name,
    required this.key,
    this.provider = 'gemini',
    this.isActive = false,
    required this.createdAt,
    this.lastUsed,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'key': key,
      'provider': provider,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'last_used': lastUsed?.toIso8601String(),
    };
  }

  factory ApiKeyModel.fromJson(Map<String, dynamic> json) {
    return ApiKeyModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      key: json['key'] ?? '',
      provider: json['provider'] ?? 'gemini',
      isActive: json['is_active'] ?? false,
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
      lastUsed: json['last_used'] != null ? DateTime.parse(json['last_used']) : null,
    );
  }

  ApiKeyModel copyWith({
    String? id,
    String? name,
    String? key,
    String? provider,
    bool? isActive,
    DateTime? createdAt,
    DateTime? lastUsed,
  }) {
    return ApiKeyModel(
      id: id ?? this.id,
      name: name ?? this.name,
      key: key ?? this.key,
      provider: provider ?? this.provider,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      lastUsed: lastUsed ?? this.lastUsed,
    );
  }
}