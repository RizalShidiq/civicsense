import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../config/app_colors.dart';
import '../models/notes_model.dart';
import '../services/storage_service.dart';
import '../services/backend_service.dart';
import '../services/sync_service.dart';
import '../config/constants.dart';

class NotesDetailScreen extends StatefulWidget {
  final NotesModel note;

  const NotesDetailScreen({super.key, required this.note});

  @override
  State<NotesDetailScreen> createState() => _NotesDetailScreenState();
}

class _NotesDetailScreenState extends State<NotesDetailScreen> {
  final TextEditingController _contentController = TextEditingController();
  bool _isEditing = false;
  bool _isSaving = false;
  late NotesModel _note;

  @override
  void initState() {
    super.initState();
    _note = widget.note;
    _contentController.text = _note.content;
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Note Details'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          // Edit/Save button
          IconButton(
            icon: Icon(_isEditing ? Icons.check : Icons.edit),
            onPressed: _isEditing ? _saveNote : _toggleEdit,
          ),
          // Share button
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _shareNote,
          ),
          // Delete button
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Note info card
            Container(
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.note,
                          color: AppColors.accent,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Quick Note',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Created: ${DateFormat('dd MMM yyyy, HH:mm').format(_note.createdAt)}',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[600],
                              ),
                            ),
                            if (_note.updatedAt != null)
                              Text(
                                'Updated: ${DateFormat('dd MMM yyyy, HH:mm').format(_note.updatedAt!)}',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey[600],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  
                  // Sync status (WCAG AA compliant contrast)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: _note.syncStatus == 'complete'
                          ? AppColors.successSurface
                          : AppColors.warningSurface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _note.syncStatus == 'complete'
                              ? Icons.cloud_done
                              : Icons.cloud_off,
                          size: 18,
                          color: _note.syncStatus == 'complete'
                              ? AppColors.successText
                              : AppColors.warningText,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _note.syncStatus == 'complete' ? 'Synced' : 'Offline',
                          style: TextStyle(
                            color: _note.syncStatus == 'complete'
                                ? AppColors.successText
                                : AppColors.warningText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Note content
            Container(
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.description, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text(
                        'Content',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  
                  _isEditing
                      ? TextField(
                          controller: _contentController,
                          maxLines: null,
                          minLines: 10,
                          decoration: InputDecoration(
                            hintText: 'Enter your note content...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            filled: true,
                            fillColor: AppColors.background,
                          ),
                          style: const TextStyle(fontSize: 16, height: 1.5),
                        )
                      : Text(
                          _note.content,
                          style: const TextStyle(fontSize: 16, height: 1.5),
                        ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Action buttons
            if (_isEditing)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _cancelEdit,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveNote,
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
                          : const Text('Save Changes'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  void _toggleEdit() {
    setState(() {
      _isEditing = true;
    });
  }

  void _cancelEdit() {
    setState(() {
      _isEditing = false;
      _contentController.text = _note.content;
    });
  }

  Future<void> _saveNote() async {
    setState(() {
      _isSaving = true;
    });

    String newContent = _contentController.text.trim();

    if (newContent.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Note content cannot be empty'),
          backgroundColor: AppColors.warning,
        ),
      );
      setState(() {
        _isSaving = false;
      });
      return;
    }

    // Update note
    NotesModel updatedNote = _note.copyWith(
      content: newContent,
      updatedAt: DateTime.now(),
    );

    // Save to storage and sync updated note to Unified Backend
    await StorageService.saveNotesLocally(updatedNote);
    final linkedAnalysis = StorageService.getAnalysisById(_note.analysisId);
    if (linkedAnalysis != null) {
      await StorageService.saveAnalysisLocally(
        linkedAnalysis.copyWith(userNotes: newContent),
      );
    }

    final syncService = SyncService();
    final backendService = BackendService();
    bool synced = false;
    if (await syncService.hasInternetConnection()) {
      synced = await backendService.saveNotes(updatedNote);
      if (synced) {
        updatedNote = updatedNote.copyWith(syncStatus: AppConstants.syncStatusComplete);
        await StorageService.saveNotesLocally(updatedNote);
      }
    }
    if (!synced) {
      await StorageService.addToOfflineQueue({
        'type': 'notes',
        'data': updatedNote.toJson(),
      });
    }

    if (!mounted) return;
    setState(() {
      _note = updatedNote;
      _isEditing = false;
      _isSaving = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Note updated successfully'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _shareNote() async {
    String shareText = '''
CivicSense Note
Created: ${DateFormat('dd MMM yyyy, HH:mm').format(_note.createdAt)}

${_note.content}

---
Generated by CivicSense
''';

    try {
      await Clipboard.setData(ClipboardData(text: shareText));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Note copied to clipboard'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to copy note'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _confirmDelete() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Note'),
        content: const Text('Are you sure you want to delete this note? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      bool deleted = await StorageService.deleteNoteById(_note.id);
      if (mounted) {
        if (deleted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Note deleted'),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.pop(context, true); // Return true to indicate deletion
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to delete note'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }
}