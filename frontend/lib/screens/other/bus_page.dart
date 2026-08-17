import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'bus_qr_page.dart';

class BusPage extends StatefulWidget {
  final String role;

  const BusPage({super.key, required this.role});

  @override
  BusPageState createState() => BusPageState();
}

class BusPageState extends State<BusPage> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> buses = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchBuses();
  }

  /// Fetch buses from Supabase
  Future<void> _fetchBuses() async {
    setState(() => isLoading = true);
    try {
      final response = await supabase.from('bus_routes').select();
        setState(() {
          buses = List<Map<String, dynamic>>.from(response);
          isLoading = false;
        });
    } catch (error) {
      setState(() => isLoading = false);
      print("Error fetching buses: $error");
    }
  }

  /// Add a new bus route (Only for Staff)
  void _addNewBus() {
    if (widget.role != "Staff") return;

    TextEditingController busNumberController = TextEditingController();
    TextEditingController routeNameController = TextEditingController();
    TextEditingController operatingHoursController = TextEditingController();
    TextEditingController coverageAreasController = TextEditingController();
    TextEditingController feedbackController = TextEditingController();

    _showBusDialog(
      title: "Add New Bus Route",
      onSave: () async {
        try {
          await supabase.from('bus_routes').insert({
            "busNumber": busNumberController.text.trim(),
            "routeName": routeNameController.text.trim(),
            "operatingHours": operatingHoursController.text.trim(),
            "coverageAreas": coverageAreasController.text.trim(),
            "feedback": feedbackController.text.trim(),
          });
          _fetchBuses();
          Navigator.pop(context);
          _showSnackBar('Bus route added successfully!');
        } catch (error) {
          _showSnackBar('Error adding bus route');
          print("Error inserting bus: $error");
        }
      },
      controllers: [
        busNumberController,
        routeNameController,
        operatingHoursController,
        coverageAreasController,
        feedbackController,
      ],
    );
  }

  /// Delete a bus route (Only for Staff)
  void _deleteBus(int index) async {
    if (widget.role != "Staff") return;
    
    // Confirmation dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Confirm Deletion"),
        content: Text("Are you sure you want to delete Bus ${buses[index]["busNumber"]}?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(context);
              try {
                final busNumber = buses[index]["busNumber"];
                if (busNumber != null && busNumber.isNotEmpty) {
                  await supabase.from('bus_routes').delete().eq('busNumber', busNumber);
                  _fetchBuses();
                  _showSnackBar('Bus route deleted');
                }
              } catch (error) {
                _showSnackBar('Error deleting bus route');
                print("Error deleting bus: $error");
              }
            },
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  /// Show a snackbar with a message
  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(10),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Show dialog for adding/editing bus routes
  void _showBusDialog({
    required String title,
    required VoidCallback onSave,
    required List<TextEditingController> controllers,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTextField("Bus Number", controllers[0], Icons.directions_bus),
              _buildTextField("Route Name", controllers[1], Icons.route),
              _buildTextField("Operating Hours", controllers[2], Icons.access_time),
              _buildTextField("Coverage Areas", controllers[3], Icons.location_on),
              _buildTextField("Feedback Link", controllers[4], Icons.feedback),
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
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.grey[50],
          contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        elevation: 0,
        title: const Text("College Bus Service", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchBuses,
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.extended(
            heroTag: "qr_button",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => BusQRPage(buses: buses)),
              );
            },
            label: const Text("Scan QR"),
            icon: const Icon(Icons.qr_code_scanner),
            backgroundColor: Theme.of(context).primaryColor,
          ),
          const SizedBox(height: 16),
          if (widget.role == "Staff")
            FloatingActionButton(
              heroTag: "add_button",
              onPressed: _addNewBus,
              backgroundColor: Colors.green,
              child: const Icon(Icons.add),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.directions_bus_rounded,
                    size: 32,
                    color: Theme.of(context).primaryColor,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    "Available Bus Routes",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      "${buses.length} Routes",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : buses.isEmpty
                      ? _buildEmptyState()
                      : _buildBusList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.directions_bus_filled_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            "No bus routes available",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          if (widget.role == "Staff")
            ElevatedButton.icon(
              onPressed: _addNewBus,
              icon: const Icon(Icons.add),
              label: const Text("Add Route"),
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBusList() {
    return ListView.builder(
      itemCount: buses.length,
      itemBuilder: (context, index) {
        final bus = buses[index];
        final busNumber = bus["busNumber"] ?? "-";
        
        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 3,
          shadowColor: Colors.black26,
          margin: const EdgeInsets.only(bottom: 16),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.directions_bus, color: Colors.white),
                    const SizedBox(width: 8),
                    Text(
                      "Bus No: $busNumber",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    if (widget.role == "Staff")
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.white),
                        onPressed: () => _deleteBus(index),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildBusInfoRow("Route", bus["routeName"] ?? "-", Icons.route),
                    const Divider(height: 24),
                    _buildBusInfoRow("Hours", bus["operatingHours"] ?? "-", Icons.access_time),
                    const Divider(height: 24),
                    _buildBusInfoRow("Coverage", bus["coverageAreas"] ?? "-", Icons.location_on),
                    const Divider(height: 24),
                    _buildBusInfoRow("Feedback", bus["feedback"] ?? "-", Icons.feedback),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBusInfoRow(String label, String value, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: Colors.grey[600]),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ),
        ),
      ],
    );
  }
}