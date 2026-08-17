import 'package:flutter/material.dart';
import 'package:officified_web/screens/home_contents/quick%20access/Lostfound.dart';
import 'package:officified_web/screens/home_contents/quick%20access/emergency.dart';
import '../models/stat_model.dart';
import '../../academics/academics_page.dart';
import '../quick access/notifications.dart';
import '../../other/bus_page.dart';
import '../../other/others_page.dart';

class RoleData {
  static List<String> getWidgetsForRole(String role) {
    Map<String, List<String>> roleWidgets = {
      "Student": ["Notifications", "Alerts", "Lost And Found", "Emergency"],
      "Faculty": ["Notifications", "Alerts", "Lost And Found", "Emergency"],
      "Parent": ["Notifications", "Alerts", "Lost And Found", "Emergency"],
      "Staff": ["Notifications", "Alerts", "Lost And Found", "Emergency"],
    };

    return roleWidgets[role] ?? [];
  }

  static List<IconData> getIconsForWidgets(String role) {
    final widgets = getWidgetsForRole(role);
    final icons = <IconData>[];
    
    for (final widget in widgets) {
      switch (widget) {
        case "Notifications":
          icons.add(Icons.notifications);
          break;
        case "Alerts":
          icons.add(Icons.warning);
          break;
        case "Lost and Found":
          icons.add(Icons.search);
          break;
        case "Emergency":
          icons.add(Icons.emergency);
          break;
        default:
          icons.add(Icons.circle);
      }
    }
    
    return icons;
  }

  static Map<String, StatInfo> getStatsForRole(String role) {
    switch (role) {
      case "Student":
        return {
          "Pending Assignments": StatInfo(Icons.assignment, "3 due this week"),
          "Attendance": StatInfo(Icons.calendar_today, "92% this semester"),
          "Next Class": StatInfo(Icons.access_time, "Mathematics at 10:30 AM"),
        };
      case "Faculty":
        return {
          "Classes Today": StatInfo(Icons.class_, "4 remaining"),
          "Pending Grades": StatInfo(Icons.grade, "2 classes"),
          "Office Hours": StatInfo(Icons.access_time, "2:00 PM - 4:00 PM"),
        };
      case "Parent":
        return {
          "Ward Attendance": StatInfo(Icons.person, "92% this semester"),
          "Pending Fees": StatInfo(Icons.payment, "None"),
          "Next PTA Meeting": StatInfo(Icons.group, "Mar 15, 2025"),
        };
      case "Staff":
        return {
          "Tasks Today": StatInfo(Icons.task, "5 pending"),
          "Team Updates": StatInfo(Icons.groups, "2 new messages"),
          "Next Meeting": StatInfo(Icons.meeting_room, "11:00 AM - Project Review"),
        };
      default:
        return {
          "Status": StatInfo(Icons.info, "No data available"),
        };
    }
  }

  static void navigateToWidget(BuildContext context, String widgetName,String role) {
    switch (widgetName) {
      case "Notifications":
        Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => const NotificationsScreen()),
        );
        break;
      case "Emergency":
         Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => EmergencyMedicinePage(role: role)),
        );
        break;
      case "Lost And Found":
         Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => LostFoundPage(role: role)),
        );
        break;
      
      default:
        // Default behavior or show a message for unimplemented widgets
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Navigation to $widgetName not implemented yet')),
        );
    }
  }

