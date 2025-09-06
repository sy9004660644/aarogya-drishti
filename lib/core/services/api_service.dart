import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:saurabh/features/patient/view_result/view_result.dart';

class ApiService {
  // ✅ Replace with your backend server IP or domain
  static const String apiUrl = 'http://10.75.14.105:5001/predict';

  /// ✅ Method to upload an image and show prediction result
  static Future<void> uploadImageAndShowResult(
      BuildContext context, File imageFile) async {
    try {
      // ✅ Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const Center(child: CircularProgressIndicator()),
      );

      final uri = Uri.parse(apiUrl);
      final request = http.MultipartRequest('POST', uri);

      // ✅ Add the image file to the request
      request.files.add(
        await http.MultipartFile.fromPath('file', imageFile.path),
      );

      // Optional: Add headers if your backend needs them
      request.headers.addAll({
        "Accept": "application/json",
      });

      // ✅ Send the request
      final response = await request.send();

      // Close the loading dialog
      Navigator.pop(context);

      if (response.statusCode == 200) {
        // ✅ Decode backend JSON response
        final responseBody = await response.stream.bytesToString();
        final jsonResponse = jsonDecode(responseBody);

        print('✅ Server Response: $jsonResponse');

        // ✅ Extract all required fields
        final imageUrl = jsonResponse['image_url'] ?? '';
        final status = jsonResponse['status'] ?? 'Unknown';
        final predictedStage = jsonResponse['predicted_stage'] ?? 'Unknown';
        final stageConfidence = (jsonResponse['stage_confidence'] ?? 0).toDouble();
        final diabetesChance = (jsonResponse['diabetes_chance'] ?? 0).toDouble();
        final riskCategory = jsonResponse['risk_category'] ?? 'Unknown';
        final allPredictions = List<Map<String, dynamic>>.from(jsonResponse['all_predictions'] ?? []);

        // ✅ Navigate to result screen
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ViewResultScreen(
              imageUrl: imageUrl,
              status: status,
              predictedStage: predictedStage,
              stageConfidence: stageConfidence,
              diabetesChance: diabetesChance,
              riskCategory: riskCategory,
              allPredictions: allPredictions,
            ),
          ),
        );
      } else {
        print('❌ Upload failed with status code: ${response.statusCode}');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Upload failed. Please try again.")),
        );
      }
    } catch (e) {
      Navigator.pop(context); // Ensure dialog closes on error
      print('❌ Error uploading image: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }
}
