import 'package:supabase_flutter/supabase_flutter.dart';
import 'approval_model.dart';
import 'package:flutter/foundation.dart';

class ApprovalService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<ApprovalDocument>> getAllDocuments({bool approved = false}) async {
    final response = await _supabase
        .from('approvals')
        .select('*')
        .eq('status', approved ? 'approved' : 'pending')
        .order('submitted_on', ascending: false);
    return response.map<ApprovalDocument>((doc) => ApprovalDocument.fromJson(doc)).toList();
  }

  Future<List<ApprovalDocument>> getDocumentsBySubmitter(String userId) async {
    final response = await _supabase
        .from('approvals')
        .select('*')
        .eq('submitted_by', userId)
        .order('submitted_on', ascending: false);
    return response.map<ApprovalDocument>((doc) => ApprovalDocument.fromJson(doc)).toList();
  }

  Future<List<ApprovalDocument>> getDocumentsForApproval(String userEmail) async {
    final response = await _supabase
        .from('approvals')
        .select('*')
        .contains('approver_emails', [userEmail])
        .order('submitted_on', ascending: false);
    return response.map<ApprovalDocument>((doc) => ApprovalDocument.fromJson(doc)).toList();
  }

  Future<bool> submitDocument(ApprovalDocument document) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    try {
      await _supabase.from('approvals').insert({
        'title': document.title,
        'description': document.description,
        'submitted_by': document.submittedBy,
        'submitter_role': document.submitterRole,
        'submitted_on': document.submittedOn.toIso8601String(),
        'file_url': document.fileUrl,
        'file_type': document.fileType,
        'status': document.status.name,
        'approver_emails': document.approverEmails,
      }).select('id').single();
      return true;
    } catch (e) {
      debugPrint('Submission failed: $e');
      final errorMessage = e.toString();
      if (errorMessage.contains('permission denied')) {
        throw Exception('Permission denied. Check your submission privileges.');
      } else if (errorMessage.contains('approver_emails')) {
        throw Exception('At least one valid approver email is required');
      }
      throw Exception('Failed to submit document. Please try again.');
    }
  }

  bool canUserApprove(ApprovalDocument doc) {
    final user = _supabase.auth.currentUser;
    return user != null && 
           doc.approverEmails.contains(user.email!) &&
           doc.status == ApprovalStatus.pending;
  }

  bool isStaff(String role) => role.toLowerCase() == "staff";

  Future<bool> approveDocument(int documentId, String? comments) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return false;

    try {
      await _supabase
          .from('approvals')
          .update({
            'status': 'approved',
            'approved_by': user.email,
            'approved_on': DateTime.now().toIso8601String(),
            'comments': comments,
          })
          .eq('id', documentId)
          .contains('approver_emails', [user.email!])
          .eq('status', 'pending')
          .select()
          .single();
      return true;
    } catch (e) {
      debugPrint('Approval error: $e');
      return false;
    }
  }
}