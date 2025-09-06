import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../../../core/services/api_service2.dart';

class IrisCaptureScreen extends StatefulWidget {
  const IrisCaptureScreen({super.key});

  @override
  State<IrisCaptureScreen> createState() => _IrisCaptureScreenState();
}

class _IrisCaptureScreenState extends State<IrisCaptureScreen> {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;
  bool _isUploading = false;
  XFile? _capturedImage;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    _cameras = await availableCameras();

    if (_cameras != null && _cameras!.isNotEmpty) {
      _controller = CameraController(
        _cameras![0],
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      try {
        await _controller!.initialize();
        if (_controller!.value.isInitialized) {
          await _controller!.setFocusMode(FocusMode.auto);
          await _controller!.setExposureMode(ExposureMode.auto);
        }
        setState(() => _isCameraInitialized = true);
      } catch (e) {
        debugPrint('Error initializing camera: $e');
      }
    }
  }

  Future<void> _captureAndUploadImage() async {
    if (!_controller!.value.isInitialized) return;

    try {
      setState(() => _isUploading = true);

      final XFile imageFile = await _controller!.takePicture();
      setState(() => _capturedImage = imageFile);

      final File file = File(imageFile.path);

      // Upload image & show result screen
      await IrisApiService.uploadImageAndShowResult(context, file);
    } catch (e) {
      debugPrint('Error capturing/uploading image: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() => _isUploading = false);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Capture Iris Image')),
      body: _isCameraInitialized
          ? Column(
        children: [
          AspectRatio(
            aspectRatio: _controller!.value.aspectRatio,
            child: CameraPreview(_controller!),
          ),
          const SizedBox(height: 10),
          if (_capturedImage != null)
            Image.file(File(_capturedImage!.path), height: 200),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: _isUploading ? null : _captureAndUploadImage,
            child: _isUploading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Capture & Upload'),
          ),
        ],
      )
          : const Center(child: CircularProgressIndicator()),
    );
  }
}
