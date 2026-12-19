
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'services/medicine_ocr_service.dart';
import 'package:flutter_tts/flutter_tts.dart';

class MedicineScannerScreen extends StatefulWidget {
  const MedicineScannerScreen({super.key});

  @override
  State<MedicineScannerScreen> createState() =>
      _MedicineScannerScreenState();
}

class _MedicineScannerScreenState extends State<MedicineScannerScreen> {
  static const teal = Color(0xFF15988B);
  static const darkTeal = Color(0xFF173E3B);
  static const background = Color(0xFFF7FBFA);
  static const mint = Color(0xFFEAF8F5);

  final ImagePicker _picker = ImagePicker();
  final MedicineOcrService _ocr = MedicineOcrService();
  final TextEditingController _textController = TextEditingController();
  final FlutterTts _tts = FlutterTts();
  bool _isSpeaking = false;
  bool _isPaused = false;

  Future<void> _initTts() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.45);
    await _tts.setVolume(1.0);

    _tts.setStartHandler(() {
      if (mounted) {
        setState(() {
          _isSpeaking = true;
          _isPaused = false;
        });
      }
    });

    _tts.setCompletionHandler(() {
      if (mounted) {
        setState(() {
          _isSpeaking = false;
          _isPaused = false;
        });
      }
    });

    _tts.setCancelHandler(() {
      if (mounted) {
        setState(() {
          _isSpeaking = false;
          _isPaused = false;
        });
      }
    });
  }

  Future<void> _speakText() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> _pauseSpeech() async {
    await _tts.pause();
    if (mounted) setState(() => _isPaused = true);
  }

  Future<void> _resumeSpeech() async {
    await _speakText();
  }

  Future<void> _stopSpeech() async {
    await _tts.stop();
    if (mounted) {
      setState(() {
        _isSpeaking = false;
        _isPaused = false;
      });
    }
  }

  XFile? _selectedImage;
  bool _isProcessing = false;
  String? _error;

  bool get _hasResult => _textController.text.trim().isNotEmpty;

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
      setState(() => _error = 'Unable to open image source.');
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

  Future<void> _copyText() async {
    if (!_hasResult) return;

    await Clipboard.setData(
      ClipboardData(text: _textController.text),
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Extracted text copied.')),
    );
  }

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  @override
  void dispose() {
    _tts.stop();
    _textController.dispose();
    _ocr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: darkTeal,
        elevation: 0,
        title: const Text(
          'Medicine Scanner',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Clear scanner',
            onPressed: _isProcessing ? null : _clearScanner,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _headerCard(),
              const SizedBox(height: 22),

              _sectionTitle('Scan medicine label', '01'),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _sourceButton(
                      icon: Icons.camera_alt_rounded,
                      title: 'Camera',
                      subtitle: 'Take photo',
                      onTap: () => _selectImage(ImageSource.camera),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _sourceButton(
                      icon: Icons.photo_library_rounded,
                      title: 'Gallery',
                      subtitle: 'Choose image',
                      onTap: () => _selectImage(ImageSource.gallery),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              _sectionTitle('Image preview', '02'),
              const SizedBox(height: 12),

              _imagePreview(),

              if (_selectedImage != null) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _isProcessing ? null : _extractText,
                  icon: _isProcessing
                      ? const SizedBox(
                    height: 19,
                    width: 19,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(Icons.document_scanner_rounded),
                  label: Text(
                    _isProcessing ? 'Reading label...' : 'Extract Label Text',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: teal,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ],

              if (_error != null) ...[
                const SizedBox(height: 14),
                _errorCard(_error!),
              ],

              const SizedBox(height: 26),

              _sectionTitle('Scan results', '03'),
              const SizedBox(height: 12),

              _resultCard(),

              const SizedBox(height: 18),

              _safetyCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _headerCard() {
    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEAF8F5), Color(0xFFD9F1EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: teal.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.document_scanner_rounded,
                  color: teal,
                  size: 29,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.auto_awesome, color: teal, size: 14),
                    SizedBox(width: 5),
                    Text(
                      'ML KIT OCR',
                      style: TextStyle(
                        color: darkTeal,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Read Medicine Labels',
            style: TextStyle(
              color: darkTeal,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Scan printed medicine packaging and extract visible text with on-device text recognition.',
            style: TextStyle(
              color: Color(0xFF56716C),
              height: 1.5,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, String number) {
    return Row(
      children: [
        Container(
          height: 29,
          width: 29,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: mint,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            number,
            style: const TextStyle(
              color: teal,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            color: darkTeal,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  Widget _sourceButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: _isProcessing ? null : onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: teal.withValues(alpha: 0.12)),
          ),
          child: Column(
            children: [
              Icon(icon, color: teal, size: 29),
              const SizedBox(height: 9),
              Text(
                title,
                style: const TextStyle(
                  color: darkTeal,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imagePreview() {
    return Container(
      height: 225,
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: teal.withValues(alpha: 0.12)),
      ),
      child: _selectedImage != null
          ? ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Image.file(
          File(_selectedImage!.path),
          fit: BoxFit.contain,
          width: double.infinity,
        ),
      )
          : const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_photo_alternate_outlined,
            size: 48,
            color: teal,
          ),
          SizedBox(height: 12),
          Text(
            'Your medicine image will appear here',
            style: TextStyle(
              color: darkTeal,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Choose Camera or Gallery to begin',
            style: TextStyle(color: Colors.black45, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _resultCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: teal.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: darkTeal.withValues(alpha: 0.035),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.text_snippet_rounded, color: teal),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'Extracted label text',
                  style: TextStyle(
                    color: darkTeal,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              if (_hasResult)
                IconButton(
                  tooltip: 'Copy text',
                  onPressed: _copyText,
                  icon: const Icon(Icons.copy_rounded, color: teal),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_hasResult) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _speakText,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(_isPaused ? 'Play again' : 'Read aloud'),
                  style: FilledButton.styleFrom(
                    backgroundColor: teal,
                    foregroundColor: Colors.white,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _isSpeaking && !_isPaused
                      ? _pauseSpeech
                      : null,
                  icon: const Icon(Icons.pause_rounded),
                  label: const Text('Pause'),
                ),
                OutlinedButton.icon(
                  onPressed: _isSpeaking || _isPaused
                      ? _stopSpeech
                      : null,
                  icon: const Icon(Icons.stop_rounded),
                  label: const Text('Stop'),
                ),
              ],
            ),
          ],          TextField(
            controller: _textController,
            onChanged: (_) => setState(() {}),
            minLines: 5,
            maxLines: 12,
            decoration: InputDecoration(
              hintText: 'Your recognized text will appear here...',
              hintStyle: const TextStyle(color: Colors.black38),
              filled: true,
              fillColor: background,
              contentPadding: const EdgeInsets.all(15),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.edit_note_rounded, color: teal, size: 19),
              const SizedBox(width: 5),
              const Expanded(
                child: Text(
                  'You can edit recognized text',
                  style: TextStyle(color: Colors.black45, fontSize: 11),
                ),
              ),
              Text(
                '${_textController.text.length} characters',
                style: const TextStyle(color: teal, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _errorCard(String message) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F0),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Colors.redAccent),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _safetyCard() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: mint,
        borderRadius: BorderRadius.circular(17),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.verified_user_outlined, color: teal, size: 21),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Important: OCR only extracts visible printed text. It does not confirm medicine identity, authenticity, safety, or appropriate use. Check medicine details with a pharmacist or qualified healthcare professional.',
              style: TextStyle(
                color: darkTeal,
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


