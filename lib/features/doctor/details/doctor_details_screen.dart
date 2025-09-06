import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart'; // 👈 Add this
import 'package:cloud_firestore/cloud_firestore.dart'; // 👈 Add this
import '../../auth/login_screen.dart';
import 'package:path/path.dart' as path;

class DoctorDetailsScreen extends StatefulWidget {
  const DoctorDetailsScreen({super.key});

  @override
  State<DoctorDetailsScreen> createState() => _DoctorDetailsScreenState();
}

class _DoctorDetailsScreenState extends State<DoctorDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _specializationController = TextEditingController();
  final TextEditingController _experienceController = TextEditingController();
  final TextEditingController _clinicAddressController = TextEditingController();
  final TextEditingController _contactNumberController = TextEditingController();
  final TextEditingController _licenseNumberController = TextEditingController();

  String? _selectedGender;
  File? _pickedImage;
  String? _imageUrl;

  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _nameController.dispose();
    _specializationController.dispose();
    _experienceController.dispose();
    _clinicAddressController.dispose();
    _contactNumberController.dispose();
    _licenseNumberController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _pickedImage = File(image.path));
    }
  }

  Future<void> _uploadImage() async {
    if (_pickedImage == null) return;

    try {
      // Keep the original file extension (e.g. .jpg, .png)
      final fileExtension = path.extension(_pickedImage!.path);
      final fileName = 'doctor_profiles/${DateTime.now().millisecondsSinceEpoch}$fileExtension';
      final ref = FirebaseStorage.instance.ref().child(fileName);

      final uploadTask = ref.putFile(_pickedImage!);

      // Wait for upload to complete
      final snapshot = await uploadTask;
      _imageUrl = await snapshot.ref.getDownloadURL();
      print("✅ Image uploaded to Firebase: $_imageUrl");
    } catch (e) {
      print("❌ Error uploading image: $e");
      _imageUrl = '';
    }



  }

  void _submitDetails() async {
    if (_formKey.currentState!.validate() && _selectedGender != null) {
      try {
        // Upload image to Firebase Storage (if selected)
        if (_pickedImage != null) {
          await _uploadImage();
        }

        final user = FirebaseAuth.instance.currentUser;
        if (user == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("User not authenticated")),
          );
          return;
        }

        final uid = user.uid;

        // Save doctor details in Firestore under 'doctors' collection
        await FirebaseFirestore.instance.collection('doctors').doc(uid).set({
          'uid': uid,
          'name': _nameController.text.trim(),
          'specialization': _specializationController.text.trim(),
          'experience': _experienceController.text.trim(),
          'clinicAddress': _clinicAddressController.text.trim(),
          'contactNumber': _contactNumberController.text.trim(),
          'gender': _selectedGender,
          'licenseNumber': _licenseNumberController.text.trim(),
          'profileImageUrl': _imageUrl ?? '',
          'createdAt': FieldValue.serverTimestamp(),
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Doctor details submitted successfully!")),
        );

        Future.delayed(const Duration(seconds: 1), () {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
          );
        });
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Something went wrong")),
        );
        print("Firestore error: $e");
      }
    } else if (_selectedGender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a gender")),
      );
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
                  const Icon(Icons.medical_services_outlined, size: 60, color: Colors.blueAccent),
                  const SizedBox(height: 16),
                  const Text(
                    'Doctor Profile Details',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF041A5E)),
                  ),
                  const SizedBox(height: 24),

                  _buildTextField(_nameController, "Full Name", textCap: TextCapitalization.words),
                  _buildTextField(_specializationController, "Specialization", textCap: TextCapitalization.words),
                  _buildTextField(_experienceController, "Years of Experience", isNumeric: true),
                  _buildTextField(_clinicAddressController, "Clinic Address", textCap: TextCapitalization.sentences),
                  _buildTextField(_contactNumberController, "Contact Number", isNumeric: true, maxLength: 10),

                  _buildGenderSelector(),

                  _buildTextField(_licenseNumberController, "License Number", textCap: TextCapitalization.characters),

                  const SizedBox(height: 10),
                  _buildImagePicker(),

                  const SizedBox(height: 24),

                  ElevatedButton(
                    onPressed: _submitDetails,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4D77FF),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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

  Widget _buildImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Upload ID Proof or Profile Picture", style: TextStyle(fontSize: 16)),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _pickImage,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade400),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.upload_file, color: Colors.blue),
                const SizedBox(width: 10),
                Text(_pickedImage == null ? "Choose File" : "File Selected", style: const TextStyle(fontSize: 15)),
              ],
            ),
          ),
        ),
        if (_pickedImage != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Image.file(_pickedImage!, height: 100),
          ),
      ],
    );
  }

  Widget _buildTextField(
      TextEditingController controller,
      String labelText, {
        bool isNumeric = false,
        int? maxLength,
        TextCapitalization textCap = TextCapitalization.none,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: TextFormField(
        controller: controller,
        maxLength: maxLength,
        keyboardType: isNumeric ? TextInputType.number : TextInputType.text,
        textCapitalization: textCap,
        decoration: InputDecoration(
          labelText: labelText,
          prefixIcon: const Icon(Icons.person_outline),
          counterText: "",
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) return "$labelText is required";
          if (labelText == "Contact Number" && value.trim().length != 10) return "Enter a valid 10-digit number";
          if (labelText == "Years of Experience") {
            final exp = int.tryParse(value.trim());
            if (exp == null || exp < 0) return "Enter valid years of experience";
          }
          if (labelText == "License Number" && value.trim().length < 5) return "Enter a valid license number";
          return null;
        },
      ),
    );
  }

  Widget _buildGenderSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 10, bottom: 5),
          child: Text("Gender", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        ),
        RadioListTile<String>(
          title: const Text("Male"),
          value: "Male",
          groupValue: _selectedGender,
          onChanged: (value) => setState(() => _selectedGender = value),
        ),
        RadioListTile<String>(
          title: const Text("Female"),
          value: "Female",
          groupValue: _selectedGender,
          onChanged: (value) => setState(() => _selectedGender = value),
        ),
        RadioListTile<String>(
          title: const Text("Other"),
          value: "Other",
          groupValue: _selectedGender,
          onChanged: (value) => setState(() => _selectedGender = value),
        ),
      ],
    );
  }
}
