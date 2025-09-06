import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:saurabh/features/patient/view_result/prediction_result.dart';
class IrisApiService {
  static const String apiUrl = 'http://10.75.14.105:5001/predict';

  /// Upload image and return JSON response
  static Future<Map<String, dynamic>?> uploadImage(File imageFile) async {
    try {
      final uri = Uri.parse(apiUrl);
      final request = http.MultipartRequest('POST', uri);

      request.files.add(
        await http.MultipartFile.fromPath('file', imageFile.path),
      );

      request.headers.addAll({"Accept": "application/json"});

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );

      if (streamedResponse.statusCode == 200) {
        final responseBody = await streamedResponse.stream.bytesToString();
        final jsonResponse = jsonDecode(responseBody);
        debugPrint('✅ Server Response: $jsonResponse');
        return jsonResponse;
      } else {
        debugPrint(
            '❌ Upload failed with status code: ${streamedResponse.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('❌ Error uploading image: $e');
      return null;
    }
  }

  /// Upload image and navigate to result screen
  static Future<void> uploadImageAndShowResult(
      BuildContext context, File imageFile) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final result = await uploadImage(imageFile);

    Navigator.pop(context); // Close loading dialog

    if (result != null) {
      final imageUrl = result['image_url'] ?? '';
      final prediction = result['status'] ?? 'Unknown';
      final confidence = (result['confidence'] ?? 0).toDouble();

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => IrisResultScreen(
            imageUrl: imageUrl,
            prediction: prediction,
            confidence: confidence,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Upload failed. Please try again.")),
      );
    }
  }
}
