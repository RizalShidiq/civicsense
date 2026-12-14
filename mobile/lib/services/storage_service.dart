import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/constants.dart';
import '../models/analysis_model.dart';
import '../models/notes_model.dart';

class StorageService {
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static Future<void> setLanguage(String languageCode) async {
    await _prefs?.setString(AppConstants.keyLanguage, languageCode);
  }

  static String getLanguage() {
    return _prefs?.getString(AppConstants.keyLanguage) ?? AppConstants.langEnglish;
  }

  static Future<void> setFirstLaunch(bool isFirst) async {
    await _prefs?.setBool(AppConstants.keyFirstLaunch, isFirst);
  }

  static bool isFirstLaunch() {
    return _prefs?.getBool(AppConstants.keyFirstLaunch) ?? true;
  }

  static Future<void> setUserId(String userId) async {
    await _prefs?.setString(AppConstants.keyUserId, userId);
  }

  static String? getUserId() => _prefs?.getString(AppConstants.keyUserId);

  static Future<void> setUserName(String userName) async {
    await _prefs?.setString(AppConstants.keyUserName, userName);
  }

  static String? getUserName() => _prefs?.getString(AppConstants.keyUserName);

  static Future<void> setString(String key, String value) async {
    await _prefs?.setString(key, value);
  }

  static String? getString(String key) => _prefs?.getString(key);

  static Future<void> setBool(String key, bool value) async {
    await _prefs?.setBool(key, value);
  }

  static bool? getBool(String key) => _prefs?.getBool(key);

  static Future<void> setInt(String key, int value) async {
    await _prefs?.setInt(key, value);
  }

  static int? getInt(String key) => _prefs?.getInt(key);

  // ============================================================
  // ANALYSIS HISTORY
  // ============================================================

  static Future<void> saveAnalysisLocally(AnalysisModel analysis) async {
    List<String> history = _prefs?.getStringList(AppConstants.keyAnalysisHistory) ?? [];
    int existingIndex = history.indexWhere((item) {
      try {
        final decoded = jsonDecode(item);
        return decoded is Map && decoded['id'] == analysis.id;
      } catch (_) {
        return false;
      }
    });

    final encoded = json.encode(analysis.toJson());
    if (existingIndex != -1) {
      history[existingIndex] = encoded;
    } else {
      history.add(encoded);
    }
    await _prefs?.setStringList(AppConstants.keyAnalysisHistory, history);
  }

  static List<AnalysisModel> getLocalAnalysisHistory() {
    List<String> history = _prefs?.getStringList(AppConstants.keyAnalysisHistory) ?? [];
    return history
        .map((item) {
          try {
            final decoded = json.decode(item);
            if (decoded is Map) {
              return AnalysisModel.fromJson(Map<String, dynamic>.from(decoded));
            }
            return null;
          } catch (_) {
            return null;
          }
        })
        .whereType<AnalysisModel>()
        .toList();
  }

