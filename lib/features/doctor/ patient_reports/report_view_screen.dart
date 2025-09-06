import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ReportViewScreen extends StatefulWidget {
  final String patientId;
  final String consultationId;
  final String reportUrl;
  final String reportType;
  final String reason;
  final String recommendation;

  const ReportViewScreen({
    super.key,
    required this.patientId,
    required this.consultationId,
    required this.reportUrl,
    required this.reportType,
    required this.reason,
    required this.recommendation,
  });

  @override
  State<ReportViewScreen> createState() => _ReportViewScreenState();
}

class _ReportViewScreenState extends State<ReportViewScreen> {
  final TextEditingController _recommendationController =
  TextEditingController();

  bool _isSaving = false;
  bool _isDoctor = false;
  DocumentReference<Map<String, dynamic>>? _reportRef;

  @override
  void initState() {
    super.initState();
    _recommendationController.text = widget.recommendation;
    _checkIfDoctor();
    _getReportRef();
  }

  @override
  void dispose() {
    _recommendationController.dispose();
    super.dispose();
  }

  /// ✅ Check if logged-in user is a doctor
  Future<void> _checkIfDoctor() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final doc =
    await FirebaseFirestore.instance.collection("doctors").doc(uid).get();

    if (mounted) {
      setState(() {
        _isDoctor = doc.exists;
      });
    }
  }

  /// ✅ Get Firestore reference for this report
  Future<void> _getReportRef() async {
    final reportsRef = FirebaseFirestore.instance
        .collection("patients")
        .doc(widget.patientId)
        .collection("reports");

    final query = await reportsRef
        .where("linkedConsultationId", isEqualTo: widget.consultationId)
        .where("reportType", isEqualTo: widget.reportType)
        .limit(1)
        .get();

    if (query.docs.isNotEmpty && mounted) {
      setState(() {
        _reportRef = query.docs.first.reference;
      });
    }
  }

  /// ✅ Save doctor's recommendation
  Future<void> _saveRecommendation() async {
    if (_recommendationController.text.trim().isEmpty || _reportRef == null) {
      return;
    }

    setState(() => _isSaving = true);

    try {
      await _reportRef!.update({
        "recommendation": _recommendationController.text.trim(),
        "updatedAt": FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Recommendation saved")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ Error: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("${widget.reportType} Report")),
      body: _reportRef == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _reportRef!.snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!.data();
          if (data == null) {
            return const Center(child: Text("⚠️ Report not found."));
          }

          final recommendation =
              data["recommendation"] ?? "No recommendation yet.";

          // ✅ Keep synced for patients (not doctors)
          if (!_isDoctor &&
              _recommendationController.text != recommendation) {
            _recommendationController.text = recommendation;
          }

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: ListView(
              children: [
                /// ✅ Report Image
                if (widget.reportUrl.isNotEmpty)
                  SizedBox(
                    height: 300,
                    child: InteractiveViewer(
                      minScale: 1,
                      maxScale: 4,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          widget.reportUrl,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                          const Center(
                              child: Text("⚠️ Failed to load image")),
                        ),
                      ),
                    ),
                  ),
                if (widget.reportUrl.isNotEmpty)
                  const SizedBox(height: 20),

                /// ✅ Report Info
                Text(
                  "Report Type: ${widget.reportType.toUpperCase()}",
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text("Reason: ${widget.reason}",
                    style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 20),

                /// ✅ Recommendation Section
                const Text(
                  "Doctor Recommendation:",
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),

                _isDoctor
                    ? Column(
                  children: [
                    TextField(
                      controller: _recommendationController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: "Write your recommendation...",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed:
                      _isSaving ? null : _saveRecommendation,
                      icon: const Icon(Icons.save),
                      label: Text(_isSaving
                          ? "Saving..."
                          : "Save Recommendation"),
                    ),
                  ],
                )
                    : Text(
                  recommendation,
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
