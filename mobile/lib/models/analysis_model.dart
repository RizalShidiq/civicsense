class AnalysisModel {
  final String id;
  final String imagePath;
  final String imageType;
  final DateTime timestamp;
  final String language;
  
  // Analysis Results
  final String? contextualDescription;
  final List<ObjectIdentification>? objects;
  final List<PersonRecognition>? persons;
  final TechnicalDetails? technical;
  final HistoricalContext? historical;
  final List<EntityRelationship>? relationships;
  
  // Metadata
  final MetadataModel? metadata;
  
  // Notes
  final String? userNotes;
  
  // Sync
  final String syncStatus;
  final DateTime? syncedAt;

  AnalysisModel({
    required this.id,
    required this.imagePath,
    required this.imageType,
    required this.timestamp,
    required this.language,
    this.contextualDescription,
    this.objects,
    this.persons,
    this.technical,
    this.historical,
    this.relationships,
    this.metadata,
    this.userNotes,
    this.syncStatus = 'pending',
    this.syncedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'image_path': imagePath,
      'image_type': imageType,
      'timestamp': timestamp.toIso8601String(),
      'language': language,
      'contextual_description': contextualDescription,
      'objects': objects?.map((e) => e.toJson()).toList(),
      'persons': persons?.map((e) => e.toJson()).toList(),
      'technical': technical?.toJson(),
      'historical': historical?.toJson(),
      'relationships': relationships?.map((e) => e.toJson()).toList(),
      'metadata': metadata?.toJson(),
      'user_notes': userNotes,
      'sync_status': syncStatus,
      'synced_at': syncedAt?.toIso8601String(),
    };
  }

  factory AnalysisModel.fromJson(Map<String, dynamic> json) {
    return AnalysisModel(
      id: (json['id'] as String?) ?? '',
      imagePath: (json['image_path'] as String?) ?? '',
      imageType: (json['image_type'] as String?) ?? 'image',
      timestamp: DateTime.parse(json['timestamp'].toString()),
      language: (json['language'] as String?) ?? 'en',
      contextualDescription: json['contextual_description'] as String?,
      objects: json['objects'] is List
          ? (json['objects'] as List<dynamic>)
              .whereType<Map<dynamic, dynamic>>()
              .map((e) => ObjectIdentification.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : null,
      persons: json['persons'] is List
          ? (json['persons'] as List<dynamic>)
              .whereType<Map<dynamic, dynamic>>()
              .map((e) => PersonRecognition.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : null,
      technical: json['technical'] is Map
          ? TechnicalDetails.fromJson(Map<String, dynamic>.from(json['technical'] as Map<dynamic, dynamic>))
          : null,
      historical: json['historical'] is Map
          ? HistoricalContext.fromJson(Map<String, dynamic>.from(json['historical'] as Map<dynamic, dynamic>))
          : null,
      relationships: json['relationships'] is List
          ? (json['relationships'] as List<dynamic>)
              .whereType<Map<dynamic, dynamic>>()
              .map((e) => EntityRelationship.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : null,
      metadata: json['metadata'] is Map
          ? MetadataModel.fromJson(Map<String, dynamic>.from(json['metadata'] as Map<dynamic, dynamic>))
          : null,
      userNotes: json['user_notes'] as String?,
      syncStatus: (json['sync_status'] as String?) ?? 'pending',
      syncedAt: json['synced_at'] != null ? DateTime.tryParse(json['synced_at'].toString()) : null,
    );
  }

  AnalysisModel copyWith({
    String? id,
    String? imagePath,
    String? imageType,
    DateTime? timestamp,
    String? language,
    String? contextualDescription,
    List<ObjectIdentification>? objects,
    List<PersonRecognition>? persons,
    TechnicalDetails? technical,
    HistoricalContext? historical,
    List<EntityRelationship>? relationships,
    MetadataModel? metadata,
    String? userNotes,
    String? syncStatus,
    DateTime? syncedAt,
  }) {
    return AnalysisModel(
      id: id ?? this.id,
      imagePath: imagePath ?? this.imagePath,
      imageType: imageType ?? this.imageType,
      timestamp: timestamp ?? this.timestamp,
      language: language ?? this.language,
      contextualDescription: contextualDescription ?? this.contextualDescription,
      objects: objects ?? this.objects,
      persons: persons ?? this.persons,
      technical: technical ?? this.technical,
      historical: historical ?? this.historical,
      relationships: relationships ?? this.relationships,
      metadata: metadata ?? this.metadata,
      userNotes: userNotes ?? this.userNotes,
      syncStatus: syncStatus ?? this.syncStatus,
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }
}

// Object Identification
class ObjectIdentification {
  final String name;
  final String description;
  final double confidence;
  final String? category;

  ObjectIdentification({
    required this.name,
    required this.description,
    required this.confidence,
    this.category,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'confidence': confidence,
      'category': category,
    };
  }

  factory ObjectIdentification.fromJson(Map<String, dynamic> json) {
    return ObjectIdentification(
      name: (json['name'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      confidence: ((json['confidence'] as num?) ?? 0.0).toDouble(),
      category: json['category'] as String?,
    );
  }
}

// Person Recognition
class PersonRecognition {
  final String name;
  final String position;
  final String affiliation;
  final String biography;
  final double confidence;

  PersonRecognition({
    required this.name,
    required this.position,
    required this.affiliation,
    required this.biography,
    required this.confidence,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'position': position,
      'affiliation': affiliation,
      'biography': biography,
      'confidence': confidence,
    };
  }

  factory PersonRecognition.fromJson(Map<String, dynamic> json) {
    return PersonRecognition(
      name: (json['name'] as String?) ?? '',
      position: (json['position'] as String?) ?? '',
      affiliation: (json['affiliation'] as String?) ?? '',
      biography: (json['biography'] as String?) ?? '',
      confidence: ((json['confidence'] as num?) ?? 0.0).toDouble(),
    );
  }
}

// Technical Details
class TechnicalDetails {
  final String model;
  final String manufacturer;
  final String yearOfProduction;
  final String specifications;
  final String commonUsage;

  TechnicalDetails({
    required this.model,
    required this.manufacturer,
    required this.yearOfProduction,
    required this.specifications,
    required this.commonUsage,
  });

  Map<String, dynamic> toJson() {
    return {
      'model': model,
      'manufacturer': manufacturer,
      'year_of_production': yearOfProduction,
      'specifications': specifications,
      'common_usage': commonUsage,
    };
  }

  factory TechnicalDetails.fromJson(Map<String, dynamic> json) {
    return TechnicalDetails(
      model: (json['model'] as String?) ?? '',
      manufacturer: (json['manufacturer'] as String?) ?? '',
      yearOfProduction: (json['year_of_production'] as String?) ?? '',
      specifications: (json['specifications'] as String?) ?? '',
      commonUsage: (json['common_usage'] as String?) ?? '',
    );
  }
}

// Historical Context
class HistoricalContext {
  final String era;
  final String historicalSignificance;
  final String relatedEvents;
  final String culturalContext;

  HistoricalContext({
    required this.era,
    required this.historicalSignificance,
    required this.relatedEvents,
    required this.culturalContext,
  });

  Map<String, dynamic> toJson() {
    return {
      'era': era,
      'historical_significance': historicalSignificance,
      'related_events': relatedEvents,
      'cultural_context': culturalContext,
    };
  }

  factory HistoricalContext.fromJson(Map<String, dynamic> json) {
    return HistoricalContext(
      era: (json['era'] as String?) ?? '',
      historicalSignificance: (json['historical_significance'] as String?) ?? '',
      relatedEvents: (json['related_events'] as String?) ?? '',
      culturalContext: (json['cultural_context'] as String?) ?? '',
    );
  }
}

// Entity Relationship
class EntityRelationship {
  final String entity1;
  final String entity2;
  final String relationshipType;
  final String description;

  EntityRelationship({
    required this.entity1,
    required this.entity2,
    required this.relationshipType,
    required this.description,
  });

  Map<String, dynamic> toJson() {
    return {
      'entity1': entity1,
      'entity2': entity2,
      'relationship_type': relationshipType,
      'description': description,
    };
  }

  factory EntityRelationship.fromJson(Map<String, dynamic> json) {
    return EntityRelationship(
      entity1: (json['entity1'] as String?) ?? '',
      entity2: (json['entity2'] as String?) ?? '',
      relationshipType: (json['relationship_type'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
    );
  }
}

// Metadata Model
class MetadataModel {
  final double? latitude;
  final double? longitude;
  final String? address;
  final DateTime timestamp;
  final String deviceInfo;

  MetadataModel({
    this.latitude,
    this.longitude,
    this.address,
    required this.timestamp,
    required this.deviceInfo,
  });

  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'timestamp': timestamp.toIso8601String(),
      'device_info': deviceInfo,
    };
  }

  factory MetadataModel.fromJson(Map<String, dynamic> json) {
    return MetadataModel(
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      address: json['address'] as String?,
      timestamp: DateTime.parse(json['timestamp'].toString()),
      deviceInfo: (json['device_info'] as String?) ?? '',
    );
  }
}