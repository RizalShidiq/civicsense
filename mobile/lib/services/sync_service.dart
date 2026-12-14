import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/analysis_model.dart';
import '../models/notes_model.dart';
import 'backend_service.dart';
import 'storage_service.dart';

/// Synchronizes offline Visual AI analyses and notes to the unified CivicSense Backend.
/// Fixes legacy index-shifting bug and updates local syncStatus to 'complete'.
class SyncService {
  final BackendService _backendService = BackendService();
  final Connectivity _connectivity = Connectivity();

  Future<bool> hasInternetConnection() async {
    final connectivityResult = await _connectivity.checkConnectivity();
    return !connectivityResult.contains(ConnectivityResult.none);
  }

  Future<Map<String, dynamic>> syncAll() async {
    int successCount = 0;
    int failedCount = 0;

    try {
      if (!await hasInternetConnection()) {
        return {'success': false, 'message': 'No internet connection'};
      }

      final queue = StorageService.getOfflineQueue();
      final List<Map<String, dynamic>> remaining = [];

      for (final item in queue) {
        bool syncSuccess = false;

        if (item['type'] == 'analysis' && item['data'] is Map) {
          final analysis = AnalysisModel.fromJson(
            Map<String, dynamic>.from(item['data'] as Map<dynamic, dynamic>),
          );
          syncSuccess = await _backendService.saveAnalysis(analysis);
          if (syncSuccess) {
            final updated = analysis.copyWith(
              syncStatus: 'complete',
              syncedAt: DateTime.now(),
            );
            await StorageService.saveAnalysisLocally(updated);
          }
        } else if (item['type'] == 'notes' && item['data'] is Map) {
          final notes = NotesModel.fromJson(
            Map<String, dynamic>.from(item['data'] as Map<dynamic, dynamic>),
          );
          syncSuccess = await _backendService.saveNotes(notes);
          if (syncSuccess) {
            final updated = notes.copyWith(syncStatus: 'complete');
            await StorageService.saveNotesLocally(updated);
          }
        }

        if (syncSuccess) {
          successCount++;
        } else {
          failedCount++;
          remaining.add(item);
        }
      }

      // Atomically persist only failed items (eliminates index-shifting bug)
      await StorageService.replaceOfflineQueue(remaining);

      if (successCount > 0) {
        await StorageService.setLastSync(DateTime.now());
      }

      return {
        'success': failedCount == 0,
        'synced': successCount,
        'failed': failedCount,
        'message': 'Synced $successCount items, $failedCount failed',
      };
    } catch (e) {
      return {'success': false, 'message': 'Sync error: $e'};
    }
  }

  Future<void> autoSync() async {
    if (await hasInternetConnection()) {
      await syncAll();
    }
  }

  Future<Map<String, dynamic>> getSyncStatus() async {
    final hasConnection = await hasInternetConnection();
    final lastSync = StorageService.getLastSync();
    final queue = StorageService.getOfflineQueue();

    return {
      'has_connection': hasConnection,
      'last_sync': lastSync?.toIso8601String(),
      'pending_items': queue.length,
    };
  }
}
