import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:google_fonts/google_fonts.dart';

class AcademicsPage extends StatefulWidget {
  final String role;
  
  const AcademicsPage({super.key, required this.role});

  @override
  AcademicsPageState createState() => AcademicsPageState();
}

class AcademicsPageState extends State<AcademicsPage> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> examAnnouncements = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchExams();
  }

  Future<void> _fetchExams() async {
    setState(() => isLoading = true);
    try {
      final response = await supabase.from('exam_announcements').select();
        setState(() {
          examAnnouncements = List<Map<String, dynamic>>.from(response);
          isLoading = false;
        });
    } catch (error) {
      print("Error fetching exams: $error");
      setState(() => isLoading = false);
    }
  }

  void _addNewExam() {
    if (widget.role != "Staff") return;

    TextEditingController examNameController = TextEditingController();
    TextEditingController courseController = TextEditingController();
    TextEditingController examCodeController = TextEditingController();
    TextEditingController academicYearController = TextEditingController();
    TextEditingController venueController = TextEditingController();
    TextEditingController hallNumberController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: Colors.white,
        title: Text(
          "Add New Exam Announcement", 
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTextField("Exam Name", examNameController, Icons.assignment),
              _buildTextField("Course", courseController, Icons.book),
              _buildTextField("Exam Code", examCodeController, Icons.code),
              _buildTextField("Academic Year", academicYearController, Icons.calendar_today),
              _buildTextField("Venue", venueController, Icons.location_on),
              _buildTextField("Hall Number", hallNumberController, Icons.meeting_room),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: Text("Cancel", style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue[700],
              elevation: 1,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: () async {
              try {
                await supabase.from('exam_announcements').insert({
                  "examname": examNameController.text.trim(),
                  "course": courseController.text.trim(),
                  "examcode": examCodeController.text.trim(),
                  "academicyear": academicYearController.text.trim(),
                  "venue": venueController.text.trim(),
                  "hallnumber": hallNumberController.text.trim(),
                });
                _fetchExams();
                Navigator.pop(context);
                
                // Show success message
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Exam added successfully!", style: GoogleFonts.poppins()),
                    backgroundColor: Colors.green,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                );
              } catch (error) {
                print("Error inserting exam: $error");
                
                // Show error message
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Failed to add exam", style: GoogleFonts.poppins()),
                    backgroundColor: Colors.red,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                );
              }
            },
            child: Text("Add", style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            )),
          ),
        ],
      ),
    );
  }

  void _deleteExam(int index) async {
    if (widget.role != "Staff") return;
    
    // Show confirmation dialog
    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text("Confirm Deletion", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: Text(
          "Are you sure you want to delete this exam announcement?", 
          style: GoogleFonts.poppins(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text("Cancel", style: GoogleFonts.poppins()),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: Text("Delete", style: GoogleFonts.poppins(color: Colors.white)),
          ),
        ],
      ),
    ) ?? false;
    
    if (!confirm) return;
    
    try {
      final examCode = examAnnouncements[index]["examcode"];
      if (examCode != null && examCode.isNotEmpty) {
        await supabase.from('exam_announcements').delete().eq('examcode', examCode);
        _fetchExams();
        
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Exam deleted successfully!", style: GoogleFonts.poppins()),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
      }
    } catch (error) {
      print("Error deleting exam: $error");
      
      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed to delete exam", style: GoogleFonts.poppins()),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  Widget _buildTextField(String label, TextEditingController controller, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Colors.blue[700]),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.blue[700]!, width: 1.5),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
        style: GoogleFonts.poppins(fontSize: 14),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0), // Light Gray as requested
      appBar: AppBar(
        backgroundColor: Colors.blue[700],
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          "Academics",
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        actions: [
          if (widget.role == "Staff")
            IconButton(
              icon: const Icon(Icons.add, color: Colors.white),
              onPressed: _addNewExam,
              tooltip: "Add New Exam",
            ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title section
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              "Exam Announcements",
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          
          // Exams List
          Expanded(
            child: isLoading
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : examAnnouncements.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.assignment_late, size: 48, color: Colors.grey[600]),
                          const SizedBox(height: 16),
                          Text(
                            "No exam announcements yet",
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                          if (widget.role == "Staff")
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: ElevatedButton.icon(
                                onPressed: _addNewExam,
                                icon: const Icon(Icons.add, size: 18),
                                label: Text("Add Exam", style: GoogleFonts.poppins(fontSize: 14)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue[700],
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                              ),
                            ),
                        ],
                      ),
                    )
                  : AnimationLimiter(
                      child: ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        itemCount: examAnnouncements.length,
                        padding: const EdgeInsets.all(8),
                        itemBuilder: (context, index) {
                          final exam = examAnnouncements[index];
                          return AnimationConfiguration.staggeredList(
                            position: index,
                            duration: const Duration(milliseconds: 300),
                            child: SlideAnimation(
                              verticalOffset: 30.0,
                              child: FadeInAnimation(
                                child: Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  elevation: 1,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: ExpansionTile(
                                    title: Text(
                                      exam["examname"] ?? "Unknown Exam",
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: Text(
                                      "Course: ${exam["course"] ?? "-"}",
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    leading: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.blue[700]!.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.assignment,
                                        color: Colors.blue[700],
                                      ),
                                    ),
                                    trailing: widget.role == "Staff"
                                        ? IconButton(
                                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                                            onPressed: () => _deleteExam(index),
                                          )
                                        : const Icon(Icons.expand_more),
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                        child: Column(
                                          children: [
                                            _buildExamInfoRow("Exam Code", exam["examcode"] ?? "-", Icons.qr_code),
                                            _buildExamInfoRow("Academic Year", exam["academicyear"] ?? "-", Icons.calendar_today),
                                            _buildExamInfoRow("Venue", exam["venue"] ?? "-", Icons.location_on),
                                            _buildExamInfoRow("Hall Number", exam["hallnumber"] ?? "-", Icons.meeting_room),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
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
    );
  }
  
  Widget _buildExamInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}