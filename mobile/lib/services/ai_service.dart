import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../config/app_localizations.dart';
import '../config/server_config.dart';

/// Multimodal Visual AI Analyzer powered by Google Gemini 2.5 Flash.
/// Security & bug fixes:
/// - Passes Gemini API key via `x-goog-api-key` header (instead of `?key=` URL query string)
/// - Aligns prompt JSON fields 1:1 with AnalysisModel (technical + historical fields)
/// - Supports native prompts for all 4 app locales: en, id, ja, zh
/// - Handles JSON array responses safely without cast errors
/// - Avoids corrupting escaped quotes during JSON repair
class AIService {
  final Dio _dio = Dio();

  AIService() {
    _dio.options.headers = {'Content-Type': 'application/json'};
  }

  Future<Map<String, dynamic>> analyzeImage({
    required String imagePath,
    required BuildContext context,
  }) async {
    final localizations = AppLocalizations.of(context);
    final localeCode = Localizations.localeOf(context).languageCode;

    try {
      final imageFile = File(imagePath);
      final imageBytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(imageBytes);
      final mimeType = _getMimeType(imagePath);
      final prompt = _createAnalysisPrompt(localeCode);
      final apiKey = await ServerConfig.geminiApiKey;

      final requestBody = {
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {
                'inline_data': {'mime_type': mimeType, 'data': base64Image},
              },
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.3,
          'topK': 40,
          'topP': 0.95,
          'maxOutputTokens': 8192,
          'responseMimeType': 'application/json',
        },
      };

      final response = await _dio.post<dynamic>(
        ServerConfig.geminiBaseUrl,
        data: requestBody,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': apiKey,
          },
          receiveTimeout: const Duration(seconds: 90),
          sendTimeout: const Duration(seconds: 90),
        ),
      );

      if (response.statusCode == 200 && response.data is Map) {
        final responseMap = response.data as Map<dynamic, dynamic>;
        final candidates = responseMap['candidates'];
        if (candidates is List && candidates.isNotEmpty) {
          final firstCandidate = candidates[0];
          final contentMap = firstCandidate is Map ? firstCandidate['content'] : null;
          final parts = contentMap is Map ? contentMap['parts'] : null;
          if (parts is List && parts.isNotEmpty) {
            final firstPart = parts[0];
            final content = (firstPart is Map ? (firstPart['text'] ?? '') : '').toString();
            if (content.isNotEmpty) {
              return _parseAIResponse(content, localizations);
            }
          }
        }
        return _createFallbackResponse(localizations, 'Invalid AI response format');
      }

      return _createFallbackResponse(localizations, 'No response from AI');
    } on DioException catch (e) {
      if (e.response?.statusCode == 429) {
        return {'success': false, 'error': localizations.errorRateLimit};
      } else if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
        return {'success': false, 'error': localizations.errorInvalidApiKey};
      }
      return {'success': false, 'error': 'AI service error: ${e.message}'};
    } catch (e) {
      if (e.toString().contains('No API key configured')) {
        return {
          'success': false,
          'error':
              'No API key configured. Please add a Gemini API key in Settings > API Key Management.',
        };
      }
      return _createFallbackResponse(localizations, e.toString());
    }
  }

  Map<String, dynamic> _parseAIResponse(
    String rawContent,
    AppLocalizations localizations,
  ) {
    final cleaned = rawContent
        .replaceAll(RegExp(r'```(?:json)?', caseSensitive: false), '')
        .replaceAll('```', '')
        .trim();

    // Strategy 1: Direct decode
    final direct = _tryDecodeMap(cleaned);
    if (direct != null && _validateJsonStructure(direct)) {
      return {'success': true, 'data': _ensureRequiredStructure(direct)};
    }

    // Strategy 2: Extract outermost JSON object & strip trailing commas
    final match = RegExp(r'\{.*\}', dotAll: true).firstMatch(cleaned);
    if (match != null) {
      final candidate = _cleanMinorJsonIssues(match.group(0)!);
      final repaired = _tryDecodeMap(candidate);
      if (repaired != null && _validateJsonStructure(repaired)) {
        return {'success': true, 'data': _ensureRequiredStructure(repaired)};
      }
    }

    // Strategy 3: Plain-text fallback preserving description
    final plainDesc = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (plainDesc.isNotEmpty) {
      return {
        'success': true,
        'data': _ensureRequiredStructure({
          'contextual_description':
              plainDesc.length > 600 ? '${plainDesc.substring(0, 600)}...' : plainDesc,
        }),
        'info': 'Parsed from plain-text response',
      };
    }

    return _createFallbackResponse(localizations, 'Unable to parse AI response');
  }

  Map<String, dynamic>? _tryDecodeMap(String input) {
    try {
      final decoded = json.decode(input);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is List && decoded.isNotEmpty && decoded.first is Map) {
        return Map<String, dynamic>.from(decoded.first as Map<dynamic, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  String _cleanMinorJsonIssues(String content) {
    var out = content.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '');
    out = out.replaceAll(RegExp(r',\s*}'), '}');
    out = out.replaceAll(RegExp(r',\s*]'), ']');
    return out;
  }

  Map<String, dynamic> _createFallbackResponse(
    AppLocalizations localizations,
    String reason,
  ) {
    return {
      'success': true,
      'data': _ensureRequiredStructure({
        'contextual_description': '${localizations.incompleteResponse}. $reason',
      }),
      'warning': reason,
    };
  }

  Map<String, dynamic> _ensureRequiredStructure(Map<String, dynamic> data) {
    final result = Map<String, dynamic>.from(data);
    result['contextual_description'] ??= 'No description available';
    result['objects'] = result['objects'] is List ? result['objects'] : <dynamic>[];
    result['persons'] = result['persons'] is List ? result['persons'] : <dynamic>[];
    result['technical'] = result['technical'] is Map ? result['technical'] : <String, dynamic>{};
    result['historical'] = result['historical'] is Map ? result['historical'] : <String, dynamic>{};
    result['relationships'] = result['relationships'] is List ? result['relationships'] : <dynamic>[];

    // Normalize legacy `significance` key into `historical_significance` if returned
    final hist = Map<String, dynamic>.from(result['historical'] as Map<dynamic, dynamic>);
    if ((hist['historical_significance'] == null ||
            hist['historical_significance'].toString().isEmpty) &&
        hist['significance'] != null) {
      hist['historical_significance'] = hist['significance'];
    }
    result['historical'] = hist;
    return result;
  }

  bool _validateJsonStructure(Map<String, dynamic> data) {
    if (!data.containsKey('contextual_description')) return false;
    if (data.containsKey('objects') && data['objects'] is! List) return false;
    if (data.containsKey('persons') && data['persons'] is! List) return false;
    if (data.containsKey('relationships') && data['relationships'] is! List) return false;
    return true;
  }

  String _createAnalysisPrompt(String language) {
    final languageInstruction = switch (language) {
      'id' => 'Respond in Indonesian (Bahasa Indonesia).',
      'ja' => 'Respond in Japanese (日本語).',
      'zh' => 'Respond in Traditional Chinese (繁體中文).',
      _ => 'Respond in English.',
    };

    return '''Analyze this civic/field image carefully and return ONLY valid JSON matching the exact schema below.
$languageInstruction
Do not wrap in markdown code fences and do not add extra commentary.

{
  "contextual_description": "Comprehensive, objective description of the scene, civic issue, or event",
  "objects": [
    {
      "name": "Object or emblem name",
      "description": "Detailed visual description and visible text/markings",
      "confidence": 0.95,
      "category": "Category (e.g., Infrastructure, Emergency Equipment, Vehicle, Sign)"
    }
  ],
  "persons": [
    {
      "name": "Recognizable public figure or descriptive role (e.g., Unidentified Rescue Officer)",
      "position": "Role or title",
      "affiliation": "Agency or organization if visibly marked, otherwise Unknown",
      "biography": "Brief contextual note based solely on visible cues",
      "confidence": 0.85
    }
  ],
  "technical": {
    "model": "Equipment/vehicle/structure model if identifiable, else Unknown",
    "manufacturer": "Manufacturer if identifiable, else Unknown",
    "year_of_production": "Estimated era or year if identifiable, else Unknown",
    "specifications": "Visible technical characteristics",
    "common_usage": "Typical real-world usage"
  },
  "historical": {
    "era": "Time period (e.g., Contemporary 21st century)",
    "historical_significance": "Civic, social, or historical relevance of the scene",
    "related_events": "Related context or events if clearly indicated",
    "cultural_context": "Relevant local or civic context"
  },
  "relationships": [
    {
      "entity1": "First entity",
      "entity2": "Second entity",
      "relationship_type": "Interaction type (e.g., Assistance, Confrontation, Usage)",
      "description": "Explanation of the observed relationship"
    }
  ]
}''';
  }

  String _getMimeType(String filePath) {
    switch (filePath.split('.').last.toLowerCase()) {
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }
}
