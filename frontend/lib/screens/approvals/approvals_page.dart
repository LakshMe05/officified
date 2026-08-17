import 'package:flutter/material.dart';
import 'package:flutter_shimmer/flutter_shimmer.dart';
import '../approvals/approval_model.dart';
import '../approvals/approval_service.dart';
import './submission_page.dart';
import 'document_details_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ApprovalsPage extends StatefulWidget {
  final String role;
  final String username;

  const ApprovalsPage({
    super.key,
    required this.role,
    required this.username,
  });

  @override
  State<ApprovalsPage> createState() => _ApprovalsPageState();
}

class _ApprovalsPageState extends State<ApprovalsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApprovalService _approvalService = ApprovalService();
  bool _isLoading = true;
  List<ApprovalDocument> _pendingDocuments = [];
  List<ApprovalDocument> _approvedDocuments = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    setState(() => _isLoading = true);
    try {
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser == null) throw Exception('User not authenticated');

      if (_approvalService.isStaff(widget.role)) {
        _pendingDocuments = await _approvalService.getAllDocuments(approved: false);
        _approvedDocuments = await _approvalService.getAllDocuments(approved: true);
      } else {
        final submittedDocs = await _approvalService.getDocumentsBySubmitter(currentUser.id);
        final approvalDocs = await _approvalService.getDocumentsForApproval(currentUser.email!);
        
        _pendingDocuments = [
          ...submittedDocs.where((d) => d.status == ApprovalStatus.pending),
          ...approvalDocs.where((d) => d.status == ApprovalStatus.pending)
        ];
        
        _approvedDocuments = [
          ...submittedDocs.where((d) => d.status == ApprovalStatus.approved),
          ...approvalDocs.where((d) => d.status == ApprovalStatus.approved)
        ];
      }
    } catch (e) {
      if (mounted) _showErrorSnackbar('Error loading documents: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _navigateToSubmission() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DocumentSubmissionPage(
          role: widget.role,
          username: widget.username,
        ),
      ),
    );
    if (result == true && mounted) _loadDocuments();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Approvals'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Approved'),
            Tab(text: 'History'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDocuments,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToSubmission,
        icon: const Icon(Icons.add),
        label: const Text('New Submission'),
      ),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/background.jpg'),
            fit: BoxFit.cover,
            opacity: 0.2,
          ),
        ),
        child: _isLoading
            ? _buildLoadingShimmer()
            : RefreshIndicator(
                onRefresh: _loadDocuments,
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildDocumentsList(_pendingDocuments),
                    _buildDocumentsList(_approvedDocuments),
                    _buildHistoryList(),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildLoadingShimmer() {
    return ListView.builder(
      itemCount: 5,
      itemBuilder: (context, index) => const ListTileShimmer(),
    );
  }

  Widget _buildDocumentsList(List<ApprovalDocument> docs) {
    if (docs.isEmpty) return _buildEmptyState('No documents found');
    
    return ListView.builder(
      itemCount: docs.length,
      itemBuilder: (context, index) => _buildDocumentCard(docs[index]),
    );
  }

  Widget _buildHistoryList() {
    return FutureBuilder<List<ApprovalDocument>>(
      future: _loadUserHistoryDocuments(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingShimmer();
        }
        if (snapshot.hasError) return _buildEmptyState('Error loading history');
        
        final docs = snapshot.data ?? [];
        if (docs.isEmpty) return _buildEmptyState('No history available');
        
        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) => _buildHistoryItem(docs[index]),
        );
      },
    );
  }

  Future<List<ApprovalDocument>> _loadUserHistoryDocuments() async {
    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser == null) return [];

    final submittedDocs = await _approvalService.getDocumentsBySubmitter(currentUser.id);
    final approvalDocs = await _approvalService.getDocumentsForApproval(currentUser.email!);
    
    final allDocs = {...submittedDocs, ...approvalDocs}.toList();
    allDocs.sort((a, b) => b.submittedOn.compareTo(a.submittedOn));
    
    return allDocs;
  }

  Widget _buildDocumentCard(ApprovalDocument doc) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(
          ApprovalDocument.getIconForFileType(doc.fileType),
          color: ApprovalDocument.getStatusColor(doc.status),
          size: 36,
        ),
        title: Text(doc.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${doc.submittedBy} • ${_formatDate(doc.submittedOn)}'),
            Chip(
              label: Text(
                ApprovalDocument.getStatusText(doc.status),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              backgroundColor: ApprovalDocument.getStatusColor(doc.status),
            ),
            if (doc.approverEmails.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Approvers: ${doc.approverEmails.join(', ')}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
          ],
        ),
        trailing: _approvalService.canUserApprove(doc)
            ? IconButton(
                icon: const Icon(Icons.check_circle),
                color: Colors.green,
                onPressed: () => _showApprovalDialog(doc),
              )
            : null,
        onTap: () => _viewDocumentDetails(doc),
      ),
    );
  }

  Widget _buildHistoryItem(ApprovalDocument doc) {
    return ListTile(
      leading: Icon(
        ApprovalDocument.getIconForFileType(doc.fileType),
        color: ApprovalDocument.getStatusColor(doc.status),
      ),
      title: Text(doc.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Submitted: ${_formatDate(doc.submittedOn)}'),
          Text('Status: ${ApprovalDocument.getStatusText(doc.status)}'),
        ],
      ),
      trailing: Text(doc.submitterRole),
      onTap: () => _viewDocumentDetails(doc),
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.folder_open, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  void _viewDocumentDetails(ApprovalDocument document) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DocumentDetailsPage(
          document: document,
          canApprove: _approvalService.canUserApprove(document),
          role: widget.role,
          username: widget.username,
          onApprove: () => _loadDocuments(),
        ),
      ),
    );
  }

  void _showApprovalDialog(ApprovalDocument document) {
    final commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Approve ${document.title}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Submitted by: ${document.submittedBy}'),
            Text('Date: ${_formatDate(document.submittedOn)}'),
            const SizedBox(height: 16),
            TextField(
              controller: commentController,
              decoration: const InputDecoration(
                labelText: 'Comments (Optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final navigator = Navigator.of(dialogContext);

              showDialog(
                context: dialogContext,
                barrierDismissible: false,
                builder: (_) => const Center(child: CircularProgressIndicator()),
              );

              try {
                final success = await _approvalService.approveDocument(
                  document.id,
                  commentController.text.isEmpty ? null : commentController.text,
                );

                navigator.pop(); 
                if (mounted) {
                  if (success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Document approved successfully'),
                        backgroundColor: Colors.green,
                      ),
                    );
                    _loadDocuments();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Failed to approve document'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              } catch (e) {
                navigator.pop();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: ${e.toString()}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('APPROVE'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _showErrorSnackbar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}