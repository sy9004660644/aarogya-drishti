import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// ✅ Import report screens
import 'package:saurabh/features/doctor/ patient_reports/iris_view_screen.dart';
import 'package:saurabh/features/doctor/ patient_reports/retina_view_screen.dart';
import 'package:saurabh/features/doctor/ patient_reports/report_view_screen.dart';

class AppointmentListScreen extends StatelessWidget {
  const AppointmentListScreen({super.key});

  String getDoctorId() {
    return FirebaseAuth.instance.currentUser!.uid;
  }

  // ✅ Fetch patient name from Firestore
  Future<String> _getPatientName(String patientId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection("patients")
          .doc(patientId)
          .get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        return data["name"] ?? "Unknown Patient";
      }
    } catch (e) {
      debugPrint("⚠️ Error fetching patient name: $e");
    }
    return "Unknown Patient";
  }

  // ✅ Navigate to correct report viewer with full details
  void _openReportViewer(
      BuildContext context,
      String reportType,
      String patientId,
      String consultationId,
      String reportUrl,
      String reason,
      String recommendation,
      ) {
    Widget screen;
    switch (reportType.toLowerCase()) {
      case "iris":
        screen = IrisViewScreen(
          patientId: patientId,
          consultationId: consultationId,
          reportUrl: reportUrl,
          reportType: reportType,
          reason: reason,
          recommendation: recommendation,
        );
        break;
      case "retina":
        screen = RetinaViewScreen(
          patientId: patientId,
          consultationId: consultationId,
          reportUrl: reportUrl,
          reportType: reportType,
          reason: reason,
          recommendation: recommendation,
        );
        break;
      default:
        screen = ReportViewScreen(
          patientId: patientId,
          consultationId: consultationId,
          reportUrl: reportUrl,
          reportType: reportType,
          reason: reason,
          recommendation: recommendation,
        );
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
  }

  // ✅ Update consultation status and save report
  Future<void> _updateStatus(
      BuildContext context,
      String consultationId,
      String patientId,
      String status,
      String reportType,
      ) async {
    try {
      final globalRef =
      FirebaseFirestore.instance.collection("consultations").doc(consultationId);

      await globalRef.update({"status": status});

      if (status == "Accepted") {
        final docSnap = await globalRef.get();
        final data = docSnap.data() as Map<String, dynamic>;

        // ✅ Extract report data
        final String reportUrl = (data["reportUrl"] ?? "").toString();
        final String reason = (data["reason"] ?? "").toString();
        final String doctorId = data["doctorId"] ?? getDoctorId();

        // ✅ Save report inside patient's subcollection
        final reportRef = FirebaseFirestore.instance
            .collection("patients")
            .doc(patientId)
            .collection("reports")
            .doc();

        await reportRef.set({
          "linkedConsultationId": consultationId,
          "doctorId": doctorId,
          "patientId": patientId,
          "reportType": reportType.toLowerCase(),
          "reportUrl": reportUrl,
          "reason": reason,
          "recommendation": "",
          "status": status,
          "timestamp": FieldValue.serverTimestamp(),
        });

        // ✅ Navigate doctor to report viewer
        _openReportViewer(
          context,
          reportType,
          patientId,
          consultationId,
          reportUrl,
          reason,
          "",
        );
      }
    } catch (e) {
      debugPrint("❌ Error updating status: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error updating status: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final doctorId = getDoctorId();

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Appointments"),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("consultations")
            .where("doctorId", isEqualTo: doctorId)
            .orderBy("timestamp", descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No Appointments Found"));
          }

          final consultations = snapshot.data!.docs;

          return ListView.builder(
            itemCount: consultations.length,
            itemBuilder: (context, index) {
              final data = consultations[index].data() as Map<String, dynamic>;
              final consultationId = consultations[index].id;

              final patientId = data['patientId'] ?? "unknown_patient";
              final reason = data['reason'] ?? "No reason";

              // ✅ Normalize reportType
              String reportType =
              (data['reportType'] ?? 'other').toString().toLowerCase();
              if (!["iris", "retina"].contains(reportType)) {
                reportType = "other";
              }

              final status = (data['status'] ?? 'Pending').toString();

              return FutureBuilder<String>(
                future: _getPatientName(patientId),
                builder: (context, patientSnapshot) {
                  if (patientSnapshot.connectionState == ConnectionState.waiting) {
                    return const ListTile(
                      leading: CircleAvatar(child: Icon(Icons.person)),
                      title: Text("Loading patient..."),
                    );
                  }

                  final patientName = patientSnapshot.data ?? "Unknown Patient";

                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.insert_drive_file),
                          ),
                          title: Text("Patient: $patientName"),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Reason: $reason"),
                              Text("Report Type: ${reportType.toUpperCase()}"),
                              Text("Status: $status"),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (status == "Pending") ...[
                                IconButton(
                                  icon: const Icon(Icons.check, color: Colors.green),
                                  onPressed: () => _updateStatus(
                                    context,
                                    consultationId,
                                    patientId,
                                    "Accepted",
                                    reportType,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close, color: Colors.red),
                                  onPressed: () => _updateStatus(
                                    context,
                                    consultationId,
                                    patientId,
                                    "Rejected",
                                    reportType,
                                  ),
                                ),
                              ] else
                                Text(
                                  status,
                                  style: TextStyle(
                                    color: status == "Accepted"
                                        ? Colors.green
                                        : Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                            ],
                          ),
                        ),

                        // ✅ Reports viewer linked to this consultation
                        if (status == "Accepted")
                          StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection("patients")
                                .doc(patientId)
                                .collection("reports")
                                .where("linkedConsultationId",
                                isEqualTo: consultationId)
                                .snapshots(),
                            builder: (context, reportSnapshot) {
                              if (!reportSnapshot.hasData ||
                                  reportSnapshot.data!.docs.isEmpty) {
                                return const SizedBox();
                              }

                              final reports = reportSnapshot.data!.docs;

                              return SizedBox(
                                height: 120,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: reports.length,
                                  itemBuilder: (context, rIndex) {
                                    final report =
                                    reports[rIndex].data() as Map<String, dynamic>;
                                    final reportUrl = report["reportUrl"] ?? "";
                                    final recommendation =
                                        report["recommendation"] ?? "";

                                    if (reportUrl.isEmpty) {
                                      return const SizedBox();
                                    }

                                    return Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: GestureDetector(
                                        onTap: () {
                                          // ✅ Pass full details to viewer
                                          _openReportViewer(
                                            context,
                                            reportType,
                                            patientId,
                                            consultationId,
                                            reportUrl,
                                            reason,
                                            recommendation,
                                          );
                                        },
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Image.network(
                                            reportUrl,
                                            width: 120,
                                            height: 120,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

