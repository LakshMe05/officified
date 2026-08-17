import 'package:flutter/material.dart';
import 'package:officified_web/screens/home_contents/quick%20access/Lostfound.dart';
import 'package:officified_web/screens/home_contents/quick%20access/emergency.dart';
import 'package:officified_web/screens/other/bus_page.dart';
import 'package:officified_web/screens/other/others_page.dart';
import 'dart:math' as math;
import '../utils/theme_utils.dart';
import '../data/role_data.dart';
import '../../calendar/calendar_page.dart';
import '../../documents/template_management_screen.dart';
import '../../academics/academics_page.dart';
import '../quick access/notifications.dart';
import '../../approvals/approvals_page.dart';
import '../profile/profile_screen.dart';
import '../home_page.dart';

class AppDrawer extends StatelessWidget {
  final String role;
  final AnimationController animationController;
  
  const AppDrawer({
    super.key,
    required this.role,
    required this.animationController,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      child: Drawer(
        elevation: 5,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topRight: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                ThemeUtils.getRoleColor(role).withOpacity(0.05),
                Colors.white,
              ],
            ),
          ),
          child: Column(
            children: [
              DrawerHeader(
                role: role,
                animationController: animationController,
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    children: buildSidebarOptions(role),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  List<Widget> buildSidebarOptions(String role) {
    final options = RoleData.getSidebarOptionsForRole(role);
    
    return options.map((option) {
      return ExpandableMenuItem(
        option: option,
        role: role,
      );
    }).toList();
  }
}

// Modified ExpandableMenuItem widget to handle direct navigation
class ExpandableMenuItem extends StatefulWidget {
  final Map<String, dynamic> option;
  final String role;
  
  const ExpandableMenuItem({
  required this.option,
  required this.role,
  super.key,
});

  @override
  State<ExpandableMenuItem> createState() => _ExpandableMenuItemState();
}

class _ExpandableMenuItemState extends State<ExpandableMenuItem> {
  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        widget.option["icon"] as IconData,
        color: ThemeUtils.getRoleColor(widget.role),
      ),
      title: Text(
        widget.option["title"] as String,
        style: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: () {
        // Close the drawer first
        Navigator.pop(context);
        
        // Then navigate based on the title
        switch(widget.option["title"]) {
          // In _ExpandableMenuItemState build method, update navigation cases:
case "Academics":
  Navigator.of(context).push(
    MaterialPageRoute(builder: (context) => AcademicsPage(role: widget.role)),
  );
  break;
case "Documents":
  Navigator.of(context).push(
    MaterialPageRoute(builder: (context) => const TemplateManagementScreen()),
  );
  break;
case "Academic Calendar":
  Navigator.of(context).push(
    MaterialPageRoute(builder: (context) => CalendarPage(role: widget.role)),
  );
  break;
case "Approvals":
  Navigator.of(context).push(
    MaterialPageRoute(builder: (context) => ApprovalsPage(role: widget.role, username: "John Doe",)),
  );
  break;
case "Others":
  Navigator.of(context).push(
    MaterialPageRoute(builder: (context) => OthersPage(role: widget.role)),
  );
  break;
case "Bus Management":
  Navigator.of(context).push(
    MaterialPageRoute(builder: (context) => BusPage(role: widget.role)),
  );
  break;
case "Home":
  Navigator.of(context).push(
    MaterialPageRoute(builder: (context) => HomePage(role: widget.role)),
  );
  break;
        }
      },
      tileColor: ThemeUtils.getRoleColor(widget.role).withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 2,
      ),
    );
  }
}

class DrawerHeader extends StatelessWidget {
  final String role;
  final AnimationController animationController;
  
  const DrawerHeader({
    super.key,
    required this.role,
    required this.animationController,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => const ProfileScreen()),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              ThemeUtils.getRoleColor(role).withOpacity(0.8),
              ThemeUtils.getRoleColor(role),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                AnimatedBuilder(
                  animation: animationController,
                  builder: (context, child) {
                    return Transform.rotate(
                      angle: animationController.value * (math.pi / 30),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 5,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.white,
                          child: Icon(
                            ThemeUtils.getRoleIcon(role),
                            color: ThemeUtils.getRoleColor(role),
                            size: 30,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "John Doe",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          shadows: [
                            Shadow(
                              offset: const Offset(1, 1),
                              blurRadius: 3.0,
                              color: Colors.black.withOpacity(0.3),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          role,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.edit,
                  color: Colors.white,
                  size: 18,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
// Part 2: Updated Quick Access Carousel
class WidgetCarousel extends StatelessWidget {
  final String role;
  final PageController pageController;
  final AnimationController animationController;
  
  const WidgetCarousel({
    super.key,
    required this.role,
    required this.pageController,
    required this.animationController,
  });

  @override
  Widget build(BuildContext context) {
    final widgets = RoleData.getWidgetsForRole(role);
    final icons = RoleData.getIconsForWidgets(role);

    return PageView.builder(
      controller: pageController,
      itemCount: widgets.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6.0),
          child: GestureDetector(
            onTap: () {
              // Handle navigation based on widget name
              switch (widgets[index]) {
                case "Notifications":
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const NotificationsScreen()),
                  );
                  break;
                case "Alerts":
                  // Show a floating window for alerts
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text('${widgets[index]} Information'),
                      content: const Text('This is additional information about alerts.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Close'),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const NotificationsScreen()),
                  );
                          },
                          child: const Text('View Details'),
                        ),
                      ],
                    ),
                  );
                  break;
                case "Lost And Found":
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => LostFoundPage(role: role,)),
                  );
                  break;
                case "Emergency":
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => EmergencyMedicinePage(role: role,)),
                  );
                  break;
                default:
                  // Default behavior for other widgets
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Navigation to ${widgets[index]} not implemented yet')),
                  );
              }
            },
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    ThemeUtils.getColorForWidget(index),
                    ThemeUtils.getColorForWidget(index).withOpacity(0.7),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: ThemeUtils.getColorForWidget(index).withOpacity(0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    icons[index],
                    color: Colors.white,
                    size: 32,
                  ),
                  const SizedBox(height: 15),
                  Text(
                    widgets[index],
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    ThemeUtils.getDescriptionForWidget(widgets[index]),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                  const Spacer(),
                  const Align(
                    alignment: Alignment.bottomRight,
                    child: CircleAvatar(
                      backgroundColor: Colors.white30,
                      child: Icon(
                        Icons.arrow_forward,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
