import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'features/auth/login_screen.dart';
import 'firebase_options.dart';
import 'features/auth/welcome_screen.dart';
import 'features/patient/dashboard/patient_dashboard_screen.dart';
import 'features/doctor/doctor_profile_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  print("✅ Firebase Initialized Successfully");
  print("Current UID: ${FirebaseAuth.instance.currentUser?.uid}");

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Aarogya Drishti',
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        scaffoldBackgroundColor: Colors.white,
        fontFamily: 'Roboto',
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: AuthChecker(),
      routes: {
        '/doctorProfile': (context) => DoctorProfileScreen(),
        '/login': (context) => const LoginScreen(),
      },
    );
  }
}

// 🔐 Check login state and send to Dashboard with patientName
class AuthChecker extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      // User is logged in, extract displayName or fallback to email
      final name = user.displayName ?? user.email?.split('@').first ?? 'Guest';

      return PatientDashboardScreen(patientName: name);
    } else {
      return const WelcomeScreen();
    }
  }
}
