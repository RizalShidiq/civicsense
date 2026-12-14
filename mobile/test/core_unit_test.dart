import 'package:flutter_test/flutter_test.dart';
import 'package:civicsense/config/server_config.dart';
import 'package:civicsense/models/analysis_model.dart';
import 'package:civicsense/models/maintenance_model.dart';
import 'package:civicsense/models/notes_model.dart';
import 'package:civicsense/services/api_key_service.dart';

void main() {
  group('ApiKeyService.maskApiKey', () {
    test('handles empty, short, and standard Gemini keys without RangeError', () {
      expect(ApiKeyService.maskApiKey(''), '(empty)');
      expect(ApiKeyService.maskApiKey('abcd'), 'ab**');
      expect(
        ApiKeyService.maskApiKey('AIzaSyDemoKeyValue1234567890'),
        'AIzaS••••••7890',
      );
    });
  });

  group('ServerConfig URL validation', () {
    test('accepts http and https URLs and rejects invalid schemes', () {
      expect(ServerConfig.isValidBackendUrl('https://civicsense.example.com'), isTrue);
      expect(ServerConfig.isValidBackendUrl('http://10.0.2.2:8080'), isTrue);
      expect(ServerConfig.isValidBackendUrl('ftp://example.com'), isFalse);
      expect(ServerConfig.isValidBackendUrl('not-a-url'), isFalse);
    });

    test('flags cleartext HTTP only for non-local hosts', () {
      expect(ServerConfig.isCleartextNonLocal('http://10.0.2.2:8080'), isFalse);
      expect(ServerConfig.isCleartextNonLocal('http://localhost:8080'), isFalse);
      expect(ServerConfig.isCleartextNonLocal('https://api.example.com'), isFalse);
      expect(ServerConfig.isCleartextNonLocal('http://api.example.com'), isTrue);
    });
  });

  group('Model JSON serialization round-trips', () {
    test('AnalysisModel serializes and deserializes cleanly', () {
      final now = DateTime.utc(2026, 12, 14, 10, 0, 0);
      final original = AnalysisModel(
        id: 'analysis-001',
        imagePath: '/tmp/sample.jpg',
        imageType: 'image',
        timestamp: now,
        language: 'id',
        contextualDescription: 'Banjir di Jl. Merdeka',
        objects: [
          ObjectIdentification(
            name: 'Rescue Boat',
            description: 'Orange inflatable boat',
            confidence: 0.96,
            category: 'Emergency Equipment',
          ),
        ],
        metadata: MetadataModel(
          latitude: -6.2088,
          longitude: 106.8456,
          address: 'Jakarta Selatan',
          timestamp: now,
          deviceInfo: 'Pixel 8',
        ),
        userNotes: 'Air naik 10cm',
        syncStatus: 'complete',
      );

      final parsed = AnalysisModel.fromJson(original.toJson());
      expect(parsed.id, original.id);
      expect(parsed.contextualDescription, original.contextualDescription);
      expect(parsed.objects?.length, 1);
      expect(parsed.objects?.first.confidence, closeTo(0.96, 0.001));
      expect(parsed.metadata?.address, 'Jakarta Selatan');
      expect(parsed.syncStatus, 'complete');
    });

    test('NotesModel and MaintenanceModel deserialize defaults safely', () {
      final note = NotesModel(
        id: 'note-1',
        analysisId: 'analysis-001',
        content: 'Follow-up observation',
        createdAt: DateTime.utc(2026, 12, 14),
      );
      final roundTrip = NotesModel.fromJson(note.toJson());
      expect(roundTrip.analysisId, 'analysis-001');
      expect(roundTrip.content, 'Follow-up observation');

      final maint = MaintenanceModel.fromJson({
        'is_active': true,
        'message': 'Scheduled upgrade',
        'bypass_enabled': true,
      });
      expect(maint.isActive, isTrue);
      expect(maint.bypassEnabled, isTrue);
      expect(maint.bypassPin, isNull);
    });
  });
}
