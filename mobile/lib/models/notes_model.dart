class NotesModel {
  final String id;
  final String analysisId;
  final String content;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String syncStatus;

  NotesModel({
    required this.id,
    required this.analysisId,
    required this.content,
    required this.createdAt,
    this.updatedAt,
    this.syncStatus = 'pending',
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'analysis_id': analysisId,
      'content': content,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'sync_status': syncStatus,
    };
  }

  factory NotesModel.fromJson(Map<String, dynamic> json) {
    return NotesModel(
      id: json['id'] ?? '',
      analysisId: json['analysis_id'] ?? '',
      content: json['content'] ?? '',
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null,
      syncStatus: json['sync_status'] ?? 'pending',
    );
  }

  NotesModel copyWith({
    String? id,
    String? analysisId,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? syncStatus,
  }) {
    return NotesModel(
      id: id ?? this.id,
      analysisId: analysisId ?? this.analysisId,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}