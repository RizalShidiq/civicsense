import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  static final Map<String, Map<String, String>> _localizedValues = {
    'en': {
      // App Info
      'app_name': 'CivicSense',
      'app_tagline': 'Visual AI-Powered Civic Intelligence Platform',
      
      // Language Selection
      'select_language': 'Select Language',
      'language_instruction': 'Choose your preferred language',
      'continue': 'Continue',
      
      // Common
      'loading': 'Loading...',
      'error': 'Error',
      'success': 'Success',
      'cancel': 'Cancel',
      'ok': 'OK',
      'save': 'Save',
      'delete': 'Delete',
      'edit': 'Edit',
      'done': 'Done',
      'back': 'Back',
      'next': 'Next',
      'skip': 'Skip',
      'retry': 'Retry',
      'close': 'Close',
      
      // Camera Screen
      'camera_title': 'CivicSense',
      'take_photo': 'Take Photo',
      'record_video': 'Record Video',
      'gallery': 'Gallery',
      'flash': 'Flash',
      'switch_camera': 'Switch Camera',
      'analyzing': 'Analyzing...',
      
      // Analysis Screen
      'analysis_results': 'Analysis Results',
      'object_identification': 'Object Identification',
      'person_recognition': 'Person Recognition',
      'technical_details': 'Technical Details',
      'historical_context': 'Historical Context',
      'contextual_description': 'Contextual Description',
      'entity_relationships': 'Entity Relationships',
      'add_notes': 'Add Notes',
      'save_analysis': 'Save Analysis',
      
      // Notes
      'notes_title': 'Quick Notes',
      'enter_notes': 'Enter your notes here...',
      'notes_saved': 'Notes saved successfully',
      
      // Settings
      'settings': 'Settings',
      'language': 'Language',
      'change_language': 'Change Language',
      'about': 'About',
      'version': 'Version',
      'privacy_policy': 'Privacy Policy',
      'terms_of_service': 'Terms of Service',
      
      // Profile (Minimal)
      'profile': 'Profile',
      'profile_settings': 'Profile Settings',
      'logout': 'Logout',
      
      // Offline Mode
      'offline_mode': 'Offline Mode',
      'no_internet': 'No Internet Connection',
      'queued_for_sync': 'Queued for synchronization',
      'syncing': 'Syncing...',
      'sync_complete': 'Sync completed',
      
      // Metadata
      'metadata': 'Metadata',
      'location': 'Location',
      'date_time': 'Date & Time',
      'coordinates': 'Coordinates',
      
      // Errors
      'error_camera_permission': 'Camera permission is required',
      'error_location_permission': 'Location permission is required',
      'error_analysis_failed': 'Analysis failed. Please try again.',
      'error_save_failed': 'Failed to save. Please try again.',
      'error_network': 'Network error. Please check your connection.',
      'error_rate_limit': 'API rate limit exceeded. Please add your own Gemini API key in Settings > API Key Management.',
      'error_invalid_api_key': 'Invalid API key. Please add a valid Gemini API key in Settings > API Key Management.',
      'error_ai_response_format': 'AI response format is unexpected. Please try again.',
      'incomplete_response': 'Incomplete AI response received',
      'unidentified_object': 'Unidentified Object',
      'incomplete_description': 'Description was incomplete in AI response',

      // AI Analysis Types
      'ai_analyzing_image': 'AI is analyzing the image...',
      'ai_identifying_objects': 'Identifying objects and symbols...',
      'ai_recognizing_persons': 'Recognizing public figures...',
      'ai_analyzing_technical': 'Analyzing technical details...',
      'ai_analyzing_historical': 'Analyzing historical context...',
      'ai_finding_relationships': 'Finding entity relationships...',
    },
    
    'id': {
      // App Info
      'app_name': 'CivicSense',
      'app_tagline': 'Platform Intelijen Sipil Berbasis AI Visual',
      
      // Language Selection
      'select_language': 'Pilih Bahasa',
      'language_instruction': 'Pilih bahasa yang Anda inginkan',
      'continue': 'Lanjutkan',
      
      // Common
      'loading': 'Memuat...',
      'error': 'Kesalahan',
      'success': 'Berhasil',
      'cancel': 'Batal',
      'ok': 'OK',
      'save': 'Simpan',
      'delete': 'Hapus',
      'edit': 'Edit',
      'done': 'Selesai',
      'back': 'Kembali',
      'next': 'Berikutnya',
      'skip': 'Lewati',
      'retry': 'Coba Lagi',
      'close': 'Tutup',
      
      // Camera Screen
      'camera_title': 'CivicSense',
      'take_photo': 'Ambil Foto',
      'record_video': 'Rekam Video',
      'gallery': 'Galeri',
      'flash': 'Flash',
      'switch_camera': 'Ganti Kamera',
      'analyzing': 'Menganalisis...',
      
      // Analysis Screen
      'analysis_results': 'Hasil Analisis',
      'object_identification': 'Identifikasi Objek',
      'person_recognition': 'Pengenalan Orang',
      'technical_details': 'Detail Teknis',
      'historical_context': 'Konteks Sejarah',
      'contextual_description': 'Deskripsi Kontekstual',
      'entity_relationships': 'Hubungan Entitas',
      'add_notes': 'Tambah Catatan',
      'save_analysis': 'Simpan Analisis',
      
      // Notes
      'notes_title': 'Catatan Cepat',
      'enter_notes': 'Masukkan catatan Anda di sini...',
      'notes_saved': 'Catatan berhasil disimpan',
      
      // Settings
      'settings': 'Pengaturan',
      'language': 'Bahasa',
      'change_language': 'Ubah Bahasa',
      'about': 'Tentang',
      'version': 'Versi',
      'privacy_policy': 'Kebijakan Privasi',
      'terms_of_service': 'Syarat Layanan',
      
      // Profile (Minimal)
      'profile': 'Profil',
      'profile_settings': 'Pengaturan Profil',
      'logout': 'Keluar',
      
      // Offline Mode
      'offline_mode': 'Mode Offline',
      'no_internet': 'Tidak Ada Koneksi Internet',
      'queued_for_sync': 'Diantrekan untuk sinkronisasi',
      'syncing': 'Menyinkronkan...',
      'sync_complete': 'Sinkronisasi selesai',
      
      // Metadata
      'metadata': 'Metadata',
      'location': 'Lokasi',
      'date_time': 'Tanggal & Waktu',
      'coordinates': 'Koordinat',
      
      // Errors
      'error_camera_permission': 'Izin kamera diperlukan',
      'error_location_permission': 'Izin lokasi diperlukan',
      'error_analysis_failed': 'Analisis gagal. Silakan coba lagi.',
      'error_save_failed': 'Gagal menyimpan. Silakan coba lagi.',
      'error_network': 'Kesalahan jaringan. Periksa koneksi Anda.',
      'error_rate_limit': 'Batas API terlampaui. Silakan tambahkan kunci API Gemini Anda sendiri di Pengaturan > Manajemen Kunci API.',
      'error_invalid_api_key': 'Kunci API tidak valid. Silakan tambahkan kunci API Gemini yang valid di Pengaturan > Manajemen Kunci API.',
      'error_ai_response_format': 'Format respons AI tidak sesuai harapan. Silakan coba lagi.',
      'incomplete_response': 'Respons AI tidak lengkap diterima',
      'unidentified_object': 'Objek Tidak Teridentifikasi',
      'incomplete_description': 'Deskripsi tidak lengkap dalam respons AI',

      // AI Analysis Types
      'ai_analyzing_image': 'AI sedang menganalisis gambar...',
      'ai_identifying_objects': 'Mengidentifikasi objek dan simbol...',
      'ai_recognizing_persons': 'Mengenali tokoh publik...',
      'ai_analyzing_technical': 'Menganalisis detail teknis...',
      'ai_analyzing_historical': 'Menganalisis konteks sejarah...',
      'ai_finding_relationships': 'Mencari hubungan entitas...',
    },
    
    'ja': {
      // App Info
      'app_name': 'CivicSense',
      'app_tagline': 'ビジュアルAI搭載の市民インテリジェンスプラットフォーム',
      
      // Language Selection
      'select_language': '言語を選択',
      'language_instruction': 'ご希望の言語を選択してください',
      'continue': '続ける',
      
      // Common
      'loading': '読み込み中...',
      'error': 'エラー',
      'success': '成功',
      'cancel': 'キャンセル',
      'ok': 'OK',
      'save': '保存',
      'delete': '削除',
      'edit': '編集',
      'done': '完了',
      'back': '戻る',
      'next': '次へ',
      'skip': 'スキップ',
      'retry': '再試行',
      'close': '閉じる',
      
      // Camera Screen
      'camera_title': 'ビジュアル分析',
      'take_photo': '写真を撮る',
      'record_video': 'ビデオを録画',
      'gallery': 'ギャラリー',
      'flash': 'フラッシュ',
      'switch_camera': 'カメラを切り替え',
      'analyzing': '分析中...',
      
      // Analysis Screen
      'analysis_results': '分析結果',
      'object_identification': 'オブジェクト識別',
      'person_recognition': '人物認識',
      'technical_details': '技術的詳細',
      'historical_context': '歴史的背景',
      'contextual_description': 'コンテキスト説明',
      'entity_relationships': 'エンティティ関係',
      'add_notes': 'メモを追加',
      'save_analysis': '分析を保存',
      
      // Notes
      'notes_title': 'クイックメモ',
      'enter_notes': 'ここにメモを入力してください...',
      'notes_saved': 'メモが正常に保存されました',
      
      // Settings
      'settings': '設定',
      'language': '言語',
      'change_language': '言語を変更',
      'about': 'について',
      'version': 'バージョン',
      'privacy_policy': 'プライバシーポリシー',
      'terms_of_service': '利用規約',
      
      // Profile (Minimal)
      'profile': 'プロフィール',
      'profile_settings': 'プロフィール設定',
      'logout': 'ログアウト',
      
      // Offline Mode
      'offline_mode': 'オフラインモード',
      'no_internet': 'インターネット接続なし',
      'queued_for_sync': '同期のためにキューに入れられました',
      'syncing': '同期中...',
      'sync_complete': '同期完了',
      
      // Metadata
      'metadata': 'メタデータ',
      'location': '場所',
      'date_time': '日時',
      'coordinates': '座標',
      
      // Errors
      'error_camera_permission': 'カメラの許可が必要です',
      'error_location_permission': '位置情報の許可が必要です',
      'error_analysis_failed': '分析に失敗しました。もう一度お試しください。',
      'error_save_failed': '保存に失敗しました。もう一度お試しください。',
      'error_network': 'ネットワークエラー。接続を確認してください。',
      'error_rate_limit': 'APIレート制限を超えました。設定 > APIキー管理で独自のGemini APIキーを追加してください。',
      'error_invalid_api_key': '無効なAPIキーです。設定 > APIキー管理で有効なGemini APIキーを追加してください。',
      'error_ai_response_format': 'AI応答形式が予期しないものです。もう一度お試しください。',
      'incomplete_response': '不完全なAI応答が受信されました',
      'unidentified_object': '未識別オブジェクト',
      'incomplete_description': 'AI応答の説明が不完全でした',

      // AI Analysis Types
      'ai_analyzing_image': 'AIが画像を分析しています...',
      'ai_identifying_objects': 'オブジェクトとシンボルを識別しています...',
      'ai_recognizing_persons': '公人を認識しています...',
      'ai_analyzing_technical': '技術的詳細を分析しています...',
      'ai_analyzing_historical': '歴史的背景を分析しています...',
      'ai_finding_relationships': 'エンティティ関係を検索しています...',
    },
    
    'zh': {
      // App Info
      'app_name': 'CivicSense',
      'app_tagline': '視覺AI驅動的公民智能平台',
      
      // Language Selection
      'select_language': '選擇語言',
      'language_instruction': '選擇您偏好的語言',
      'continue': '繼續',
      
      // Common
      'loading': '載入中...',
      'error': '錯誤',
      'success': '成功',
      'cancel': '取消',
      'ok': '確定',
      'save': '保存',
      'delete': '刪除',
      'edit': '編輯',
      'done': '完成',
      'back': '返回',
      'next': '下一步',
      'skip': '跳過',
      'retry': '重試',
      'close': '關閉',
      
      // Camera Screen
      'camera_title': '視覺分析',
      'take_photo': '拍照',
      'record_video': '錄影',
      'gallery': '圖庫',
      'flash': '閃光燈',
      'switch_camera': '切換相機',
      'analyzing': '分析中...',
      
      // Analysis Screen
      'analysis_results': '分析結果',
      'object_identification': '物體識別',
      'person_recognition': '人物識別',
      'technical_details': '技術細節',
      'historical_context': '歷史背景',
      'contextual_description': '情境描述',
      'entity_relationships': '實體關係',
      'add_notes': '添加筆記',
      'save_analysis': '保存分析',
      
      // Notes
      'notes_title': '快速筆記',
      'enter_notes': '在此輸入您的筆記...',
      'notes_saved': '筆記已成功保存',
      
      // Settings
      'settings': '設置',
      'language': '語言',
      'change_language': '更改語言',
      'about': '關於',
      'version': '版本',
      'privacy_policy': '隱私政策',
      'terms_of_service': '服務條款',
      
      // Profile (Minimal)
      'profile': '個人資料',
      'profile_settings': '個人資料設置',
      'logout': '登出',
      
      // Offline Mode
      'offline_mode': '離線模式',
      'no_internet': '無網絡連接',
      'queued_for_sync': '已排隊同步',
      'syncing': '同步中...',
      'sync_complete': '同步完成',
      
      // Metadata
      'metadata': '元數據',
      'location': '位置',
      'date_time': '日期和時間',
      'coordinates': '坐標',
      
      // Errors
      'error_camera_permission': '需要相機權限',
      'error_location_permission': '需要位置權限',
      'error_analysis_failed': '分析失敗。請重試。',
      'error_save_failed': '保存失敗。請重試。',
      'error_network': '網絡錯誤。請檢查您的連接。',
      'error_rate_limit': 'API速率限制已超過。請在設置 > API密鑰管理中添加您自己的Gemini API密鑰。',
      'error_invalid_api_key': '無效的API密鑰。請在設置 > API密鑰管理中添加有效的Gemini API密鑰。',
      'error_ai_response_format': 'AI響應格式不符合預期。請重試。',
      'incomplete_response': '收到不完整的AI響應',
      'unidentified_object': '未識別對象',
      'incomplete_description': 'AI響應中的描述不完整',

      // AI Analysis Types
      'ai_analyzing_image': 'AI正在分析圖像...',
      'ai_identifying_objects': '識別物體和符號...',
      'ai_recognizing_persons': '識別公眾人物...',
      'ai_analyzing_technical': '分析技術細節...',
      'ai_analyzing_historical': '分析歷史背景...',
      'ai_finding_relationships': '尋找實體關係...',
    },
  };

  String translate(String key) {
    return _localizedValues[locale.languageCode]?[key] ?? key;
  }
  
  String get appName => translate('app_name');
  String get appTagline => translate('app_tagline');
  String get selectLanguage => translate('select_language');
  String get languageInstruction => translate('language_instruction');
  String get continueText => translate('continue');
  String get loading => translate('loading');
  String get error => translate('error');
  String get success => translate('success');
  String get cancel => translate('cancel');
  String get ok => translate('ok');
  String get save => translate('save');
  String get delete => translate('delete');
  String get edit => translate('edit');
  String get done => translate('done');
  String get back => translate('back');
  String get next => translate('next');
  String get skip => translate('skip');
  String get retry => translate('retry');
  String get close => translate('close');
  
  // Camera
  String get cameraTitle => translate('camera_title');
  String get takePhoto => translate('take_photo');
  String get recordVideo => translate('record_video');
  String get gallery => translate('gallery');
  String get flash => translate('flash');
  String get switchCamera => translate('switch_camera');
  String get analyzing => translate('analyzing');
  
  // Analysis
  String get analysisResults => translate('analysis_results');
  String get objectIdentification => translate('object_identification');
  String get personRecognition => translate('person_recognition');
  String get technicalDetails => translate('technical_details');
  String get historicalContext => translate('historical_context');
  String get contextualDescription => translate('contextual_description');
  String get entityRelationships => translate('entity_relationships');
  String get addNotes => translate('add_notes');
  String get saveAnalysis => translate('save_analysis');
  
  // Notes
  String get notesTitle => translate('notes_title');
  String get enterNotes => translate('enter_notes');
  String get notesSaved => translate('notes_saved');
  
  // Settings
  String get settings => translate('settings');
  String get language => translate('language');
  String get changeLanguage => translate('change_language');
  String get about => translate('about');
  String get version => translate('version');
  String get privacyPolicy => translate('privacy_policy');
  String get termsOfService => translate('terms_of_service');
  
  // Profile
  String get profile => translate('profile');
  String get profileSettings => translate('profile_settings');
  String get logout => translate('logout');
  
  // Offline
  String get offlineMode => translate('offline_mode');
  String get noInternet => translate('no_internet');
  String get queuedForSync => translate('queued_for_sync');
  String get syncing => translate('syncing');
  String get syncComplete => translate('sync_complete');
  
  // Metadata
  String get metadata => translate('metadata');
  String get location => translate('location');
  String get dateTime => translate('date_time');
  String get coordinates => translate('coordinates');
  
  // Errors
  String get errorCameraPermission => translate('error_camera_permission');
  String get errorLocationPermission => translate('error_location_permission');
  String get errorAnalysisFailed => translate('error_analysis_failed');
  String get errorSaveFailed => translate('error_save_failed');
  String get errorNetwork => translate('error_network');
  String get errorRateLimit => translate('error_rate_limit');
  String get errorInvalidApiKey => translate('error_invalid_api_key');
  String get errorAiResponseFormat => translate('error_ai_response_format');
  String get incompleteResponse => translate('incomplete_response');
  String get unidentifiedObject => translate('unidentified_object');
  String get incompleteDescription => translate('incomplete_description');

  // AI Analysis
  String get aiAnalyzingImage => translate('ai_analyzing_image');
  String get aiIdentifyingObjects => translate('ai_identifying_objects');
  String get aiRecognizingPersons => translate('ai_recognizing_persons');
  String get aiAnalyzingTechnical => translate('ai_analyzing_technical');
  String get aiAnalyzingHistorical => translate('ai_analyzing_historical');
  String get aiFindingRelationships => translate('ai_finding_relationships');
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['en', 'id', 'ja', 'zh'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}