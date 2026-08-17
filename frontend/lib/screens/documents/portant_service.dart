import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config.dart';

class PortantService {
  final SupabaseClient supabaseClient;
  final String portantApiKey;
  final String portantApiUrl;

  PortantService({
    required this.supabaseClient,
    required this.portantApiKey,
    this.portantApiUrl = 'https://api.portant.co/v0/',
  });

  /// Helper method to build headers
  Map<String, String> _buildHeaders(String token) {
    return {
      'Content-Type': 'application/json',
      'Authorization': portantApiKey, // Raw token without "Bearer"
    };
  }

  /// Helper method to handle API responses
  Map<String, dynamic> _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json.decode(response.body);
    } else {
      throw Exception(
        'Portant API error: ${response.statusCode} - ${response.body}',
      );
    }
  }

  /// Creates a new template in Portant
  Future<Map<String, dynamic>> createTemplate({
    required String name,
    required String fileBase64,
    required List<String> variables,
  }) async {
    try {
      final session = supabaseClient.auth.currentSession;
      if (session == null) {
        throw Exception('User not authenticated');
      }

      final response = await http.post(
        Uri.parse('${portantApiUrl}templates/'), // Note trailing slash
        headers: _buildHeaders(session.accessToken),
        body: json.encode({
          'name': name,
          'file': fileBase64,
          'variables': variables,
        }),
      );

      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to create template: $e');
    }
  }

  /// Gets all templates from Portant
  Future<List<Map<String, dynamic>>> getTemplates() async {
    try {
      final session = supabaseClient.auth.currentSession;
      if (session == null) {
        throw Exception('User not authenticated');
      }

      final response = await http.get(
        Uri.parse('${portantApiUrl}templates/'), // Note trailing slash
        headers: _buildHeaders(session.accessToken),
      );

      final data = _handleResponse(response);
      return List<Map<String, dynamic>>.from(data['document_templates'] ?? []);
    } catch (e) {
      throw Exception('Failed to get templates: $e');
    }
  }

  /// Generates a document using a Portant template
  Future<Map<String, dynamic>> generateDocument({
    required String templateId,
    required Map<String, dynamic> formData,
    required List<Map<String, dynamic>> signers,
    String? callbackUrl,
  }) async {
    try {
      final session = supabaseClient.auth.currentSession;
      if (session == null) {
        throw Exception('User not authenticated');
      }

      final response = await http.post(
        Uri.parse('${portantApiUrl}templates/$templateId/generate/'), // Note trailing slash
        headers: _buildHeaders(session.accessToken),
        body: json.encode({
          'data': {  // Wrapped in 'data' object as per Portant v0 API
            'form_data': formData,
            'signers': signers,
          },
          'callback_url': callbackUrl ?? '${AppConfig.backendUrl}/webhooks/portant',
        }),
      );

      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to generate document: $e');
    }
  }

  /// Gets the status of a generated document
  Future<Map<String, dynamic>> getDocumentStatus(String documentId) async {
    try {
      final session = supabaseClient.auth.currentSession;
      if (session == null) {
        throw Exception('User not authenticated');
      }

      final response = await http.get(
        Uri.parse('${portantApiUrl}documents/$documentId/'), // Note trailing slash
        headers: _buildHeaders(session.accessToken),
      );

      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to get document status: $e');
    }
  }

  /// Downloads a generated document
  Future<http.Response> downloadDocument(String documentId) async {
    try {
      final session = supabaseClient.auth.currentSession;
      if (session == null) {
        throw Exception('User not authenticated');
      }

      final response = await http.get(
        Uri.parse('${portantApiUrl}documents/$documentId/content/'), // Note trailing slash
        headers: _buildHeaders(session.accessToken),
      );

      if (response.statusCode >= 400) {
        throw Exception('Failed to download document: ${response.body}');
      }
      return response;
    } catch (e) {
      throw Exception('Failed to download document: $e');
    }
  }

  /// Cancels a pending document
  Future<void> cancelDocument(String documentId) async {
    try {
      final session = supabaseClient.auth.currentSession;
      if (session == null) {
        throw Exception('User not authenticated');
      }

      final response = await http.post(
        Uri.parse('${portantApiUrl}documents/$documentId/cancel/'), // Note trailing slash
        headers: _buildHeaders(session.accessToken),
      );

      _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to cancel document: $e');
    }
  }
}