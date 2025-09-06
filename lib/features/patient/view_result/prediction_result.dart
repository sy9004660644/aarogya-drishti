import 'package:flutter/material.dart';

class IrisResultScreen extends StatelessWidget {
  final String imageUrl;
  final String prediction; // "Diabetic" or "Control"
  final double confidence; // 0-100

  const IrisResultScreen({
    super.key,
    required this.imageUrl,
    required this.prediction,
    required this.confidence,
  });

  String getRiskLevel() {
    if (prediction.toLowerCase() == 'control') {
      return "Low Risk";
    } else if (confidence < 60) {
      return "Medium Risk";
    } else {
      return "High Risk";
    }
  }

  String getHumanMessage() {
    String risk = getRiskLevel();
    return "You are at $risk of diabetes. Please consult your doctor for further guidance.";
  }

  Color getRiskColor() {
    String risk = getRiskLevel();
    if (risk == "Low Risk") return Colors.green;
    if (risk == "Medium Risk") return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final bool isDiabetic = prediction.toLowerCase() != 'control';
    final Color predColor = isDiabetic ? Colors.red : Colors.green;
    final String predEmoji = isDiabetic ? '⚠️' : '✅';

    return Scaffold(
      appBar: AppBar(title: const Text('Iris Prediction Result')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(imageUrl, height: 250, fit: BoxFit.cover),
              ),
            const SizedBox(height: 30),

            // Prediction badge
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
              decoration: BoxDecoration(
                color: predColor.withOpacity(0.1),
                border: Border.all(color: predColor, width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(predEmoji, style: const TextStyle(fontSize: 28)),
                  const SizedBox(width: 10),
                  Text(
                    isDiabetic ? "Diabetic" : "Non-Diabetic",
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: predColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Human-readable risk message
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: getRiskColor().withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                getHumanMessage(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: getRiskColor(),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Confidence
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Model Confidence: ${confidence.toStringAsFixed(2)}%',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: confidence / 100,
                  color: predColor,
                  backgroundColor: predColor.withOpacity(0.2),
                  minHeight: 12,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
