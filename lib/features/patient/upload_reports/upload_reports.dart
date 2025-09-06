import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UploadReportScreen extends StatefulWidget {
  @override
  _UploadReportScreenState createState() => _UploadReportScreenState();
}

class _UploadReportScreenState extends State<UploadReportScreen> {
  bool _isUploading = false;
  String? _uploadedUrl;

  @override
  void initState() {
    super.initState();
    fetchLatestReport(); // 🔹 Load latest report image when screen opens
  }

  /// 🔹 Fetch the most recent uploaded image
  Future<void> fetchLatestReport() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final storageRef = FirebaseStorage.instance.ref("reports/${user.uid}");
      final ListResult result = await storageRef.listAll();

      if (result.items.isNotEmpty) {
        // ✅ Sort by file name (timestamp ensures latest first)
        result.items.sort((a, b) => b.name.compareTo(a.name));

        final latestFile = result.items.first;
        final url = await latestFile.getDownloadURL();

        setState(() {
          _uploadedUrl = url;
        });
      }
    } catch (e) {
      print("Error fetching latest report: $e");
    }
  }

  /// 🔹 Upload a new report and immediately show it
  Future<void> uploadReport() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("User not logged in!")),
        );
        return;
      }
      final String patientId = user.uid;
      final String patientName = user.displayName ?? "Patient";

      // Pick file
      FilePickerResult? result = await FilePicker.platform.pickFiles();
      if (result == null) return;

      Uint8List fileBytes;
      if (result.files.single.bytes != null) {
        fileBytes = result.files.single.bytes!;
      } else if (result.files.single.path != null) {
        fileBytes = await File(result.files.single.path!).readAsBytes();
      } else {
        throw Exception("Could not read file");
      }

      String originalName = result.files.single.name;
      String fileName = "${DateTime.now().millisecondsSinceEpoch}_$originalName";

      setState(() {
        _isUploading = true;
      });

      // ✅ Upload to Firebase Storage
      final ref = FirebaseStorage.instance.ref("reports/$patientId/$fileName");
      await ref.putData(fileBytes);
      String downloadUrl = await ref.getDownloadURL();

      // ✅ Save metadata in Firestore
      await FirebaseFirestore.instance
          .collection("patients")
          .doc(patientId)
          .collection("reports")
          .add({
        "fileName": originalName,
        "storagePath": "reports/$patientId/$fileName",
        "url": downloadUrl,
        "uploadedAt": FieldValue.serverTimestamp(),
        "patientName": patientName,
      });

      setState(() {
        _uploadedUrl = downloadUrl; // show immediately after upload
        _isUploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Report uploaded successfully!")),
      );
    } catch (e) {
      setState(() {
        _isUploading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Upload Report")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: uploadReport,
              icon: const Icon(Icons.upload_file),
              label: const Text("Upload Report"),
            ),
            if (_isUploading)
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: CircularProgressIndicator(),
              ),
            if (_uploadedUrl != null)
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  children: [
                    const Text(
                      " Uploaded Report:",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        _uploadedUrl!,
                        height: 200,
                        width: 200,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                        const Text("⚠️ Cannot load image"),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
