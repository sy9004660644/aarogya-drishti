import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ✅ Correct imports
import '../ patient_reports/iris_view_screen.dart';
import '../ patient_reports/retina_view_screen.dart';
import '../ patient_reports/report_view_screen.dart';
import '../../auth/login_screen.dart';
import '../doctor_profile_screen.dart';
import '../patient_list/patient_list_screen.dart';
import '../../doctor/patient_detail/appointmentlist.dart';

class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({super.key});

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  final user = FirebaseAuth.instance.currentUser;

  // ✅ Fetch doctor data from Firestore
  Future<Map<String, dynamic>?> getDoctorData() async {
    if (user != null) {
      final docRef =
      FirebaseFirestore.instance.collection('doctors').doc(user!.uid);
      final docSnap = await docRef.get();
      if (docSnap.exists) return docSnap.data();
    }
    return null;
  }

  // ✅ Open latest report (from patient's reports subcollection)
  Future<void> openLatestReport(BuildContext context, String reportType) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final consultationsSnap = await FirebaseFirestore.instance
          .collection("consultations")
          .where("doctorId", isEqualTo: user.uid)
          .where("reportType", isEqualTo: reportType)
          .where("status", isEqualTo: "Accepted")
          .orderBy("timestamp", descending: true)
          .limit(1)
          .get();

      if (consultationsSnap.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("No accepted $reportType report found")),
        );
        return;
      }

      final consultation = consultationsSnap.docs.first;
      final consultationId = consultation.id;
      final patientId = consultation["patientId"];

      final reportsSnap = await FirebaseFirestore.instance
          .collection("patients")
          .doc(patientId)
          .collection("reports")
          .where("linkedConsultationId", isEqualTo: consultationId)
          .where("reportType", isEqualTo: reportType.toLowerCase())
          .orderBy("timestamp", descending: true)
          .limit(1)
          .get();

      if (reportsSnap.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("No uploaded $reportType report found")),
        );
        return;
      }

      final report = reportsSnap.docs.first.data();
      final reportUrl = report["reportUrl"] ?? "";
      final reason = report["reason"] ?? "No reason";
      final recommendation = report["recommendation"] ?? "";

      Widget screen;
      switch (reportType.toLowerCase()) {
        case "iris":
          screen = IrisViewScreen(
            patientId: patientId,
            consultationId: consultationId,
            reportUrl: reportUrl,
            reportType: "iris",
            reason: reason,
            recommendation: recommendation,
          );
          break;
        case "retina":
          screen = RetinaViewScreen(
            patientId: patientId,
            consultationId: consultationId,
            reportUrl: reportUrl,
            reportType: "retina",
            reason: reason,
            recommendation: recommendation,
          );
          break;
        default:
          screen = ReportViewScreen(
            patientId: patientId,
            consultationId: consultationId,
            reportUrl: reportUrl,
            reportType: "other",
            reason: reason,
            recommendation: recommendation,
          );
      }

      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    } catch (e) {
      debugPrint("❌ Error fetching $reportType report: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error fetching $reportType report")),
      );
    }
  }

  // ✅ Logout
  void _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(

      drawer: Drawer(
        child: FutureBuilder<Map<String, dynamic>?>(
          future: getDoctorData(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final doctorData = snapshot.data;
            return ListView(
              padding: EdgeInsets.zero,
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const DoctorProfileScreen()),
                    );
                  },
                  child: UserAccountsDrawerHeader(
                    decoration: const BoxDecoration(
                      color: Colors.blue, // 🔹 Added blue background
                    ),
                    accountName: Text(doctorData?['name'] ?? ''),
                    accountEmail: Text(user?.email ?? ''),
                    currentAccountPicture: CircleAvatar(
                      radius: 50,
                      backgroundImage: (doctorData?['profileImageUrl'] != null &&
                          doctorData!['profileImageUrl']
                              .toString()
                              .isNotEmpty)
                          ? NetworkImage(doctorData['profileImageUrl'])
                          : null,
                      child: (doctorData?['profileImageUrl'] == null ||
                          doctorData!['profileImageUrl']
                              .toString()
                              .isEmpty)
                          ? const Icon(Icons.person, size: 40)
                          : null,
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Logout'),
                  onTap: () => _logout(context),
                ),
              ],
            );
          },
        ),
      ),
      appBar: AppBar(
        title: const Text("👨‍⚕️ Aarogya Drishti - Doctor"),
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
              icon: Icons.calendar_month,
              label: 'Appointment List',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const AppointmentListScreen()),
                );
              },
            ),
            _buildDashboardButton(
              context,
              icon: Icons.remove_red_eye,
              label: 'Retina Reports',
              onTap: () => openLatestReport(context, 'retina'),
            ),
            _buildDashboardButton(
              context,
              icon: Icons.visibility,
              label: 'Iris Reports',
              onTap: () => openLatestReport(context, 'iris'),
            ),
            _buildDashboardButton(
              context,
              icon: Icons.upload_file,
              label: 'Other Reports',
              onTap: () => openLatestReport(context, 'other'),
            ),
          ],
        ),
      ),
    );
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
