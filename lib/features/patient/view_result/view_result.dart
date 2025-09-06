import 'package:flutter/material.dart';

class ViewResultScreen extends StatelessWidget {
  final String imageUrl;
  final String status; // Diabetic / Non-Diabetic
  final String predictedStage; // e.g. Moderate DR
  final double stageConfidence;
  final double diabetesChance;
  final String riskCategory; // e.g. High Risk
  final List<Map<String, dynamic>> allPredictions;

  const ViewResultScreen({
    super.key,
    required this.imageUrl,
    required this.status,
    required this.predictedStage,
    required this.stageConfidence,
    required this.diabetesChance,
    required this.riskCategory,
    required this.allPredictions,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Prediction Result')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(imageUrl, height: 200, fit: BoxFit.cover),
              ),
            const SizedBox(height: 20),

            // Status
            Text(
              'Status: $status',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: status == 'Diabetic' ? Colors.red : Colors.green,
              ),
            ),

            const SizedBox(height: 10),
            Text(
              'Predicted Stage: $predictedStage',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
            ),
            Text(
              'Stage Confidence: ${stageConfidence.toStringAsFixed(2)}%',
              style: const TextStyle(fontSize: 18, color: Colors.blueGrey),
            ),

            const SizedBox(height: 15),
            Text(
              'Diabetes Chance: ${diabetesChance.toStringAsFixed(2)}%',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              'Risk Category: $riskCategory',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: riskCategory.contains('High') ? Colors.red : Colors.orange,
              ),
            ),

            const SizedBox(height: 20),
            const Text(
              'Confidence for All Classes:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            // List of all predictions
            Column(
              children: allPredictions.map((p) {
                return ListTile(
                  title: Text(p['class']),
                  trailing: Text(
                    '${(p['confidence']).toStringAsFixed(2)}%',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
