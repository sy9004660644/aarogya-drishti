import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PatientDashboard extends StatefulWidget {
  const PatientDashboard({super.key});

  @override
  State<PatientDashboard> createState() => _PatientDashboardState();
}

class _PatientDashboardState extends State<PatientDashboard> {
  String? _recommendation;
  bool _loading = true;

  /// ✅ Fetch latest recommendation for current patient
  Future<void> _fetchRecommendation() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _recommendation = "⚠️ Not logged in!";
        _loading = false;
      });
      return;
    }

    try {
      final query = await FirebaseFirestore.instance
          .collection("patients")
          .doc(user.uid)
          .collection("reports")
          .orderBy("updatedAt", descending: true) // latest report
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        final data = query.docs.first.data();
        setState(() {
          _recommendation = data["recommendation"] ?? "No recommendation found.";
          _loading = false;
        });
      } else {
        setState(() {
          _recommendation = "No reports available.";
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _recommendation = "⚠️ Error: $e";
        _loading = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchRecommendation();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Patient Dashboard")),
      body: Center(
        child: _loading
            ? const CircularProgressIndicator()
            : Card(
          margin: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Doctor's Recommendation",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _recommendation ?? "No recommendation yet.",
                  style: const TextStyle(fontSize: 15),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
