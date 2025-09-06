import 'package:flutter/material.dart';
import '../../auth/login_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
class PatientDetailsScreen extends StatefulWidget {
  const PatientDetailsScreen({super.key});

  @override
  State<PatientDetailsScreen> createState() => _PatientDetailsScreenState();
}

class _PatientDetailsScreenState extends State<PatientDetailsScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _contactNumberController = TextEditingController();

  String? _selectedGender;
  bool _genderError = false;

    void _submitForm() async {
      final isValid = _formKey.currentState!.validate();
      setState(() {
        _genderError = _selectedGender == null;
      });

      if (isValid && !_genderError) {
        try {
          final uid = FirebaseAuth.instance.currentUser?.uid;

          if (uid == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("User not logged in")),
            );
            return;
          }

          // ✅ Store patient details in Firestore
          await FirebaseFirestore.instance.collection('patients').doc(uid).set({
            'uid': uid,
            'name': _nameController.text.trim(),
            'age': int.tryParse(_ageController.text.trim()),
            'gender': _selectedGender,
            'address': _addressController.text.trim(),
            'contactNumber': _contactNumberController.text.trim(),
            'createdAt': FieldValue.serverTimestamp(),
            'role': 'patient',

          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Patient details submitted successfully!")),
          );

          // Navigate to login
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
                (Route<dynamic> route) => false,
          );
        } catch (e) {
          print("Error saving patient details: $e");
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Failed to submit details. Try again.")),
          );
        }
      }
    }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Container(
            width: 400,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 12,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.person_outline, size: 60, color: Colors.blueAccent),
                  const SizedBox(height: 16),
                  const Text(
                    'Patient Details',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF041A5E),
                    ),
                  ),
                  const SizedBox(height: 24),

                  _buildTextField(_nameController, "Full Name"),
                  _buildTextField(_ageController, "Age", isNumeric: true),
                  const SizedBox(height: 10),
                  _buildGenderSelector(),

                  if (_genderError)
                    const Padding(
                      padding: EdgeInsets.only(left: 8.0, bottom: 8.0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text("Please select a gender", style: TextStyle(color: Colors.red)),
                      ),
                    ),

                  _buildTextField(_addressController, "Address"),
                  _buildTextField(_contactNumberController, "Contact Number", isNumeric: true),

                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _submitForm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4D77FF),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    child: const Text("Submit"),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String labelText, {bool isNumeric = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: TextFormField(
        controller: controller,
        keyboardType: isNumeric ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: labelText,
          prefixIcon: const Icon(Icons.edit_outlined),
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return "$labelText is required";
          }
          return null;
        },
      ),
    );
  }

  Widget _buildGenderSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Gender", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        RadioListTile<String>(
          title: const Text('Male'),
          value: 'Male',
          groupValue: _selectedGender,
          onChanged: (value) => setState(() => _selectedGender = value),
        ),
        RadioListTile<String>(
          title: const Text('Female'),
          value: 'Female',
          groupValue: _selectedGender,
          onChanged: (value) => setState(() => _selectedGender = value),
        ),
        RadioListTile<String>(
          title: const Text('Other'),
          value: 'Other',
          groupValue: _selectedGender,
          onChanged: (value) => setState(() => _selectedGender = value),
        ),
      ],
    );
  }
}
