import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:officified_web/screens/other/facility_reservation/facility_reservation.dart';

class OthersPage extends StatefulWidget {
  final String role;
  final String? title;

  const OthersPage({
    super.key,
    required this.role,
    this.title,
  });

  @override
  OthersPageState createState() => OthersPageState();
}

class OthersPageState extends State<OthersPage> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> facilities = [];
  bool isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchFacilities();
  }

  Future<void> _fetchFacilities() async {
    setState(() => isLoading = true);
    try {
      final response = await supabase.from('facilities').select();
      setState(() {
        facilities = List<Map<String, dynamic>>.from(response);
      });
    } on PostgrestException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Database error: ${e.message}"),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: ${e.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  bool _canModifyFacilities() {
    return widget.role == "Staff" || widget.role == "Faculty";
  }

  void _addNewFacility() {
    if (!_canModifyFacilities()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Only Staff and Faculty can add facilities!")),
      );
      return;
    }

    final controllers = List.generate(5, (_) => TextEditingController());

    _showFacilityDialog(
      title: "Add New Facility",
      onSave: () async {
        try {
          final data = {
            "facility_name": controllers[0].text.trim(),
            "facility_department": controllers[1].text.trim(),
            "facility_in_charge": controllers[2].text.trim(),
            "facility_capacity": controllers[3].text.trim(),
            "facility_location": controllers[4].text.trim(),
          };
          
          if (widget.role.isNotEmpty) {
            data["created_by"] = widget.role;
          }

          await supabase.from('facilities').insert(data);
          _fetchFacilities();
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Facility added successfully!")),
          );
        } catch (error) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Failed to add facility: $error")),
          );
        }
      },
      controllers: controllers,
    );
  }

  void _editFacility(Map<String, dynamic> facility) {
    if (!_canModifyFacilities()) return;

    final controllers = [
      TextEditingController(text: facility["facility_name"]?.toString() ?? ""),
      TextEditingController(text: facility["facility_department"]?.toString() ?? ""),
      TextEditingController(text: facility["facility_in_charge"]?.toString() ?? ""),
      TextEditingController(text: facility["facility_capacity"]?.toString() ?? ""),
      TextEditingController(text: facility["facility_location"]?.toString() ?? ""),
    ];

    _showFacilityDialog(
      title: "Edit Facility",
      onSave: () async {
        try {
          await supabase.from('facilities').update({
            "facility_name": controllers[0].text.trim(),
            "facility_department": controllers[1].text.trim(),
            "facility_in_charge": controllers[2].text.trim(),
            "facility_capacity": controllers[3].text.trim(),
            "facility_location": controllers[4].text.trim(),
          }).eq('id', facility["id"]);
          
          _fetchFacilities();
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Facility updated successfully!")),
          );
        } catch (error) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Failed to update facility: $error")),
          );
        }
      },
      controllers: controllers,
    );
  }

  void _deleteFacility(Map<String, dynamic> facility) {
    if (!_canModifyFacilities()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Only Staff and Faculty can delete facilities!")),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Facility"),
        content: Text(
          "Are you sure you want to delete ${facility["facility_name"] ?? 'this facility'}? This action cannot be undone."
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await supabase
                    .from('facilities')
                    .delete()
                    .eq('id', facility["id"]);
                _fetchFacilities();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Facility deleted successfully!")),
                );
              } catch (error) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Failed to delete facility: $error")),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  void _navigateToReservation() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FacilityReservationPage(role: widget.role),
      ),
    );
  }

  void _showFacilityDialog({
    required String title,
    required VoidCallback onSave,
    required List<TextEditingController> controllers,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTextField("Facility Name", controllers[0]),
              _buildTextField("Facility Department", controllers[1]),
              _buildTextField("Facility In-Charge", controllers[2]),
              _buildTextField("Facility Capacity", controllers[3]),
              _buildTextField("Facility Location", controllers[4]),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: onSave,
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredFacilities {
    if (_searchQuery.isEmpty) return facilities;
    return facilities.where((facility) {
      final name = facility["facility_name"]?.toString().toLowerCase() ?? '';
      final dept = facility["facility_department"]?.toString().toLowerCase() ?? '';
      return name.contains(_searchQuery.toLowerCase()) || 
             dept.contains(_searchQuery.toLowerCase());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title ?? "Facilities")),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.extended(
            heroTag: 'reservation-fab',
            onPressed: _navigateToReservation,
            label: const Text("Facility Reservation"),
            icon: const Icon(Icons.event),
          ),
          const SizedBox(height: 10),
          if (_canModifyFacilities())
            FloatingActionButton(
              heroTag: 'add-facility-fab',
              onPressed: _addNewFacility,
              tooltip: "Add New Facility",
              child: const Icon(Icons.add),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "${widget.title ?? 'Available Facilities'} (${widget.role})",
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ).animate().fade(duration: 500.ms),
            const SizedBox(height: 16),
            TextField(
              decoration: InputDecoration(
                labelText: 'Search facilities',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _fetchFacilities,
                child: isLoading 
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredFacilities.isEmpty
                    ? Center(
                        child: Text(
                          _searchQuery.isEmpty 
                            ? "No facilities available"
                            : "No matching facilities found",
                          style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filteredFacilities.length,
                        itemBuilder: (context, index) {
                          final facility = _filteredFacilities[index];
                          return Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 4,
                            margin: const EdgeInsets.only(bottom: 12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => _editFacility(facility),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            facility["facility_name"]?.toString() ?? "Unnamed Facility",
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text("🏛 Department: ${facility["facility_department"]?.toString() ?? "-"}"),
                                          Text("👨‍🏫 In-Charge: ${facility["facility_in_charge"]?.toString() ?? "-"}"),
                                          Text("🧑‍🤝‍🧑 Capacity: ${facility["facility_capacity"]?.toString() ?? "-"}"),
                                          Text("📍 Location: ${facility["facility_location"]?.toString() ?? "-"}"),
                                          if (facility["created_by"] != null)
                                            Text("👤 Added by: ${facility["created_by"]}"),
                                        ],
                                      ),
                                    ),
                                    if (_canModifyFacilities())
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.edit, color: Colors.blue),
                                            onPressed: () => _editFacility(facility),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete, color: Colors.red),
                                            onPressed: () => _deleteFacility(facility),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}