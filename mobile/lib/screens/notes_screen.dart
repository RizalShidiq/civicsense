import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../config/app_colors.dart';
import '../config/app_localizations.dart';
import '../models/analysis_model.dart';
import '../models/notes_model.dart';
import '../config/constants.dart';
import '../services/storage_service.dart';
import '../services/backend_service.dart';
import '../services/sync_service.dart';

class NotesScreen extends StatefulWidget {
  final AnalysisModel analysis;

  const NotesScreen({super.key, required this.analysis});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final TextEditingController _notesController = TextEditingController();
  final BackendService _backendService = BackendService();
  final SyncService _syncService = SyncService();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.analysis.userNotes != null) {
      _notesController.text = widget.analysis.userNotes!;
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(localizations.notesTitle),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _isSaving ? null : _saveNotes,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Notes Input
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withValues(alpha: 0.1),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _notesController,
                  maxLines: null,
                  expands: true,
                  decoration: InputDecoration(
                    hintText: localizations.enterNotes,
                    border: InputBorder.none,
                  ),
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Save Button
            ElevatedButton(
              onPressed: _isSaving ? null : _saveNotes,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      localizations.save,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveNotes() async {
    final localizations = AppLocalizations.of(context);
    
    setState(() {
      _isSaving = true;
    });

    try {
      String notesContent = _notesController.text.trim();

      if (notesContent.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notes cannot be empty'),
            backgroundColor: AppColors.warning,
          ),
        );
        setState(() {
          _isSaving = false;
        });
        return;
      }

      // Create notes model
      NotesModel notes = NotesModel(
        id: const Uuid().v4(),
        analysisId: widget.analysis.id,
        content: notesContent,
        createdAt: DateTime.now(),
      );

      // Save locally
      await StorageService.saveNotesLocally(notes);

      // Update analysis with notes
      AnalysisModel updatedAnalysis = widget.analysis.copyWith(
        userNotes: notesContent,
      );
      await StorageService.saveAnalysisLocally(updatedAnalysis);

      // Sync to unified CivicSense Backend (or enqueue offline on failure)
      bool hasConnection = await _syncService.hasInternetConnection();
      bool synced = false;
      if (hasConnection) {
        synced = await _backendService.saveNotes(notes);
        if (synced) {
          notes = notes.copyWith(syncStatus: AppConstants.syncStatusComplete);
          await StorageService.saveNotesLocally(notes);
          await StorageService.setLastSync(DateTime.now());
        }
      }
      if (!synced) {
        await StorageService.addToOfflineQueue({
          'type': 'notes',
          'data': notes.toJson(),
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(localizations.notesSaved),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      developer.log('Error saving notes: $e', name: 'NotesScreen');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(localizations.errorSaveFailed),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }

    if (mounted) {
      setState(() {
        _isSaving = false;
      });
    }
  }
}