import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/app_colors.dart';
import '../config/app_localizations.dart';
import '../models/analysis_model.dart';
import '../services/storage_service.dart';
import 'notes_screen.dart';

class AnalysisDetailScreen extends StatefulWidget {
  final AnalysisModel analysis;

  const AnalysisDetailScreen({super.key, required this.analysis});

  @override
  State<AnalysisDetailScreen> createState() => _AnalysisDetailScreenState();
}

class _AnalysisDetailScreenState extends State<AnalysisDetailScreen> {
  late AnalysisModel _analysis;

  @override
  void initState() {
    super.initState();
    _analysis = widget.analysis;
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // App Bar with Image
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              title: const Text(
                'Analysis Details',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(_analysis.imagePath),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey[300],
                        child: const Icon(Icons.broken_image, size: 50),
                      );
                    },
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.7),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              // Fullscreen button
              IconButton(
                icon: const Icon(Icons.fullscreen),
                onPressed: () => _showFullscreenImage(context),
              ),
              // Share button
              IconButton(
                icon: const Icon(Icons.share),
                onPressed: _shareAnalysis,
              ),
              // Delete button
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: _confirmDelete,
              ),
              // Add notes button
              IconButton(
                icon: Icon(
                  _analysis.userNotes != null && _analysis.userNotes!.isNotEmpty
                      ? Icons.note
                      : Icons.note_add,
                ),
                onPressed: () {
                  Navigator.push<void>(
                    context,
                    MaterialPageRoute<void>(
                      builder: (context) => NotesScreen(analysis: _analysis),
                    ),
                  ).then((value) {
                    // Reload analysis to get updated notes
                    _reloadAnalysis();
                  });
                },
              ),
            ],
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Contextual Description
                  if (_analysis.contextualDescription != null)
                    _buildSection(
                      title: localizations.contextualDescription,
                      icon: Icons.description,
                      child: Text(
                        _analysis.contextualDescription!,
                        style: const TextStyle(fontSize: 16, height: 1.5),
                      ),
                    ),

                  // User Notes
                  if (_analysis.userNotes != null && _analysis.userNotes!.isNotEmpty)
                    _buildSection(
                      title: 'Your Notes',
                      icon: Icons.note,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          _analysis.userNotes!,
                          style: const TextStyle(fontSize: 14, height: 1.5),
                        ),
                      ),
                    ),

                  // Objects
                  if (_analysis.objects != null && _analysis.objects!.isNotEmpty)
                    _buildSection(
                      title: localizations.objectIdentification,
                      icon: Icons.category,
                      child: Column(
                        children: _analysis.objects!.map((obj) {
                          return _buildObjectCard(obj);
                        }).toList(),
                      ),
                    ),

                  // Persons
                  if (_analysis.persons != null && _analysis.persons!.isNotEmpty)
                    _buildSection(
                      title: localizations.personRecognition,
                      icon: Icons.person,
                      child: Column(
                        children: _analysis.persons!.map((person) {
                          return _buildPersonCard(person);
                        }).toList(),
                      ),
                    ),

                  // Technical Details
                  if (_analysis.technical != null)
                    _buildSection(
                      title: localizations.technicalDetails,
                      icon: Icons.engineering,
                      child: _buildTechnicalCard(_analysis.technical!),
                    ),

                  // Historical Context
                  if (_analysis.historical != null)
                    _buildSection(
                      title: localizations.historicalContext,
                      icon: Icons.history_edu,
                      child: _buildHistoricalCard(_analysis.historical!),
                    ),

                  // Entity Relationships
                  if (_analysis.relationships != null && _analysis.relationships!.isNotEmpty)
                    _buildSection(
                      title: localizations.entityRelationships,
                      icon: Icons.hub,
                      child: Column(
                        children: _analysis.relationships!.map((rel) {
                          return _buildRelationshipCard(rel);
                        }).toList(),
                      ),
                    ),

                  // Metadata
                  if (_analysis.metadata != null)
                    _buildSection(
                      title: localizations.metadata,
                      icon: Icons.info,
                      child: _buildMetadataCard(_analysis.metadata!),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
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
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _buildObjectCard(ObjectIdentification obj) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  obj.name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${(obj.confidence * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(obj.description),
          if (obj.category != null) ...[
            const SizedBox(height: 4),
            Text(
              'Category: ${obj.category}',
              style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPersonCard(PersonRecognition person) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  person.name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${(person.confidence * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            person.position,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          Text(person.affiliation),
          const SizedBox(height: 8),
          Text(person.biography),
        ],
      ),
    );
  }

  Widget _buildTechnicalCard(TechnicalDetails tech) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoRow('Model', tech.model),
        _buildInfoRow('Manufacturer', tech.manufacturer),
        _buildInfoRow('Year', tech.yearOfProduction),
        _buildInfoRow('Specifications', tech.specifications),
        _buildInfoRow('Common Usage', tech.commonUsage),
      ],
    );
  }

  Widget _buildHistoricalCard(HistoricalContext hist) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoRow('Era', hist.era),
        _buildInfoRow('Significance', hist.historicalSignificance),
        _buildInfoRow('Related Events', hist.relatedEvents),
        _buildInfoRow('Cultural Context', hist.culturalContext),
      ],
    );
  }

  Widget _buildRelationshipCard(EntityRelationship rel) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  rel.entity1,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const Icon(Icons.arrow_forward, size: 20),
              Expanded(
                child: Text(
                  rel.entity2,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            rel.relationshipType,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(rel.description),
        ],
      ),
    );
  }

  Widget _buildMetadataCard(MetadataModel meta) {
    final localizations = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoRow(localizations.dateTime, meta.timestamp.toString()),
        if (meta.latitude != null && meta.longitude != null)
          _buildInfoRow(
            localizations.coordinates,
            '${meta.latitude!.toStringAsFixed(6)}, ${meta.longitude!.toStringAsFixed(6)}',
          ),
        if (meta.address != null)
          _buildInfoRow(localizations.location, meta.address!),
        _buildInfoRow('Device', meta.deviceInfo),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  Future<void> _reloadAnalysis() async {
    // Reload from storage to get updated data
    List<AnalysisModel> analyses = StorageService.getLocalAnalysisHistory();
    AnalysisModel? updated = analyses.firstWhere(
      (a) => a.id == _analysis.id,
      orElse: () => _analysis,
    );
    
    setState(() {
      _analysis = updated;
    });
  }

  Future<void> _shareAnalysis() async {
    String shareText = '''
CivicSense Analysis Report
Date: ${_analysis.timestamp}

${_analysis.contextualDescription ?? 'No description'}

${_analysis.userNotes != null ? 'Notes: ${_analysis.userNotes}\n' : ''}
---
Generated by CivicSense - Visual AI-Powered Civic Intelligence
''';

    try {
      await Clipboard.setData(ClipboardData(text: shareText));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Analysis copied to clipboard'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to copy analysis'),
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
        title: const Text('Delete Analysis'),
        content: const Text('Are you sure you want to delete this analysis? This action cannot be undone.'),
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
      bool deleted = await StorageService.deleteAnalysisById(_analysis.id);
      if (mounted) {
        if (deleted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Analysis deleted'),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.pop(context, true); // Return true to indicate deletion
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to delete analysis'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  void _showFullscreenImage(BuildContext context) {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (context) => FullscreenImageViewer(imagePath: _analysis.imagePath),
      ),
    );
  }
}

class FullscreenImageViewer extends StatelessWidget {
  final String imagePath;

  const FullscreenImageViewer({super.key, required this.imagePath});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Fullscreen image
          Center(
            child: InteractiveViewer(
              panEnabled: true,
              boundaryMargin: const EdgeInsets.all(100),
              minScale: 0.5,
              maxScale: 5.0,
              child: Image.file(
                File(imagePath),
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.broken_image, size: 100, color: Colors.white),
                      SizedBox(height: 16),
                      Text(
                        'Image not available',
                        style: TextStyle(color: Colors.white),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          // Top controls
          Positioned(
            top: 40,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Back button
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
                // Close button
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Bottom hint
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Pinch to zoom, drag to pan',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}