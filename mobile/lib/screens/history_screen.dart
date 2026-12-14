import 'dart:developer' as developer;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/app_colors.dart';
import '../config/app_localizations.dart';
import '../services/storage_service.dart';
import '../models/analysis_model.dart';
import '../models/notes_model.dart';
import 'analysis_detail_screen.dart';
import 'notes_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<AnalysisModel> _analyses = [];
  List<NotesModel> _notes = [];
  List<dynamic> _allItems = []; // Combined and sorted
  bool _isLoading = true;
  final String _sortBy = 'date'; // date, type
  String _filterBy = 'all'; // all, synced, offline

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadHistory();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load analyses
      List<AnalysisModel> analyses = StorageService.getLocalAnalysisHistory();
      
      // Load notes
      List<NotesModel> notes = StorageService.getLocalNotes();

      // Combine and sort
      List<dynamic> allItems = [...analyses, ...notes];
      allItems.sort((a, b) {
        DateTime dateA = a is AnalysisModel ? a.timestamp : a.createdAt;
        DateTime dateB = b is AnalysisModel ? b.timestamp : b.createdAt;
        return dateB.compareTo(dateA); // Newest first
      });

      setState(() {
        _analyses = analyses..sort((a, b) => b.timestamp.compareTo(a.timestamp));
        _notes = notes..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _allItems = allItems;
        _isLoading = false;
      });
    } catch (e) {
      developer.log('Error loading history: $e', name: 'HistoryScreen');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Recents'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          // Filter button
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              setState(() {
                _filterBy = value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'all', child: Text('All Items')),
              const PopupMenuItem(value: 'synced', child: Text('Synced Only')),
              const PopupMenuItem(value: 'offline', child: Text('Offline Only')),
            ],
          ),
          // Delete all button
          if (_allItems.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              onPressed: _confirmClearAll,
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(
              icon: const Icon(Icons.grid_view),
              text: 'All (${_allItems.length})',
            ),
            Tab(
              icon: const Icon(Icons.photo_camera),
              text: 'Scans (${_analyses.length})',
            ),
            Tab(
              icon: const Icon(Icons.note),
              text: 'Notes (${_notes.length})',
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildAllTab(),
                _buildAnalysisTab(),
                _buildNotesTab(),
              ],
            ),
    );
  }

  // All Items Tab
  Widget _buildAllTab() {
    List<dynamic> filteredItems = _getFilteredItems(_allItems);
    if (filteredItems.isEmpty) {
      return _buildEmptyState('No recent activity', Icons.history);
    }

    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: filteredItems.length,
        itemBuilder: (context, index) {
          var item = filteredItems[index];
          if (item is AnalysisModel) {
            return _buildAnalysisCard(item);
          } else if (item is NotesModel) {
            return _buildNoteCard(item);
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  // Analysis Tab
  Widget _buildAnalysisTab() {
    List<AnalysisModel> filteredAnalyses = _getFilteredItems(_analyses).cast<AnalysisModel>();
    if (filteredAnalyses.isEmpty) {
      return _buildEmptyState('No analysis history', Icons.photo_camera);
    }

    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: filteredAnalyses.length,
        itemBuilder: (context, index) {
          return _buildAnalysisCard(filteredAnalyses[index]);
        },
      ),
    );
  }

  // Notes Tab
  Widget _buildNotesTab() {
    List<NotesModel> filteredNotes = _getFilteredItems(_notes).cast<NotesModel>();
    if (filteredNotes.isEmpty) {
      return _buildEmptyState('No notes yet', Icons.note);
    }

    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: filteredNotes.length,
        itemBuilder: (context, index) {
          return _buildNoteCard(filteredNotes[index]);
        },
      ),
    );
  }

  // Filter items based on selected filter
  List<dynamic> _getFilteredItems(List<dynamic> items) {
    if (_filterBy == 'all') return items;
    
    return items.where((item) {
      if (item is AnalysisModel) {
        if (_filterBy == 'synced') return item.syncStatus == 'complete';
        if (_filterBy == 'offline') return item.syncStatus != 'complete';
      }
      if (item is NotesModel) {
        if (_filterBy == 'synced') return item.syncStatus == 'complete';
        if (_filterBy == 'offline') return item.syncStatus != 'complete';
      }
      return true;
    }).toList();
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 20),
          Text(
            message,
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Start analyzing images to see results here',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalysisCard(AnalysisModel analysis) {
    return GestureDetector(
      onTap: () {
        Navigator.push<void>(
          context,
          MaterialPageRoute<void>(
            builder: (context) => AnalysisDetailScreen(analysis: analysis),
          ),
        ).then((_) => _loadHistory());
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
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
            // Image
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              child: Stack(
                children: [
                  Image.file(
                    File(analysis.imagePath),
                    height: 150,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 150,
                        color: Colors.grey[300],
                        child: const Icon(Icons.broken_image, size: 50),
                      );
                    },
                  ),
                  // Type badge
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.photo_camera, size: 14, color: Colors.white),
                          SizedBox(width: 4),
                          Text(
                            'Scan',
                            style: TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Date
                  Row(
                    children: [
                      Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 8),
                      Text(
                        DateFormat('dd MMM yyyy, HH:mm').format(analysis.timestamp),
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Description
                  if (analysis.contextualDescription != null)
                    Text(
                      analysis.contextualDescription!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14),
                    ),

                  const SizedBox(height: 12),

                  // Stats
                  Row(
                    children: [
                      if (analysis.objects != null && analysis.objects!.isNotEmpty)
                        _buildStatChip(
                          Icons.category,
                          '${analysis.objects!.length} objects',
                          Colors.blue,
                        ),
                      if (analysis.persons != null && analysis.persons!.isNotEmpty)
                        _buildStatChip(
                          Icons.person,
                          '${analysis.persons!.length} persons',
                          Colors.orange,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Tags
                  Row(
                    children: [
                      // Sync Status (WCAG AA compliant contrast)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: analysis.syncStatus == 'complete'
                              ? AppColors.successSurface
                              : AppColors.warningSurface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              analysis.syncStatus == 'complete'
                                  ? Icons.cloud_done
                                  : Icons.cloud_off,
                              size: 14,
                              color: analysis.syncStatus == 'complete'
                                  ? AppColors.successText
                                  : AppColors.warningText,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              analysis.syncStatus == 'complete' ? 'Synced' : 'Offline',
                              style: TextStyle(
                                color: analysis.syncStatus == 'complete'
                                    ? AppColors.successText
                                    : AppColors.warningText,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Language
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          analysis.language.toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      
                      const Spacer(),
                      
                      // Has notes indicator
                      if (analysis.userNotes != null && analysis.userNotes!.isNotEmpty)
                        Icon(Icons.note, size: 16, color: Colors.grey[600]),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteCard(NotesModel note) {
    return GestureDetector(
      onTap: () {
        Navigator.push<void>(
          context,
          MaterialPageRoute<void>(
            builder: (context) => NotesDetailScreen(note: note),
          ),
        ).then((_) => _loadHistory());
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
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
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.note, color: AppColors.accent, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Quick Note',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        DateFormat('dd MMM yyyy, HH:mm').format(note.createdAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                // Sync status
                Icon(
                  note.syncStatus == 'complete' ? Icons.cloud_done : Icons.cloud_off,
                  size: 20,
                  color: note.syncStatus == 'complete' ? AppColors.success : AppColors.warning,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Content preview
            Text(
              note.content,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[800],
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatChip(IconData icon, String label, Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClearAll() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All History'),
        content: const Text(
          'This will delete all analysis results and notes. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await StorageService.clearAnalysisHistory();
      await StorageService.clearNotes();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All history cleared'),
            backgroundColor: AppColors.success,
          ),
        );
        _loadHistory();
      }
    }
  }
}