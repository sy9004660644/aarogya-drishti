import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';

class DoctorConsultationScreen extends StatelessWidget {
  const DoctorConsultationScreen({super.key});

  Future<String?> _getProfileImageUrl(String? storedUrl, String doctorId) async {
    if (storedUrl != null && storedUrl.isNotEmpty) return storedUrl;
    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child("doctor_profiles/$doctorId/profile.jpg");
      return await ref.getDownloadURL();
    } catch (e) {
      debugPrint("⚠️ No profile picture found for $doctorId: $e");
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Doctor Consultation")),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('doctors').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No doctors available right now."));
          }

          final doctors = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data.containsKey('uid') &&
                data['uid'].toString().isNotEmpty &&
                data.containsKey('name') &&
                data['name'].toString().isNotEmpty;
          }).toList();

          if (doctors.isEmpty) {
            return const Center(child: Text("No valid doctor profiles."));
          }

          return ListView.builder(
            itemCount: doctors.length,
            itemBuilder: (context, index) {
              var doctor = doctors[index].data() as Map<String, dynamic>;
              final doctorId = doctor['uid'] ?? '';
              final storedUrl = doctor['profileImageUrl'] as String?;
              final doctorName = doctor['name'] ?? 'Unknown Doctor';
              final specialization = doctor['specialization'] ?? 'Specialist';

              return Card(
                margin: const EdgeInsets.all(10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: FutureBuilder<String?>(
                    future: _getProfileImageUrl(storedUrl, doctorId),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const CircleAvatar(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        );
                      }
                      final url = snapshot.data;
                      if (url == null || url.isEmpty) {
                        return const CircleAvatar(
                          child: Icon(Icons.person, size: 30),
                        );
                      }
                      return CircleAvatar(
                        backgroundImage: NetworkImage(url),
                      );
                    },
                  ),
                  title: Text(doctorName),
                  subtitle: Text(specialization),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            DoctorDetailScreen(doctor: doctor),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class DoctorDetailScreen extends StatefulWidget {
  final Map<String, dynamic> doctor;

  const DoctorDetailScreen({super.key, required this.doctor});

  @override
  State<DoctorDetailScreen> createState() => _DoctorDetailScreenState();
}

class _DoctorDetailScreenState extends State<DoctorDetailScreen> {
  final TextEditingController _reasonController = TextEditingController();
  File? _irisReport;
  File? _retinaReport;
  File? _otherReport;

  Future<String?> _getProfileImageUrl(String? storedUrl, String doctorId) async {
    if (storedUrl != null && storedUrl.isNotEmpty) return storedUrl;
    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child("doctor_profiles/$doctorId/profile.jpg");
      return await ref.getDownloadURL();
    } catch (e) {
      return null;
    }
  }

  Future<File?> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result != null && result.files.single.path != null) {
      return File(result.files.single.path!);
    }
    return null;
  }

  Future<String?> _uploadReportToStorage({
    required File file,
    required String patientId,
    required String doctorId,
    required String consultationId,
    required String reportType,
  }) async {
    try {
      final fileName =
          "${reportType}_${DateTime.now().millisecondsSinceEpoch}.jpg";

      final ref = FirebaseStorage.instance
          .ref()
          .child("reports/$patientId/$consultationId/$fileName");

      // ✅ Add metadata with doctorId
      SettableMetadata metadata = SettableMetadata(
        customMetadata: {"doctorId": doctorId},
      );

      await ref.putFile(file, metadata);

      return await ref.getDownloadURL();
    } catch (e) {
      debugPrint("❌ Error uploading $reportType: $e");
      return null;
    }
  }

  Future<void> _bookConsultation(BuildContext context) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("⚠️ Please log in first.")),
        );
        return;
      }

      final patientId = user.uid;
      final doctorId = widget.doctor['uid'];

      final consultationRef =
      FirebaseFirestore.instance.collection('consultations').doc();
      final consultationId = consultationRef.id;

      final doctorImageUrl =
      await _getProfileImageUrl(widget.doctor['profileImageUrl'], doctorId);

      // ✅ Track report type & URL
      String? selectedReportType;
      String? selectedReportUrl;

      if (_irisReport != null) {
        final url = await _uploadReportToStorage(
          file: _irisReport!,
          patientId: patientId,
          doctorId: doctorId,
          consultationId: consultationId,
          reportType: "iris",
        );
        if (url != null) {
          selectedReportType = "iris";
          selectedReportUrl = url;
        }
      }
      if (_retinaReport != null) {
        final url = await _uploadReportToStorage(
          file: _retinaReport!,
          patientId: patientId,
          doctorId: doctorId,
          consultationId: consultationId,
          reportType: "retina",
        );
        if (url != null) {
          selectedReportType = "retina";
          selectedReportUrl = url;
        }
      }
      if (_otherReport != null) {
        final url = await _uploadReportToStorage(
          file: _otherReport!,
          patientId: patientId,
          doctorId: doctorId,
          consultationId: consultationId,
          reportType: "other",
        );
        if (url != null) {
          selectedReportType = "other";
          selectedReportUrl = url;
        }
      }

      final patientDoc = await FirebaseFirestore.instance
          .collection("patients")
          .doc(patientId)
          .get();
      final patientData = patientDoc.data() ?? {};
      final patientName =
          patientData["name"] ?? user.displayName ?? "Unknown Patient";

      final consultationData = {
        'consultationId': consultationId,
        'doctorId': doctorId,
        'doctorName': widget.doctor['name'],
        'doctorSpecialization': widget.doctor['specialization'],
        'doctorImageUrl': doctorImageUrl ?? "",
        'patientId': patientId,
        'patientName': patientName,
        'reason': _reasonController.text.isNotEmpty
            ? _reasonController.text
            : 'General Consultation',
        'status': 'Pending',
        'timestamp': FieldValue.serverTimestamp(),
        'reportType': selectedReportType ?? "other",
        'reportUrl': selectedReportUrl ?? "",
      };

      await consultationRef.set(consultationData);

      await FirebaseFirestore.instance
          .collection('doctors')
          .doc(doctorId)
          .collection('appointments')
          .doc(consultationId)
          .set(consultationData);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Consultation request sent!")),
      );
      Navigator.pop(context);
    } catch (e) {
      debugPrint("❌ Error booking consultation: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final doctorId = widget.doctor['uid'] ?? '';
    final storedUrl = widget.doctor['profileImageUrl'] as String?;
    final doctorName = widget.doctor['name'] ?? "Doctor";
    final specialization = widget.doctor['specialization'] ?? "Specialist";

    return Scaffold(
      appBar: AppBar(title: Text(doctorName)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: FutureBuilder<String?>(
                future: _getProfileImageUrl(storedUrl, doctorId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const CircleAvatar(
                      radius: 50,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    );
                  }
                  final url = snapshot.data;
                  if (url == null || url.isEmpty) {
                    return const CircleAvatar(
                      radius: 50,
                      child: Icon(Icons.person, size: 50),
                    );
                  }
                  return CircleAvatar(
                    radius: 50,
                    backgroundImage: NetworkImage(url),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            Text("Name: $doctorName", style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 10),
            Text("Specialization: $specialization",
                style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 20),
            TextField(
              controller: _reasonController,
              decoration: const InputDecoration(
                labelText: "Reason for consultation",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: () async {
                final file = await _pickFile();
                if (file != null) setState(() => _irisReport = file);
              },
              icon: const Icon(Icons.remove_red_eye),
              label: Text(_irisReport == null
                  ? "Upload Iris Report"
                  : "Iris Report Selected"),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: () async {
                final file = await _pickFile();
                if (file != null) setState(() => _retinaReport = file);
              },
              icon: const Icon(Icons.visibility),
              label: Text(_retinaReport == null
                  ? "Upload Retina Report"
                  : "Retina Report Selected"),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: () async {
                final file = await _pickFile();
                if (file != null) setState(() => _otherReport = file);
              },
              icon: const Icon(Icons.file_present),
              label: Text(_otherReport == null
                  ? "Upload Other Report"
                  : "Other Report Selected"),
            ),
            const SizedBox(height: 30),

            Center(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.chat),
                label: const Text("Consult Now"),
                onPressed: () => _bookConsultation(context),
              ),
            )
          ],
        ),
      ),
    );
  }
}