static List<Map<String, dynamic>> getSidebarOptionsForRole(String role) {
  Map<String, List<Map<String, dynamic>>> roleOptions = {
    "Student": [
      {
        "title": "Home",
        "icon": Icons.home,
        "items": <Map<String, dynamic>>[]
      },
      {
        "title": "Academics",
        "icon": Icons.school,
        "items": <Map<String, dynamic>>[
          {
            "title": "Exam Management", 
            "icon": Icons.book,
            "onTap": (BuildContext context) {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) =>  AcademicsPage(role: role)),
              );
            }
          },
        ]
      },
      {
        "title": "Documents",
        "icon": Icons.description,
        "items": <Map<String, dynamic>>[
          {"title": "View All", "icon": Icons.folder_open},
          {"title": "Request New", "icon": Icons.add_circle_outline},
          {"title": "Status", "icon": Icons.hourglass_bottom},
        ]
      },
      {
        "title": "Approvals",
        "icon": Icons.approval,
        "items": <Map<String, dynamic>>[
          {"title": "Pending", "icon": Icons.pending_actions},
          {"title": "Completed", "icon": Icons.check_circle_outline},
        ]
      },
      {
        "title": "Others",
        "icon": Icons.more_horiz,
        "items": <Map<String, dynamic>>[
          
          {
            "title": "Facility Management and Booking", 
            "icon": Icons.meeting_room,
            "onTap": (BuildContext context) {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => OthersPage(role: role)),
              );
            }
          },
        ]
      },
      {
            "title": "Bus Management", 
            "icon": Icons.directions_bus,
            "onTap": (BuildContext context) {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => BusPage(role: role)),
              );
            }
          },
      {
        "title": "Calendar",
        "icon": Icons.calendar_today,
        "items": <Map<String, dynamic>>[]
      },
    ],
    "Faculty": [
      {
        "title": "Home",
        "icon": Icons.home,
        "items": <Map<String, dynamic>>[]
      },
      {
        "title": "Academics",
        "icon": Icons.school,
        "items": <Map<String, dynamic>>[
          {
            "title": "Exam Management", 
            "icon": Icons.class_,
            "onTap": (BuildContext context) {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => AcademicsPage(role: role)),
              );
            }
          },
        ]
      },
      {
        "title": "Documents",
        "icon": Icons.description,
        "items": <Map<String, dynamic>>[
          {"title": "View All", "icon": Icons.folder_open},
          {"title": "Request New", "icon": Icons.add_circle_outline},
          {"title": "Status", "icon": Icons.hourglass_bottom},
        ]
      },
      {
        "title": "Approvals",
        "icon": Icons.approval,
        "items": <Map<String, dynamic>>[
          {"title": "Pending", "icon": Icons.pending_actions},
          {"title": "Completed", "icon": Icons.check_circle_outline},
        ]
      },
      {
        "title": "Facility",
        "icon": Icons.more_horiz,
        "items": <Map<String, dynamic>>[
          
          {
            "title": "Faculty Management and Booking", 
            "icon": Icons.auto_stories,
            "onTap": (BuildContext context) {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => OthersPage(title: "Faculty Resources", role: role)),
              );
            }
          },
        ]
      },
      {
            "title": "Bus Schedule", 
            "icon": Icons.directions_bus,
            "onTap": (BuildContext context) {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => BusPage(role: role)),
              );
            }
          },
      {
        "title": "Calendar",
        "icon": Icons.calendar_today,
        "items": <Map<String, dynamic>>[]
      },
    ],
    "Parent": [
      {
        "title": "Home",
        "icon": Icons.home,
        "items": <Map<String, dynamic>>[]
      },
      {
        "title": "Issued Documents",
        "icon": Icons.description,
        "items": <Map<String, dynamic>>[
          {"title": "Report Cards", "icon": Icons.insert_chart},
          {"title": "Certificates", "icon": Icons.card_membership},
          {"title": "Letters", "icon": Icons.mail},
        ]
      },
      {
        "title": "Approvals",
        "icon": Icons.approval,
        "items": <Map<String, dynamic>>[
          {"title": "Pending", "icon": Icons.pending_actions},
          {"title": "Completed", "icon": Icons.check_circle_outline},
        ]
      },
      {
        "title": "Calendar",
        "icon": Icons.calendar_today,
        "items": <Map<String, dynamic>>[]
      },
    ],
    "Staff": [
      {
        "title": "Home",
        "icon": Icons.home,
        "items": <Map<String, dynamic>>[]
      },
      {
        "title": "Academics",
        "icon": Icons.school,
        "items": <Map<String, dynamic>>[
          {
            "title": "Exams", 
            "icon": Icons.school,
            "onTap": (BuildContext context) {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => AcademicsPage(role: role)),
              );
            }
          },
        ]
      },
      {
        "title": "Documents",
        "icon": Icons.description,
        "items": <Map<String, dynamic>>[
          {"title": "View All", "icon": Icons.folder_open},
          {"title": "Request New", "icon": Icons.add_circle_outline},
          {"title": "Status", "icon": Icons.hourglass_bottom},
        ]
      },
      {
        "title": "Approvals",
        "icon": Icons.approval,
        "items": <Map<String, dynamic>>[
          {"title": "Pending", "icon": Icons.pending_actions},
          {"title": "Completed", "icon": Icons.check_circle_outline},
        ]
      },
      {
        "title": "Others",
        "icon": Icons.more_horiz,
        "items": <Map<String, dynamic>>[
          
          {
            "title": "Others", 
            "icon": Icons.meeting_room,
            "onTap": (BuildContext context) {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => OthersPage(role: role)),
              );
            }
          },
        ]
      },
      {
            "title": "Bus Management", 
            "icon": Icons.directions_bus,
            "onTap": (BuildContext context) {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => BusPage(role: role)),
              );
            }
          },
      {
        "title": "Academic Calendar",
        "icon": Icons.calendar_today,
        "items": <Map<String, dynamic>>[]
      },
    ],
  };

  return roleOptions[role] ?? [];
}
}