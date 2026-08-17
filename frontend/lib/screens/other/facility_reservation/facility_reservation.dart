import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:table_calendar/table_calendar.dart';

class FacilityReservationPage extends StatefulWidget {
  final String role;

  const FacilityReservationPage({super.key, required this.role});

  @override
  _FacilityReservationPageState createState() => _FacilityReservationPageState();
}

class _FacilityReservationPageState extends State<FacilityReservationPage> {
  final supabase = Supabase.instance.client;
  DateTime _selectedDay = DateTime.now();
  DateTime _focusedDay = DateTime.now();
  List<Map<String, dynamic>> reservations = [];
  Set<String> reservedDates = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchReservations();
    _deleteExpiredReservations();
  }

  Future<void> _deleteExpiredReservations() async {
    try {
      final DateTime today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
      final String todayIso = today.toIso8601String();
      
      await supabase
          .from('facility_reservations')
          .delete()
          .lt('reservation_date', todayIso);
      
      _fetchReservations();
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error deleting expired reservations: $error"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _fetchReservations() async {
    setState(() => _isLoading = true);
    try {
      final response = await supabase
          .from('facility_reservations')
          .select()
          .order('reservation_date', ascending: true);

      setState(() {
        reservations = List<Map<String, dynamic>>.from(response);
        reservedDates = reservations
            .map<String>((res) => (res['reservation_date'] as String?)?.split('T')[0] ?? '')
            .where((date) => date.isNotEmpty)
            .toSet();
      });
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error fetching reservations: $error"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _onDateSelected(DateTime selectedDay, DateTime focusedDay) {
    if (widget.role != 'Staff' && widget.role != 'Faculty') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("🚫 Only staff and faculty can make reservations!"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final DateTime today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    
    if (!selectedDay.isAfter(today)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("⚠️ Reservations can only be made for future dates (after today)!"),
          backgroundColor: Colors.orangeAccent,
        ),
      );
      return;
    }

    String formattedDate = selectedDay.toIso8601String().split('T')[0];

    if (reservedDates.contains(formattedDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("⚠️ This date ($formattedDate) is already reserved!"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      _selectedDay = selectedDay;
      _focusedDay = focusedDay;
    });

    _showReservationDialog();
  }

  void _showReservationDialog() {
    if (widget.role != 'Staff' && widget.role != 'Faculty') return;

    TextEditingController groupController = TextEditingController();
    TextEditingController programController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Enter Reservation Details"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildTextField("👥 Group Name", groupController),
            _buildTextField("📜 Program Details", programController),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel", style: TextStyle(color: Colors.red)),
          ),
          ElevatedButton(
            onPressed: () async {
              await _saveReservation(groupController.text, programController.text);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
            child: const Text("Confirm"),
          ),
        ],
      ),
    );
  }

  Future<void> _saveReservation(String group, String program) async {
    if (widget.role != 'Staff' && widget.role != 'Faculty') return;

    if (group.isEmpty || program.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter both Group and Program details!")),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await supabase.from('facility_reservations').insert({
        "reservation_date": _selectedDay.toIso8601String(),
        "group_name": group.trim(),
        "program_details": program.trim(),
        "user_id": supabase.auth.currentUser?.id,
        "user_email": supabase.auth.currentUser?.email,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("✅ Reservation made for ${_selectedDay.toLocal()}".split(' ')[0]),
          backgroundColor: Colors.green,
        ),
      );

      _fetchReservations();
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error saving reservation: $error"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("Facility Reservation"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _deleteExpiredReservations();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("🔄 Refreshed and removed past reservations"),
                  backgroundColor: Colors.blue,
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1D2B64), Color(0xFF3A506B)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 8),
                const Text(
                  "📅 Select a Date for Reservation",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 10),
                Card(
                  elevation: 6,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: TableCalendar(
                      firstDay: DateTime.utc(2020, 1, 1),
                      lastDay: DateTime.utc(2030, 12, 31),
                      focusedDay: _focusedDay,
                      selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                      onDaySelected: _onDateSelected,
                      calendarFormat: CalendarFormat.week,
                      availableCalendarFormats: const {CalendarFormat.week: 'Week'},
                      calendarStyle: const CalendarStyle(
                        selectedDecoration: BoxDecoration(
                          color: Colors.blueAccent,
                          shape: BoxShape.circle,
                        ),
                        todayDecoration: BoxDecoration(
                          color: Colors.greenAccent,
                          shape: BoxShape.circle,
                        ),
                        outsideDaysVisible: false,
                        disabledTextStyle: TextStyle(color: Colors.grey),
                      ),
                      calendarBuilders: CalendarBuilders(
                        defaultBuilder: (context, date, _) {
                          String formattedDate = date.toIso8601String().split('T')[0];
                          if (reservedDates.contains(formattedDate)) {
                            return Tooltip(
                              message: 'Reserved',
                              child: Center(
                                child: Container(
                                  width: 35,
                                  height: 35,
                                  decoration: BoxDecoration(
                                    color: Colors.red.withOpacity(0.7),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${date.day}',
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }
                          return null;
                        },
                      ),
                      headerStyle: const HeaderStyle(
                        formatButtonVisible: false,
                        titleCentered: true,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                Text(
                  "📆 Selected Date: ${_selectedDay.toLocal()}".split(' ')[0],
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : reservations.isEmpty
                          ? const Center(
                              child: Text(
                                "😔 No reservations found",
                                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                            )
                          : ListView.builder(
                              itemCount: reservations.length,
                              itemBuilder: (context, index) {
                                final reservation = reservations[index];
                                return Card(
                                  color: Colors.white.withOpacity(0.9),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                  elevation: 4,
                                  margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(Icons.calendar_today, color: Colors.blue),
                                            const SizedBox(width: 8),
                                            Text(
                                              "📅 ${(reservation['reservation_date'] as String?)?.split('T')[0] ?? 'Unknown date'}",
                                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            const Icon(Icons.group, color: Colors.green),
                                            const SizedBox(width: 8),
                                            Text(
                                              "👥 Group: ${reservation['group_name'] ?? 'Not specified'}",
                                              style: const TextStyle(fontSize: 16),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            const Icon(Icons.assignment, color: Colors.orange),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                "📜 Program: ${reservation['program_details'] ?? 'Not specified'}",
                                                style: const TextStyle(fontSize: 16),
                                                softWrap: true,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}