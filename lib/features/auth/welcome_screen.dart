import 'dart:async';
import 'package:flutter/material.dart';
import 'login_screen.dart'; // 👉 This will be your next step

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  @override
  void initState() {
    super.initState();

    // ⏳ Wait 5 seconds then navigate
    Timer(const Duration(seconds: 5), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 🔹 Background image
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage("assets/images/login_bg.jpg"), // Your background
                fit: BoxFit.cover,
              ),
            ),
          ),

          // 🔹 Semi-transparent overlay
          Container(
            color: Colors.black.withOpacity(0.5),
          ),

          // 🔹 Centered Icon + Title
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(
                  Icons.local_hospital, // You can change to other medical icon if needed
                  size: 70,
                  color: Colors.white70,
                  shadows: [
                    Shadow(
                      blurRadius: 8.0,
                      color: Colors.black54,
                      offset: Offset(2, 2),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                Text(
                  "Aarogya Drishti",
                  style: TextStyle(
                    color: Color(0xFF01052E), // Violet/Dark Charcoal
                    fontSize: 35,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                    shadows: [
                      Shadow(
                        blurRadius: 8.0,
                        color: Colors.black38,
                        offset: Offset(1, 2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
