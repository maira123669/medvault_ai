import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'services/medicine_ocr_service.dart';

class MedicineScannerScreen extends StatefulWidget {
  const MedicineScannerScreen({super.key});

  @override
  State<MedicineScannerScreen> createState() =>
      _MedicineScannerScreenState();
}

class _MedicineScannerScreenState extends State<MedicineScannerScreen> {
  final ImagePicker _picker = ImagePicker();
  final MedicineOcrService _ocr = MedicineOcrService();
  final TextEditingController _textController = TextEditingController();

  XFile? _selectedImage;
  bool _isProcessing = false;
  String? _error;

  Future<void> _selectImage(ImageSource source) async {
    try {
      final image = await _picker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 2000,
      );

      if (image == null || !mounted) return;

      setState(() {
        _selectedImage = image;
        _textController.clear();
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to open the selected image source.';
      });
    }
  }

  Future<void> _extractText() async {
    final image = _selectedImage;
    if (image == null || _isProcessing) return;

    setState(() {
      _isProcessing = true;
      _error = null;
      _textController.clear();
    });

    try {
      final result = await _ocr.extractText(image);

      if (!mounted) return;

      setState(() {
        _textController.text = result;
        if (result.isEmpty) {
          _error = 'No readable text found. Try a clearer image.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Text extraction failed. Please try another image.';
      });
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _clearScanner() {
    setState(() {
      _selectedImage = null;
      _textController.clear();
      _error = null;
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _ocr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const teal = Color(0xFF15988B);
    const darkTeal = Color(0xFF173E3B);

    return Scaffold(
      backgroundColor: const Color(0xFFF7FBFA),
      appBar: AppBar(
        title: const Text(
          'Medicine Scanner',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: darkTeal,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF8F5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.document_scanner_rounded,
                      color: teal,
                      size: 42,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Read Medicine Labels',
                      style: TextStyle(
                        color: darkTeal,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 7),
                    Text(
                      'Capture or select a medicine package to extract its printed text using offline OCR.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.black54,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: _sourceButton(
                      icon: Icons.camera_alt_rounded,
                      label: 'Camera',
                      onTap: () => _selectImage(ImageSource.camera),
                      color: teal,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _sourceButton(
                      icon: Icons.photo_library_rounded,
                      label: 'Gallery',
                      onTap: () => _selectImage(ImageSource.gallery),
                      color: darkTeal,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              if (_selectedImage != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.file(
                    File(_selectedImage!.path),
                    height: 230,
                    width: double.infinity,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _isProcessing ? null : _extractText,
                  icon: _isProcessing
                      ? const SizedBox(
                          height: 19,
                          width: 19,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.text_fields_rounded),
                  label: Text(
                    _isProcessing ? 'Reading Text...' : 'Extract Text',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: teal,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _isProcessing ? null : _clearScanner,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Clear and Start Again'),
                ),
              ] else
                Container(
                  height: 180,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.image_outlined,
                        size: 48,
                        color: Colors.black38,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No image selected',
                        style: TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 22),
              const Text(
                'Extracted Label Text',
                style: TextStyle(
                  color: darkTeal,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _textController,
                minLines: 5,
                maxLines: 12,
                decoration: InputDecoration(
                  hintText: 'Extracted text will appear here...',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Note: OCR reads visible text only. It does not verify medicine identity, safety, or medical use.',
                style: TextStyle(
                  color: Colors.black54,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sourceButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color color,
  }) {
    return FilledButton.icon(
      onPressed: _isProcessing ? null : onTap,
      icon: Icon(icon),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: color,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}