  static AnalysisModel? getAnalysisById(String id) {
    try {
      return getLocalAnalysisHistory().firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }

  static Future<bool> deleteAnalysisById(String id) async {
    List<String> history = _prefs?.getStringList(AppConstants.keyAnalysisHistory) ?? [];
    int indexToRemove = history.indexWhere((item) {
      try {
        final decoded = jsonDecode(item);
        return decoded is Map && decoded['id'] == id;
      } catch (_) {
        return false;
      }
    });
    if (indexToRemove != -1) {
      history.removeAt(indexToRemove);
      await _prefs?.setStringList(AppConstants.keyAnalysisHistory, history);
      return true;
    }
    return false;
  }

  static Future<void> clearAnalysisHistory() async {
    await _prefs?.remove(AppConstants.keyAnalysisHistory);
  }

  // ============================================================
  // NOTES
  // ============================================================

  static Future<void> saveNotesLocally(NotesModel notes) async {
    List<String> notesList = _prefs?.getStringList(AppConstants.keyNotes) ?? [];
    int existingIndex = notesList.indexWhere((item) {
      try {
        final decoded = jsonDecode(item);
        return decoded is Map && decoded['id'] == notes.id;
      } catch (_) {
        return false;
      }
    });

    final encoded = json.encode(notes.toJson());
    if (existingIndex != -1) {
      notesList[existingIndex] = encoded;
    } else {
      notesList.add(encoded);
    }
    await _prefs?.setStringList(AppConstants.keyNotes, notesList);
  }

  static List<NotesModel> getLocalNotes() {
    List<String> notesList = _prefs?.getStringList(AppConstants.keyNotes) ?? [];
    return notesList
        .map((item) {
          try {
            final decoded = json.decode(item);
            if (decoded is Map) {
              return NotesModel.fromJson(Map<String, dynamic>.from(decoded));
            }
            return null;
          } catch (_) {
            return null;
          }
        })
        .whereType<NotesModel>()
        .toList();
  }

  static NotesModel? getNoteById(String id) {
    try {
      return getLocalNotes().firstWhere((n) => n.id == id);
    } catch (_) {
      return null;
    }
  }

  static List<NotesModel> getNotesByAnalysisId(String analysisId) {
    return getLocalNotes().where((n) => n.analysisId == analysisId).toList();
  }

  static Future<bool> updateNote(NotesModel note) async {
    try {
      await saveNotesLocally(note);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> deleteNoteById(String id) async {
    List<String> notesList = _prefs?.getStringList(AppConstants.keyNotes) ?? [];
    int indexToRemove = notesList.indexWhere((item) {
      try {
        final decoded = jsonDecode(item);
        return decoded is Map && decoded['id'] == id;
      } catch (_) {
        return false;
      }
    });
    if (indexToRemove != -1) {
      notesList.removeAt(indexToRemove);
      await _prefs?.setStringList(AppConstants.keyNotes, notesList);
      return true;
    }
    return false;
  }

  static Future<void> clearNotes() async {
    await _prefs?.remove(AppConstants.keyNotes);
  }

  // ============================================================
  // OFFLINE QUEUE (Atomic replacement prevents index-shifting bug)
  // ============================================================

  static Future<void> addToOfflineQueue(Map<String, dynamic> data) async {
    final queue = getOfflineQueue();
    final type = data['type'];
    final payload = data['data'];

    // Deduplicate queued edits for the same analysis or notes analysis_id
    if (type == 'notes' && payload is Map && payload['analysis_id'] != null) {
      final targetId = payload['analysis_id'];
      queue.removeWhere(
        (item) =>
            item['type'] == 'notes' &&
            item['data'] is Map &&
            (item['data'] as Map<dynamic, dynamic>)['analysis_id'] == targetId,
      );
    } else if (type == 'analysis' && payload is Map && payload['id'] != null) {
      final targetId = payload['id'];
      queue.removeWhere(
        (item) =>
            item['type'] == 'analysis' &&
            item['data'] is Map &&
            (item['data'] as Map<dynamic, dynamic>)['id'] == targetId,
      );
    }

    queue.add(data);
    await replaceOfflineQueue(queue);
  }

  static List<Map<String, dynamic>> getOfflineQueue() {
    List<String> queue = _prefs?.getStringList(AppConstants.keyOfflineQueue) ?? [];
    return queue
        .map((item) {
          try {
            final decoded = json.decode(item);
            if (decoded is Map) {
              return Map<String, dynamic>.from(decoded);
            }
            return null;
          } catch (_) {
            return null;
          }
        })
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  static Future<void> replaceOfflineQueue(List<Map<String, dynamic>> items) async {
    final encoded = items.map((e) => json.encode(e)).toList();
    await _prefs?.setStringList(AppConstants.keyOfflineQueue, encoded);
  }

  static Future<void> clearOfflineQueue() async {
    await _prefs?.remove(AppConstants.keyOfflineQueue);
  }

  // ============================================================
  // LAST SYNC
  // ============================================================

  static Future<void> setLastSync(DateTime dateTime) async {
    await _prefs?.setString(AppConstants.keyLastSync, dateTime.toIso8601String());
  }

  static DateTime? getLastSync() {
    final dateString = _prefs?.getString(AppConstants.keyLastSync);
    return dateString != null ? DateTime.tryParse(dateString) : null;
  }

  static int getTotalAnalysesCount() => getLocalAnalysisHistory().length;

  static int getTotalNotesCount() => getLocalNotes().length;

  static Future<void> clearAll() async {
    await _prefs?.clear();
  }
}
