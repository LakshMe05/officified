import 'package:flutter/material.dart';
import '../finance/db_helper.dart';

class StudentFinancePage extends StatefulWidget {
  const StudentFinancePage({super.key});

  @override
  StudentFinancePageState createState() => StudentFinancePageState();
}

class StudentFinancePageState extends State<StudentFinancePage> {
  final TextEditingController admissionNumberController =
      TextEditingController();
  Map<String, dynamic>? studentFinance;
  String? errorMessage;

  Future<void> _fetchStudentFinance() async {
    String admissionNumber = admissionNumberController.text.trim();

    if (admissionNumber.isEmpty) {
      setState(() {
        errorMessage = "Please enter an admission number.";
        studentFinance = null;
      });
      return;
    }

    final financeData =
        await DatabaseHelper.instance.getStudentFinance(admissionNumber);
    setState(() {
      if (financeData == null) {
        errorMessage = "No finance details found for this admission number.";
        studentFinance = null;
      } else {
        studentFinance = financeData;
        errorMessage = null; // Clear error when valid data is fetched
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Student Finance Details")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: admissionNumberController,
              decoration: const InputDecoration(
                labelText: "Enter Admission Number",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _fetchStudentFinance,
              child: const Text("Get Details"),
            ),
            const SizedBox(height: 20),
            if (errorMessage != null)
              Text(errorMessage!,
                  style: const TextStyle(color: Colors.red, fontSize: 16)),
            if (studentFinance != null) _buildStudentDetails(),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentDetails() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Student Name: ${studentFinance?['studentName'] ?? 'N/A'}",
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text("Admission No: ${studentFinance?['admissionNumber'] ?? 'N/A'}",
                style: const TextStyle(fontSize: 16)),
            Text(
                "Amount Due: \$${(studentFinance?['amount'] as num?)?.toStringAsFixed(2) ?? '0.00'}",
                style: const TextStyle(fontSize: 16, color: Colors.red)),
          ],
        ),
      ),
    );
  }
}
