import 'package:supabase_flutter/supabase_flutter.dart';

class TemplateService {
  final SupabaseClient supabaseClient;

  TemplateService({required this.supabaseClient});

  Future<List<Map<String, dynamic>>> getTemplates(String? userRole) async {
    try {
      final role = userRole?.toLowerCase() ?? '';
      
      if (role == 'staff') {
        final response = await supabaseClient
            .from('document_templates')
            .select()
            .order('created_at', ascending: false);
        return List<Map<String, dynamic>>.from(response);
      }

      final response = await supabaseClient
          .from('document_templates')
          .select()
          .contains('allowed_roles', [role])
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw Exception('Failed to fetch templates: $e');
    }
  }

  Future<void> addTemplate(Map<String, dynamic> template) async {
    try {
      if (template['allowed_roles'] is! List) {
        template['allowed_roles'] = [template['allowed_roles']].whereType<String>().toList();
      }
      
      // Convert roles to lowercase
      template['allowed_roles'] = (template['allowed_roles'] as List<dynamic>)
          .map((role) => role.toString().toLowerCase())
          .toList();
      
      await supabaseClient.from('document_templates').insert(template);
    } catch (e) {
      throw Exception('Failed to add template: $e');
    }
  }

  Future<void> updateTemplate(String id, Map<String, dynamic> updates) async {
    try {
      updates['updated_at'] = DateTime.now().toUtc().toIso8601String();
      
      if (updates.containsKey('allowed_roles')) {
        if (updates['allowed_roles'] is! List) {
          updates['allowed_roles'] = [updates['allowed_roles']].whereType<String>().toList();
        }
        // Convert roles to lowercase
        updates['allowed_roles'] = (updates['allowed_roles'] as List<dynamic>)
            .map((role) => role.toString().toLowerCase())
            .toList();
      }
      
      await supabaseClient
          .from('document_templates')
          .update(updates)
          .eq('id', id);
    } catch (e) {
      throw Exception('Failed to update template: $e');
    }
  }

  Future<void> deleteTemplate(String id) async {
    try {
      await supabaseClient
          .from('document_templates')
          .delete()
          .eq('id', id);
    } catch (e) {
      throw Exception('Failed to delete template: $e');
    }
  }
}