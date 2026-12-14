import 'dart:developer' as developer;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../config/app_colors.dart';
import '../config/app_localizations.dart';
import '../config/constants.dart';
import '../services/ai_service.dart';
import '../services/storage_service.dart';
import '../services/location_service.dart';
import '../services/backend_service.dart';
import '../services/sync_service.dart';
import '../models/analysis_model.dart';
import 'notes_screen.dart';

class AnalysisScreen extends StatefulWidget {
  final String imagePath;

  const AnalysisScreen({super.key, required this.imagePath});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  final AIService _aiService = AIService();
  final LocationService _locationService = LocationService();
  final BackendService _backendService = BackendService();
  final SyncService _syncService = SyncService();

  bool _isAnalyzing = true;
  AnalysisModel? _analysis;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _performAnalysis();
  }

  Future<void> _performAnalysis() async {
    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
    });

    try {
      // Get location
      var position = await _locationService.getCurrentPosition();
      String? address;
      if (position != null) {
        address = await _locationService.getAddressFromCoordinates(
          position.latitude,
          position.longitude,
        );
      }

      // Get device info
      DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
      String deviceInfoStr = 'Unknown';
      try {
        if (Platform.isAndroid) {
          AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
          deviceInfoStr = '${androidInfo.brand} ${androidInfo.model}';
        } else if (Platform.isIOS) {
          IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
          deviceInfoStr = '${iosInfo.name} ${iosInfo.model}';
        }
      } catch (e) {
        developer.log('Error getting device info: $e', name: 'AnalysisScreen');
      }

      // Perform AI analysis
      if (!mounted) return;
      Map<String, dynamic> aiResult = await _aiService.analyzeImage(
        imagePath: widget.imagePath,
        context: context,
      );
      if (!mounted) return;

      if (aiResult['success'] == true && aiResult['data'] is Map) {
        final data = Map<String, dynamic>.from(
          aiResult['data'] as Map<dynamic, dynamic>,
        );

        // Create metadata
        MetadataModel metadata = MetadataModel(
          latitude: position?.latitude,
          longitude: position?.longitude,
          address: address,
          timestamp: DateTime.now(),
          deviceInfo: deviceInfoStr,
        );

        // Parse objects
        List<ObjectIdentification>? objects;
        if (data['objects'] is List) {
          objects = (data['objects'] as List<dynamic>)
              .whereType<Map<dynamic, dynamic>>()
              .map((e) => ObjectIdentification.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }

        // Parse persons
        List<PersonRecognition>? persons;
        if (data['persons'] is List) {
          persons = (data['persons'] as List<dynamic>)
              .whereType<Map<dynamic, dynamic>>()
              .map((e) => PersonRecognition.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }

        // Parse technical
        TechnicalDetails? technical;
        if (data['technical'] is Map) {
          technical = TechnicalDetails.fromJson(
            Map<String, dynamic>.from(data['technical'] as Map<dynamic, dynamic>),
          );
        }

        // Parse historical
        HistoricalContext? historical;
        if (data['historical'] is Map) {
          historical = HistoricalContext.fromJson(
            Map<String, dynamic>.from(data['historical'] as Map<dynamic, dynamic>),
          );
        }

        // Parse relationships
        List<EntityRelationship>? relationships;
        if (data['relationships'] is List) {
          relationships = (data['relationships'] as List<dynamic>)
              .whereType<Map<dynamic, dynamic>>()
              .map((e) => EntityRelationship.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }

        // Create analysis model
        _analysis = AnalysisModel(
          id: const Uuid().v4(),
          imagePath: widget.imagePath,
          imageType: AppConstants.fileTypeImage,
          timestamp: DateTime.now(),
          language: Localizations.localeOf(context).languageCode,
          contextualDescription: data['contextual_description'] as String?,
          objects: objects,
          persons: persons,
          technical: technical,
          historical: historical,
          relationships: relationships,
          metadata: metadata,
        );

        // Save locally first
        await StorageService.saveAnalysisLocally(_analysis!);

        // Sync to unified CivicSense Backend (or enqueue offline if unreachable/failed)
        bool hasConnection = await _syncService.hasInternetConnection();
        bool synced = false;
        if (hasConnection) {
          synced = await _backendService.saveAnalysis(_analysis!);
          if (synced) {
            _analysis = _analysis!.copyWith(
              syncStatus: AppConstants.syncStatusComplete,
              syncedAt: DateTime.now(),
            );
            await StorageService.saveAnalysisLocally(_analysis!);
            await StorageService.setLastSync(DateTime.now());
          }
        }
        if (!synced) {
          await StorageService.addToOfflineQueue({
            'type': 'analysis',
            'data': _analysis!.toJson(),
          });
        }

        if (!mounted) return;
        setState(() {
          _isAnalyzing = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _isAnalyzing = false;
          _errorMessage = aiResult['error']?.toString() ?? 'Analysis failed';
        });
      }
    } catch (e) {
      developer.log('Analysis failed: $e', name: 'AnalysisScreen');
      if (!mounted) return;
      setState(() {
        _isAnalyzing = false;
        _errorMessage = 'Could not complete visual analysis. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(localizations.analysisResults),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_analysis != null)
            IconButton(
              icon: const Icon(Icons.note_add),
              onPressed: () {
                Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(
                    builder: (context) => NotesScreen(analysis: _analysis!),
                  ),
                );
              },
            ),
        ],
      ),
      body: _isAnalyzing
          ? _buildLoadingState(localizations)
          : _errorMessage != null
              ? _buildErrorState(localizations)
              : _buildAnalysisResults(localizations),
    );
  }

  Widget _buildLoadingState(AppLocalizations localizations) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.primary),
          const SizedBox(height: 20),
          Text(
            localizations.aiAnalyzingImage,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              localizations.aiIdentifyingObjects,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(AppLocalizations localizations) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 80, color: AppColors.error),
            const SizedBox(height: 20),
            Text(
              localizations.errorAnalysisFailed,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              _errorMessage ?? '',
              style: const TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _performAnalysis,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: Text(localizations.retry),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalysisResults(AppLocalizations localizations) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image Preview
          Image.file(
            File(widget.imagePath),
            height: 250,
            fit: BoxFit.cover,
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Contextual Description
                if (_analysis!.contextualDescription != null)
                  _buildSection(
                    title: localizations.contextualDescription,
                    icon: Icons.description,
                    child: Text(
                      _analysis!.contextualDescription!,
                      style: const TextStyle(fontSize: 16, height: 1.5),
                    ),
                  ),

                // Objects
                if (_analysis!.objects != null &&
                    _analysis!.objects!.isNotEmpty)
                  _buildSection(
                    title: localizations.objectIdentification,
                    icon: Icons.category,
                    child: Column(
                      children: _analysis!.objects!.map((obj) {
                        return _buildObjectCard(obj);
                      }).toList(),
                    ),
                  ),

                // Persons
                if (_analysis!.persons != null &&
                    _analysis!.persons!.isNotEmpty)
                  _buildSection(
                    title: localizations.personRecognition,
                    icon: Icons.person,
                    child: Column(
                      children: _analysis!.persons!.map((person) {
                        return _buildPersonCard(person);
                      }).toList(),
                    ),
                  ),

                // Technical Details
                if (_analysis!.technical != null)
                  _buildSection(
                    title: localizations.technicalDetails,
                    icon: Icons.engineering,
                    child: _buildTechnicalCard(_analysis!.technical!),
                  ),

                // Historical Context
                if (_analysis!.historical != null)
                  _buildSection(
                    title: localizations.historicalContext,
                    icon: Icons.history_edu,
                    child: _buildHistoricalCard(_analysis!.historical!),
                  ),

                // Entity Relationships
                if (_analysis!.relationships != null &&
                    _analysis!.relationships!.isNotEmpty)
                  _buildSection(
                    title: localizations.entityRelationships,
                    icon: Icons.hub,
                    child: Column(
                      children: _analysis!.relationships!.map((rel) {
                        return _buildRelationshipCard(rel);
                      }).toList(),
                    ),
                  ),

                // Metadata
                if (_analysis!.metadata != null)
                  _buildSection(
                    title: localizations.metadata,
                    icon: Icons.info,
                    child: _buildMetadataCard(_analysis!.metadata!),
                  ),
              ],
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
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.05),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              border: Border(
                bottom: BorderSide(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primary, size: 22),
                const SizedBox(width: 10),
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
          ),
          Padding(
            padding: const EdgeInsets.all(16),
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
        border: Border.all(color: Colors.grey),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            obj.name,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            obj.description,
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'Confidence: ${(obj.confidence * 100).toStringAsFixed(1)}%',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          if (obj.category != null) ...[
            const SizedBox(height: 4),
            Text(
              'Category: ${obj.category}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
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
        border: Border.all(color: Colors.grey),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            person.name,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            person.position,
            style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic),
          ),
          ...[
            const SizedBox(height: 4),
            Text(
              person.affiliation,
              style: const TextStyle(fontSize: 14),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            'Confidence: ${(person.confidence * 100).toStringAsFixed(1)}%',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          ...[
            const SizedBox(height: 8),
            Text(
              person.biography,
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTechnicalCard(TechnicalDetails tech) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDetailRow(
            'Model', tech.model.isEmpty ? '(undetected)' : tech.model),
        const SizedBox(height: 8),
        _buildDetailRow('Manufacturer',
            tech.manufacturer.isEmpty ? '(undetected)' : tech.manufacturer),
        const SizedBox(height: 8),
        _buildDetailRow(
            'Year of Production',
            tech.yearOfProduction.isEmpty
                ? '(undetected)'
                : tech.yearOfProduction),
        const SizedBox(height: 8),
        _buildDetailRow('Specifications',
            tech.specifications.isEmpty ? '(undetected)' : tech.specifications),
        const SizedBox(height: 8),
        _buildDetailRow('Common Usage',
            tech.commonUsage.isEmpty ? '(undetected)' : tech.commonUsage),
      ],
    );
  }

  Widget _buildHistoricalCard(HistoricalContext history) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDetailRow(
            'Era', history.era.isEmpty ? '(undetected)' : history.era),
        const SizedBox(height: 8),
        _buildDetailRow(
            'Historical Significance',
            history.historicalSignificance.isEmpty
                ? '(undetected)'
                : history.historicalSignificance),
        const SizedBox(height: 8),
        _buildDetailRow(
            'Related Events',
            history.relatedEvents.isEmpty
                ? '(undetected)'
                : history.relatedEvents),
        const SizedBox(height: 8),
        _buildDetailRow(
            'Cultural Context',
            history.culturalContext.isEmpty
                ? '(undetected)'
                : history.culturalContext),
      ],
    );
  }

  Widget _buildRelationshipCard(EntityRelationship rel) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${rel.entity1} ↔ ${rel.entity2}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            rel.relationshipType,
            style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 4),
          Text(
            rel.description,
            style: const TextStyle(fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildMetadataCard(MetadataModel metadata) {
    final localizations = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...[
          _buildDetailRow(
            localizations.dateTime,
            '${metadata.timestamp.toLocal()}'.split('.')[0],
          ),
          const SizedBox(height: 8),
        ],
        if (metadata.address != null) ...[
          _buildDetailRow(localizations.location, metadata.address!),
          const SizedBox(height: 8),
        ],
        if (metadata.latitude != null && metadata.longitude != null) ...[
          _buildDetailRow(
            localizations.coordinates,
            '${metadata.latitude!.toStringAsFixed(6)}, ${metadata.longitude!.toStringAsFixed(6)}',
          ),
          const SizedBox(height: 8),
        ],
        _buildDetailRow('Device', metadata.deviceInfo),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xFF2C3E50),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF34495E),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
