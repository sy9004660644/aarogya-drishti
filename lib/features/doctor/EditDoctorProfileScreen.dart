import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class EditDoctorProfileScreen extends StatefulWidget {
  const EditDoctorProfileScreen({Key? key}) : super(key: key);

  @override
  State<EditDoctorProfileScreen> createState() => _EditDoctorProfileScreenState();
}

class _EditDoctorProfileScreenState extends State<EditDoctorProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final picker = ImagePicker();

  String? profileImageUrl;
  File? _image;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController specialtyController = TextEditingController();
  final TextEditingController experienceController = TextEditingController();
  final TextEditingController clinicAddressController = TextEditingController();
  final TextEditingController licenseController = TextEditingController();

  String? selectedGender;

  @override
  void initState() {
    super.initState();
    fetchDoctorData();
  }

  Future<void> fetchDoctorData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('doctors').doc(user.uid).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;

        setState(() {
          nameController.text = data['name'] ?? '';
          phoneController.text = data['phone'] ?? '';
          specialtyController.text = data['specialty'] ?? '';
          experienceController.text = data['experience'] ?? '';
          clinicAddressController.text = data['clinicAddress'] ?? '';
          licenseController.text = data['licenseNumber'] ?? '';
          selectedGender = data['gender'];
          profileImageUrl = data['profileImageUrl'];
        });
      }
    }
  }

  Future<void> _pickImage() async {
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _image = File(picked.path);
      });
    }
  }

  /// ✅ Uploads to path following your rules:
  /// doctor_profiles/{uid}/{timestamp}.jpg
  Future<String?> _uploadImage(File image) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final fileName = "${DateTime.now().millisecondsSinceEpoch}.jpg";
    final ref = FirebaseStorage.instance.ref().child("doctor_profiles/${user.uid}/$fileName");

    await ref.putFile(image);
    return await ref.getDownloadURL();
  }

  Future<void> _deleteImage() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // Delete all files in doctor's folder (optional cleanup)
      final folderRef = FirebaseStorage.instance.ref().child("doctor_profiles/${user.uid}");
      final items = await folderRef.listAll();
      for (var item in items.items) {
        await item.delete();
      }
    } catch (e) {
      print("No existing image found to delete: $e");
    }

    await FirebaseFirestore.instance.collection('doctors').doc(user.uid).update({
      'profileImageUrl': '',
    });

    setState(() {
      profileImageUrl = null;
      _image = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile picture removed')),
    );
  }

  Future<void> updateDoctorProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    String? imageUrl = profileImageUrl;

    if (_image != null) {
      imageUrl = await _uploadImage(_image!);
    }

    await FirebaseFirestore.instance.collection('doctors').doc(user.uid).update({
      'name': nameController.text.trim(),
      'phone': phoneController.text.trim(),
      'specialty': specialtyController.text.trim(),
      'experience': experienceController.text.trim(),
      'clinicAddress': clinicAddressController.text.trim(),
      'licenseNumber': licenseController.text.trim(),
      'gender': selectedGender ?? '',
      'profileImageUrl': imageUrl ?? '',
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated successfully')),
    );
    Navigator.pop(context);
  }

  Widget buildInfoTile(String label, TextEditingController controller, {TextInputType? keyboardType}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Required';
              }
              if (label == 'Phone' && value.trim().length < 10) {
                return 'Enter valid phone';
              }
              return null;
            },
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildGenderDropdown() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Gender", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          DropdownButtonFormField<String>(
            value: selectedGender,
            validator: (value) => value == null ? 'Select gender' : null,
            items: ['Male', 'Female', 'Other']
                .map((gender) => DropdownMenuItem(value: gender, child: Text(gender)))
                .toList(),
            onChanged: (val) => setState(() => selectedGender = val),
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
      ),
      body: profileImageUrl == null && _image == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              GestureDetector(
                onTap: _pickImage,
                onLongPress: _deleteImage,
                child: CircleAvatar(
                  radius: 50,
                  backgroundImage: _image != null
                      ? FileImage(_image!) as ImageProvider
                      : (profileImageUrl != null && profileImageUrl!.isNotEmpty
                      ? NetworkImage(profileImageUrl!) as ImageProvider
                      : null),
                  child: (_image == null && (profileImageUrl == null || profileImageUrl!.isEmpty))
                      ? const Icon(
                    Icons.person,
                    size: 50,
                    color: Colors.grey,
                  )
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              buildInfoTile('Name', nameController),
              buildInfoTile('Phone', phoneController, keyboardType: TextInputType.phone),
              buildInfoTile('Specialty', specialtyController),
              buildInfoTile('Experience', experienceController),
              buildInfoTile('Clinic Address', clinicAddressController),
              buildInfoTile('License Number', licenseController),
              buildGenderDropdown(),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: updateDoctorProfile,
                child: const Text('Save Changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
