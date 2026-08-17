import 'package:flutter/material.dart';

class ThemeUtils {
  static Color getRoleColor(String role) {
    switch (role) {
      case "Student":
        return Colors.blue;
      case "Faculty":
        return Colors.purple;
      case "Parent":
        return Colors.orange;
      case "Staff":
        return Colors.teal;
      default:
        return Colors.blue;
    }
  }

  static IconData getRoleIcon(String role) {
    switch (role) {
      case "Student":
        return Icons.school;
      case "Faculty":
        return Icons.person;
      case "Parent":
        return Icons.family_restroom;
      case "Staff":
        return Icons.badge;
      default:
        return Icons.person;
    }
  }

  static Color getColorForWidget(int index) {
    final colors = [
      const Color(0xFF4A6FE3), // Blue
      const Color(0xFFE6704A), // Orange
      const Color(0xFF4CAF50), // Green
      const Color(0xFFAB47BC), // Purple
      const Color(0xFF26A69A), // Teal
      const Color(0xFFEC407A), // Pink
    ];
    
    return colors[index % colors.length];
  }

  static String getDescriptionForWidget(String widget) {
    Map<String, String> descriptions = {
      "Notifications": "View all your recent notifications",
      "Alerts": "Important alerts and announcements",
      "Events": "Upcoming events and activities",
      "Updates": "Latest system and feature updates",
      "Emergency": "Emergency contacts and procedures",
    };
    
    return descriptions[widget] ?? "View details";
  }
}