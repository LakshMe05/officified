import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class BusQRPage extends StatelessWidget {
  final List<Map<String, dynamic>> buses;

  const BusQRPage({super.key, required this.buses});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Bus QR Codes")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView.builder(
          itemCount: buses.length,
          itemBuilder: (context, index) {
            final bus = buses[index];
            final busData = "${bus['busNumber']}|${bus['routeName']}|${bus['operatingHours']}";

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 10),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text("🚌 Bus No: ${bus['busNumber']}",
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    QrImageView(
                      data: busData,
                      size: 150,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
