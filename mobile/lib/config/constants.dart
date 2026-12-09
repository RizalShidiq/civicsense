class AppConstants {
  // App Info
  static const String appName = 'CivicSense';
  static const String appVersion = '8.5.9';
  static const String packageName = 'com.civicsense.app';
  
  // Storage Keys
  static const String keyLanguage = 'app_language';
  static const String keyFirstLaunch = 'first_launch';
  static const String keyUserId = 'user_id';
  static const String keyUserName = 'user_name';
  static const String keyLastSync = 'last_sync';
  static const String keyOfflineQueue = 'offline_queue';
  static const String keyAnalysisHistory = 'analysis_history';
  static const String keyNotes = 'notes_storage';
  
  // Language Codes
  static const String langEnglish = 'en';
  static const String langIndonesian = 'id';
  static const String langJapanese = 'ja';
  static const String langChinese = 'zh';
  
  // Analysis Types
  static const String analysisObjectIdentification = 'object_identification';
  static const String analysisPersonRecognition = 'person_recognition';
  static const String analysisTechnicalDetails = 'technical_details';
  static const String analysisHistoricalContext = 'historical_context';
  static const String analysisEntityRelationships = 'entity_relationships';
  
  // File Types
  static const String fileTypeImage = 'image';
  static const String fileTypeVideo = 'video';
  
  // Sync Status
  static const String syncStatusPending = 'pending';
  static const String syncStatusSyncing = 'syncing';
  static const String syncStatusComplete = 'complete';
  static const String syncStatusFailed = 'failed';
  
  // Permissions
  static const List<String> requiredPermissions = [
    'camera',
    'location',
    'storage',
    'photos',
  ];
}