import 'package:flutter/material.dart';

class RecommendationFormScreen extends StatelessWidget {
  const RecommendationFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Add Recommendation')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              decoration: InputDecoration(
                labelText: 'Enter your recommendation',
                border: OutlineInputBorder(),
              ),
              maxLines: 5,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // TODO: Add logic to save recommendation
              },
              child: Text('Submit Recommendation'),
            ),
          ],
        ),
      ),
    );
  }
}
