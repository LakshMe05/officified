import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../approvals/approval_model.dart';
import '../approvals/approval_service.dart';

class DocumentDetailsPage extends StatefulWidget {
  final ApprovalDocument document;
  final bool canApprove;
  final String role;
  final String username;
  final VoidCallback onApprove;

  const DocumentDetailsPage({
    super.key,
    required this.document,
    required this.canApprove,
    required this.role,
    required this.username,
    required this.onApprove,
  });

  @override
  State<DocumentDetailsPage> createState() => _DocumentDetailsPageState();
}

class _DocumentDetailsPageState extends State<DocumentDetailsPage> {
  final ApprovalService _approvalService = ApprovalService();
  final _commentController = TextEditingController();
  bool _isApproving = false;
  bool _isFileAccessible = false;

  @override
  void initState() {
    super.initState();
    _checkFileAccessibility();
  }

  void _checkFileAccessibility() {
    setState(() {
      _isFileAccessible = widget.document.fileUrl.isNotEmpty;
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _approveDocument() async {
    if (!mounted) return;
    setState(() => _isApproving = true);
    
    try {
      final success = await _approvalService.approveDocument(
        widget.document.id,
        _commentController.text.isEmpty ? null : _commentController.text,
      );

      if (!mounted) return;
      
      if (success) {
        widget.onApprove();
        await Future.delayed(const Duration(milliseconds: 300));
        
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Document approved successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to approve document'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isApproving = false);
      }
    }
  }

  Future<void> _openFile() async {
    try {
      final url = widget.document.fileUrl;
      if (url.isEmpty) throw Exception('File URL is empty');
      
      final encodedUrl = Uri.parse(url);
      if (await canLaunchUrl(encodedUrl)) {
        await launchUrl(
          encodedUrl,
          mode: LaunchMode.externalApplication,
        );
      } else {
        throw Exception('Could not launch URL');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error opening file: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.document.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _openFile,
            tooltip: 'Open Document',
          ),
        ],
      ),
      floatingActionButton: widget.canApprove
          ? FloatingActionButton.extended(
              onPressed: _isApproving ? null : _approveDocument,
              icon: const Icon(Icons.check_circle),
              label: const Text('Approve'),
              backgroundColor: _isApproving ? Colors.grey : Colors.green,
            )
          : null,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Icon(
                        ApprovalDocument.getIconForFileType(widget.document.fileType),
                        size: 72,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.document.title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.document.description,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const Divider(height: 32),
                    _buildInfoRow('Status', 
                      ApprovalDocument.getStatusText(widget.document.status),
                      textColor: ApprovalDocument.getStatusColor(widget.document.status),
                    ),
                    _buildInfoRow('Submitted By', 
                      '${widget.document.submittedBy} (${widget.document.submitterRole})'),
                    _buildInfoRow('Submitted On', 
                      _formatDateTime(widget.document.submittedOn)),
                    _buildInfoRow('File Type', 
                      widget.document.fileType.toUpperCase()),
                    _buildInfoRow('Approvers', 
                      widget.document.approverEmails.join(', ')),
                    
                    if (widget.document.status == ApprovalStatus.approved) ...[
                      const Divider(height: 32),
                      _buildInfoRow('Approved By', 
                        widget.document.approvedBy ?? 'Unknown'),
                      _buildInfoRow('Approved On', 
                        widget.document.approvedOn != null 
                          ? _formatDateTime(widget.document.approvedOn!) 
                          : 'N/A'),
                      if (widget.document.comments != null && widget.document.comments!.isNotEmpty)
                        _buildInfoRow('Comments', widget.document.comments!),
                    ],
                  ],
                ),
              ),
            ),
            
            if (widget.canApprove) ...[
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Approval Comments',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _commentController,
                        decoration: const InputDecoration(
                          hintText: 'Add comments (optional)',
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Document Preview',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Container(
                        width: double.infinity,
                        height: 300,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              ApprovalDocument.getIconForFileType(widget.document.fileType),
                              size: 64,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _isFileAccessible 
                                ? 'File is ready for viewing'
                                : 'File is not accessible',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton.icon(
                              onPressed: _isFileAccessible ? _openFile : null,
                              icon: const Icon(Icons.visibility),
                              label: const Text('View Document'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? textColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.black54,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: textColor,
                fontWeight: textColor != null ? FontWeight.bold : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}