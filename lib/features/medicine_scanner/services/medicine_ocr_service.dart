import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

class MedicineOcrService {
  final TextRecognizer _recognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  Future<String> extractText(XFile image) async {
    try {
      final inputImage = InputImage.fromFilePath(image.path);
      final recognizedText = await _recognizer.processImage(inputImage);

      return recognizedText.text.trim();
    } catch (e) {
      throw Exception('Unable to read text from this image.');
    }
  }

  Future<void> dispose() async {
    await _recognizer.close();
  }
}