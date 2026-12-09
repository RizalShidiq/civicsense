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
      id: json['id'] ?? '',
      imagePath: json['image_path'] ?? '',
      imageType: json['image_type'] ?? 'image',
      timestamp: DateTime.parse(json['timestamp']),
      language: json['language'] ?? 'en',
      contextualDescription: json['contextual_description'],
      objects: json['objects'] != null
          ? (json['objects'] as List).map((e) => ObjectIdentification.fromJson(e)).toList()
          : null,
      persons: json['persons'] != null
          ? (json['persons'] as List).map((e) => PersonRecognition.fromJson(e)).toList()
          : null,
      technical: json['technical'] != null ? TechnicalDetails.fromJson(json['technical']) : null,
      historical: json['historical'] != null ? HistoricalContext.fromJson(json['historical']) : null,
      relationships: json['relationships'] != null
          ? (json['relationships'] as List).map((e) => EntityRelationship.fromJson(e)).toList()
          : null,
      metadata: json['metadata'] != null ? MetadataModel.fromJson(json['metadata']) : null,
      userNotes: json['user_notes'],
      syncStatus: json['sync_status'] ?? 'pending',
      syncedAt: json['synced_at'] != null ? DateTime.parse(json['synced_at']) : null,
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
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      confidence: (json['confidence'] ?? 0.0).toDouble(),
      category: json['category'],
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
      name: json['name'] ?? '',
      position: json['position'] ?? '',
      affiliation: json['affiliation'] ?? '',
      biography: json['biography'] ?? '',
      confidence: (json['confidence'] ?? 0.0).toDouble(),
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
      model: json['model'] ?? '',
      manufacturer: json['manufacturer'] ?? '',
      yearOfProduction: json['year_of_production'] ?? '',
      specifications: json['specifications'] ?? '',
      commonUsage: json['common_usage'] ?? '',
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
      era: json['era'] ?? '',
      historicalSignificance: json['historical_significance'] ?? '',
      relatedEvents: json['related_events'] ?? '',
      culturalContext: json['cultural_context'] ?? '',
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
      entity1: json['entity1'] ?? '',
      entity2: json['entity2'] ?? '',
      relationshipType: json['relationship_type'] ?? '',
      description: json['description'] ?? '',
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
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      address: json['address'],
      timestamp: DateTime.parse(json['timestamp']),
      deviceInfo: json['device_info'] ?? '',
    );
  }
}