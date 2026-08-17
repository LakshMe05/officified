import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:fluttertoast/fluttertoast.dart';

const String apiUrl =
    "http://127.0.0.1:8000/parent/"; // Change for mobile testing

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Parent Ward Profile',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const ParentLoginScreen(),
    );
  }
}

class ParentLoginScreen extends StatefulWidget {
  const ParentLoginScreen({super.key});

  @override
  State<ParentLoginScreen> createState() => _ParentLoginScreenState();
}

class _ParentLoginScreenState extends State<ParentLoginScreen> {
  final TextEditingController emailController = TextEditingController();
  bool isLoading = false;

  Future<void> fetchWardProfile() async {
    final parentEmail = emailController.text.trim();
    if (parentEmail.isEmpty) {
      Fluttertoast.showToast(msg: "Please enter an email ID");
      return;
    }

    setState(() => isLoading = true);

    try {
      final response = await http.get(
        Uri.parse('$apiUrl${Uri.encodeComponent(parentEmail)}'),
      );

      if (!mounted) return;
      setState(() => isLoading = false);

      // Debug prints to see the response
      print("API Response status: ${response.statusCode}");
      print("API Response body: ${response.body}");

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);

        // Updated to match the correct key from backend ('students' instead of 'student')
        if (responseData.containsKey('students') &&
            responseData['students'] != null &&
            responseData['students'].isNotEmpty) {
          final studentData =
              responseData['students'][0]; // Get the first student
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => StudentProfileScreen(student: studentData),
            ),
          );
        } else {
          Fluttertoast.showToast(msg: "No student linked to this parent.");
        }
      } else if (response.statusCode == 404) {
        Fluttertoast.showToast(msg: "Parent email not found.");
      } else {
        Fluttertoast.showToast(msg: "Server error. Try again later.");
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
      }
      print("Error during API call: $e");
      Fluttertoast.showToast(msg: "Network error. Check your connection.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Parent Login")),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: emailController,
              decoration: const InputDecoration(
                labelText: "Enter Parent Email ID",
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: isLoading ? null : fetchWardProfile,
              child: isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text("Check Ward Profile"),
            ),
          ],
        ),
      ),
    );
  }
}

class StudentProfileScreen extends StatelessWidget {
  final Map<String, dynamic> student;

  const StudentProfileScreen({super.key, required this.student});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Ward Profile"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Card(
            elevation: 5,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProfileRow("Name", student['name']),
                  _buildProfileRow("Admission No", student['admission_number']),
                  _buildProfileRow("Course", student['course']),
                  _buildProfileRow("Email", student['email']),
                  _buildProfileRow(
                      "Parent Email",
                      student[
                          'parentmail']), // Changed to match backend field name
                  const SizedBox(height: 20),
                  Center(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("Back"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "$label: ",
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          Expanded(
            child: Text(
              value?.toString() ?? "Not available",
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}
