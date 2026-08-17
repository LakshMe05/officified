import 'package:flutter/material.dart';
import '../home_contents/quick access/emergency.dart'hide supabase;
//import 'package:supabase_flutter/supabase_flutter.dart';
import '../../main.dart' show supabase;
import 'data/role_data.dart';
import 'quick access/notifications.dart'; 
//import '../home_contents/quick access/emergency.dart';
import '../home_contents/quick access/event.dart';

class HomeDrawer extends StatefulWidget {
  const HomeDrawer({super.key});

  @override
  State<HomeDrawer> createState() => _HomeDrawerState();
}

class _HomeDrawerState extends State<HomeDrawer> {
  String _userRole = "Student"; // Default role
  String _userName = "User";
  String _userEmail = "";
  
  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }
  
  Future<void> _loadUserInfo() async {
    final user = supabase.auth.currentUser;
    if (user != null) {
      final role = user.userMetadata?['role'] ?? 'Student';
      setState(() {
        _userRole = role;
        _userName = user.userMetadata?['full_name'] ?? 'User';
        _userEmail = user.email ?? '';
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final sidebarOptions = RoleData.getSidebarOptionsForRole(_userRole);
    
    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(_userName),
            accountEmail: Text(_userEmail),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.secondary,
              child: Text(
                _userName.isNotEmpty ? _userName[0].toUpperCase() : '?',
                style: const TextStyle(fontSize: 24.0),
              ),
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor,
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: sidebarOptions.length,
              itemBuilder: (context, index) {
                final option = sidebarOptions[index];
                final hasSubItems = option['items'] != null && 
                                    (option['items'] as List).isNotEmpty;
                
                // Special handling for options with no subitems
                if (!hasSubItems) {
                  return ListTile(
                    leading: Icon(option['icon'] as IconData),
                    title: Text(option['title']),
                    onTap: () => _navigateToSection(context, option['title']),
                  );
                }
                
                // Options with subitems will use ExpansionTile
                return ExpansionTile(
                  leading: Icon(option['icon'] as IconData),
                  title: Text(option['title']),
                  children: [
                    for (final item in option['items'] as List<Map<String, dynamic>>)
                      ListTile(
                        leading: Icon(item['icon'] as IconData, size: 22),
                        title: Text(item['title']),
                        contentPadding: const EdgeInsets.only(left: 72, right: 16),
                        onTap: () => _navigateToSubsection(
                          context, 
                          option['title'], 
                          item['title']
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          
          // Add widgets section
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Quick Access",
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ),
          ),
          
          // Display widgets based on role
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: _buildQuickAccessWidgets(context),
          ),
          
          const SizedBox(height: 16),
          
          // Logout button at the bottom
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Logout'),
            onTap: () => _handleLogout(context),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
  
  List<Widget> _buildQuickAccessWidgets(BuildContext context) {
    final widgets = RoleData.getWidgetsForRole(_userRole);
    final icons = RoleData.getIconsForWidgets(_userRole);
    
    return List.generate(
      widgets.length,
      (index) => InkWell(
        onTap: () => _navigateToFeature(context, widgets[index]),
        child: Container(
          width: 70,
          height: 70,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icons[index]),
              const SizedBox(height: 4),
              Text(
                widgets[index],
                style: const TextStyle(fontSize: 10),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  void _navigateToFeature(BuildContext context, String feature) {
    // Close the drawer first
    Navigator.pop(context);
    
    // Then navigate to the feature
    switch (feature) {
      case "Notifications":
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const NotificationsScreen()),
        );
        break;
      case "Alerts":
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const NotificationsScreen()),
        );
        break;
      case "Events":
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const EventDetailsPage()),
        );
        break;
      case "Updates":
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const NotificationsScreen()),
        );
        break;
      case "Emergency":
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => EmergencyMedicinePage(role: _userRole)),
        );
        break;
      default:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$feature coming soon')),
        );
    }
  }
  
  void _navigateToSection(BuildContext context, String section) {
    // Close the drawer first
    Navigator.pop(context);
    
    // Then navigate based on the section
    switch (section) {
      case "Home":
        // Already on home, just close drawer
        break;
      case "Calendar":
        // Navigate to calendar
        break;
      // Add other sections as needed
      default:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$section coming soon')),
        );
    }
  }
  
  void _navigateToSubsection(BuildContext context, String section, String subsection) {
    // Close the drawer first
    Navigator.pop(context);
    
    // Navigate to the specific subsection
    // This could use a more complex routing system but for now we'll use simple navigation
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Navigating to $subsection in $section')),
    );
    
    // Add specific navigation logic for your subsections
  }
  
  Future<void> _handleLogout(BuildContext context) async {
    // Show confirmation dialog
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    
    if (shouldLogout == true) {
      // Close the drawer
      Navigator.pop(context);
      
      // Perform logout
      await supabase.auth.signOut();
      
      // Navigate to login screen (replace with your login screen route)
      if (context.mounted) {
        Navigator.pushReplacementNamed(context, '/login');
      }
    }
  }
}