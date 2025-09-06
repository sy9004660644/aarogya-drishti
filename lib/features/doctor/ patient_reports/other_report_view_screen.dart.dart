import 'package:flutter/material.dart';

class OtherReportViewScreen extends StatelessWidget {
  final String patientId;
  final String consultationId;
  final String reportUrl;
  final String reportType;
  final String reason;
  final String recommendation;

  const OtherReportViewScreen({
    super.key,
    required this.patientId,
    required this.consultationId,
    required this.reportUrl,
    required this.reportType,
    required this.reason,
    required this.recommendation,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Other Report"),
        backgroundColor: Colors.purple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Patient ID: $patientId", style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            Text("Consultation ID: $consultationId", style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            Text("Report Type: $reportType", style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            Text("Reason: $reason", style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            Text("Recommendation: $recommendation", style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),

            // 📄 Show Report (PDF/Image/Other)
            Expanded(
              child: Center(
                child: reportUrl.isNotEmpty
                    ? Image.network(reportUrl, fit: BoxFit.contain)
                    : const Text("No report available"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
