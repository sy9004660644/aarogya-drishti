import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:saurabh/features/patient/upload_retina/upload_retina.dart';

import '../capture_iris/capture_iris.dart';
import '../upload_reports/upload_reports.dart';
import '../choose_doctor/doctor_Consultation.dart';
import 'package:saurabh/features/patient/recommendation/PatientConsultationsScreen.dart';
import 'package:saurabh/features/patient/final_report_screen.dart';
class PatientDashboardScreen extends StatelessWidget {
  const PatientDashboardScreen({super.key, required String patientName});

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;
    final String patientName = user?.displayName ?? 'Patient';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Aarogya Drishti- Patient'),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            DrawerHeader(
              decoration: const BoxDecoration(
                color: Colors.blue,
              ),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  'Welcome, $patientName',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                  ),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () => _logout(context),
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          children: [
            _buildDashboardButton(
              context,
              icon: Icons.image,
              label: 'Upload Retina Image',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => UploadRetina()),
                );
              },
            ),
            _buildDashboardButton(
              context,
              icon: Icons.camera_alt,
              label: 'Capture Iris Image',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const IrisCaptureScreen()),
                );
              },
            ),
            _buildDashboardButton(
              context,
              icon: Icons.chat,
              label: 'Doctor Consultation',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => DoctorConsultationScreen()),
                );
              },
            ),
            _buildDashboardButton(
              context,
              icon: Icons.history,
              label: 'My Consultations',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const PatientConsultationsScreen()),
                );
              },
            ),
            _buildDashboardButton(
              context,
              icon: Icons.description,
              label: 'Final Report',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const FinalReportScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    Navigator.of(context).pushReplacementNamed('/login');
  }

  Widget _buildDashboardButton(
      BuildContext context, {
        required IconData icon,
        required String label,
        required VoidCallback onTap,
      }) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.all(12),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      onPressed: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 36, color: Colors.blue),
          const SizedBox(height: 10),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class FinalReportScreen extends StatelessWidget {
  const FinalReportScreen({super.key});


  Future<DocumentSnapshot?> _getLatestReport(String patientId) async {
    final query = await FirebaseFirestore.instance
        .collection("patients")
        .doc(patientId)
        .collection("reports")
        .orderBy("updatedAt", descending: true) // ✅ prefer doctor edits
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      return query.docs.first;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("User not logged in")),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Final Report")),
      body: FutureBuilder<DocumentSnapshot?>(
        future: _getLatestReport(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text("❌ No reports found"));
          }

          final report = snapshot.data!;
          final data = report.data() as Map<String, dynamic>;

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: ListView(
              children: [
                if (data["reportUrl"] != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      data["reportUrl"],
                      height: 250,
                      fit: BoxFit.contain,
                    ),
                  ),
                const SizedBox(height: 20),
                Text("Report Type: ${data["reportType"] ?? "N/A"}",
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Text("Reason: ${data["reason"] ?? "N/A"}",
                    style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 20),
                Text("Doctor Recommendation:",
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text(
                  data["recommendation"]?.toString().isNotEmpty == true
                      ? data["recommendation"]
                      : "No recommendation yet.",
                  style: const TextStyle(fontSize: 16),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
