import 'package:flutter/material.dart';

class PatientScaffold extends StatelessWidget {
  final String title;
  final Widget body;

  const PatientScaffold({
    super.key,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.transparent, // Transparent AppBar
        elevation: 0,                         // Remove shadow
        foregroundColor: Colors.black,       // Icon/text color
      ),
      body: body,
    );
  }
}
