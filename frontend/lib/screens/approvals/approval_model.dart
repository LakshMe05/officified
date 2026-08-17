import 'package:flutter/material.dart';

enum ApprovalStatus {
  pending,
  approved,
}

class ApprovalDocument {
  final int id;
  final String title;
  final String description;
  final String submittedBy;
  final String submitterRole;
  final DateTime submittedOn;
  final String fileUrl;
  final String fileType;
  final ApprovalStatus status;
  final List<String> approverEmails;
  final String? approvedBy;
  final DateTime? approvedOn;
  final String? comments;

  ApprovalDocument({
    this.id = 0,
    required this.title,
    required this.description,
    required this.submittedBy,
    required this.submitterRole,
    required this.submittedOn,
    required this.fileUrl,
    required this.fileType,
    required this.status,
    required this.approverEmails,
    this.approvedBy,
    this.approvedOn,
    this.comments,
  });

  factory ApprovalDocument.fromJson(Map<String, dynamic> json) {
    return ApprovalDocument(
      id: (json['id'] is int) ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      title: json['title'],
      description: json['description'],
      submittedBy: json['submitted_by'],
      submitterRole: json['submitter_role'],
      submittedOn: DateTime.parse(json['submitted_on']),
      fileUrl: json['file_url'],
      fileType: json['file_type'],
      status: ApprovalStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => ApprovalStatus.pending,
      ),
      approverEmails: List<String>.from(json['approver_emails'] ?? []),
      approvedBy: json['approved_by'],
      approvedOn: json['approved_on'] != null 
          ? DateTime.parse(json['approved_on']) 
          : null,
      comments: json['comments'],
    );
  }

  static IconData getIconForFileType(String fileType) {
    switch (fileType.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
        return Icons.description;
      case 'jpg':
      case 'jpeg':
      case 'png':
        return Icons.image;
      default:
        return Icons.insert_drive_file;
    }
  }

  static Color getStatusColor(ApprovalStatus status) {
    switch (status) {
      case ApprovalStatus.pending:
        return Colors.orange;
      case ApprovalStatus.approved:
        return Colors.green;
    }
  }

  static String getStatusText(ApprovalStatus status) {
    switch (status) {
      case ApprovalStatus.pending:
        return 'Pending';
      case ApprovalStatus.approved:
        return 'Approved';
    }
  }
}