import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:email_validator/email_validator.dart';
import '../approvals/approval_model.dart';
import 'package:flutter/foundation.dart';
import '../approvals/approval_service.dart';
import 'package:uuid/uuid.dart';

class DocumentSubmissionPage extends StatefulWidget {
  final String role;
  final String username;

  const DocumentSubmissionPage({
    super.key,
    required this.role,
    required this.username,
  });

  @override
  State<DocumentSubmissionPage> createState() => _DocumentSubmissionPageState();
}

class _DocumentSubmissionPageState extends State<DocumentSubmissionPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _approversController = TextEditingController();
  String _selectedFileType = 'pdf';
  bool _isSubmitting = false;
  dynamic _selectedFile;
  String _fileName = '';
  bool _fileSelected = false;
  final List<String> _fileTypes = ['pdf', 'doc', 'docx', 'jpg', 'png', 'jpeg'];
  final SupabaseClient _supabase = Supabase.instance.client;
  final ApprovalService _approvalService = ApprovalService();
  final Uuid _uuid = const Uuid();

  Future<String> _getUserRole() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('profiles')
          .select('role')
          .eq('id', userId)
          .maybeSingle();

      return response?['role']?.toString() ?? 'Unknown';
    } catch (e) {
      if (e is PostgrestException && e.code == 'PGRST116') {
        return 'Unregistered';
      }
      return 'Unknown';
    }
  }

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: _fileTypes,
        withData: kIsWeb,
      );

      if (result != null) {
        setState(() {
          if (kIsWeb) {
            final webFile = result.files.single;
            _selectedFile = webFile;
            _fileName = webFile.name;
          } else {
            _selectedFile = File(result.files.single.path!);
            _fileName = result.files.single.name;
          }
          _fileSelected = true;
          final extension = _fileName.split('.').last.toLowerCase();
          if (_fileTypes.contains(extension)) {
            _selectedFileType = extension;
          }
        });
      }
    } catch (e) {
      _showErrorSnackbar('Error picking file: ${e.toString()}');
    }
  }

  Future<void> _submitDocument() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_fileSelected) {
      _showErrorSnackbar('No file selected');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
  final user = _supabase.auth.currentUser;
  if (user == null) throw Exception('User not authenticated');

  // Handle file upload
  final fileExtension = _fileName.split('.').last.toLowerCase();
  final uniqueId = _uuid.v4();
  final filePath = '${user.id}/$uniqueId.$fileExtension';

  // Platform-specific file handling
  if (kIsWeb) {
  final webFile = _selectedFile as PlatformFile;
  await _supabase.storage
      .from('documents')
      .uploadBinary(filePath, webFile.bytes!); // Use uploadBinary for web
} else {
  final file = _selectedFile as File;
  await _supabase.storage
      .from('documents')
      .upload(filePath, file); // Use upload for mobile/desktop
}

  final fileUrl = _supabase.storage
      .from('documents')
      .getPublicUrl(filePath);

  final approvers = _approversController.text
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty && EmailValidator.validate(e))
      .toList();

  if (approvers.isEmpty) {
    throw Exception('At least one valid approver email required');
  }

  final document = ApprovalDocument(
    id: 0,
    title: _titleController.text,
    description: _descriptionController.text,
    submittedBy: user.id,
    submitterRole: await _getUserRole(),
    submittedOn: DateTime.now(),
    fileUrl: fileUrl,
    fileType: fileExtension,
    status: ApprovalStatus.pending,
    approverEmails: approvers,
  );

  final success = await _approvalService.submitDocument(document);
  
  if (success) {
    _showSuccessSnackbar('Document submitted successfully!');
    Navigator.pop(context, true);
  } else {
    _showErrorSnackbar('Submission failed. Please try again.');
  }
} catch (e) {
      final errorMessage = e.toString().replaceAll('Exception: ', '');
      _showErrorSnackbar('Submission failed: $errorMessage');
      debugPrint('Error details: $e');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Submit Document'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.title),
                ),
                validator: (value) => value?.isEmpty ?? true ? 'Required field' : null,
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _descriptionController,
                decoration: InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.description),
                ),
                maxLines: 3,
                validator: (value) => value?.isEmpty ?? true ? 'Required field' : null,
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _approversController,
                decoration: InputDecoration(
                  labelText: 'Approver Emails (comma separated)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.email),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Required field';
                  final emails = value.split(',').map((e) => e.trim()).toList();
                  if (emails.any((email) => !EmailValidator.validate(email))) {
                    return 'Enter valid email addresses';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              _buildFileUploadSection(),
              const SizedBox(height: 30),
              _buildSubmitButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFileUploadSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Attach Document',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 10),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                if (_fileSelected)
                  _buildSelectedFilePreview()
                else
                  _buildUploadButton(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedFilePreview() {
    return ListTile(
      leading: Icon(
        ApprovalDocument.getIconForFileType(_selectedFileType),
        size: 40,
        color: Colors.blue,
      ),
      title: Text(
        _fileName,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: IconButton(
        icon: const Icon(Icons.close),
        onPressed: () => setState(() {
          _selectedFile = null;
          _fileName = '';
          _fileSelected = false;
        }),
      ),
    );
  }

  Widget _buildUploadButton() {
    return InkWell(
      onTap: _isSubmitting ? null : _pickFile,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_upload, size: 40, color: Colors.grey),
            const SizedBox(height: 10),
            Text(
              'Tap to select file',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.grey,
                  ),
            ),
            Text(
              'Supported formats: ${_fileTypes.join(', ')}',
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return ElevatedButton.icon(
      onPressed: _isSubmitting ? null : _submitDocument,
      icon: _isSubmitting 
          ? const CircularProgressIndicator(color: Colors.white)
          : const Icon(Icons.send),
      label: Text(_isSubmitting ? 'Submitting...' : 'Submit Document'),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}