
import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  static Future<String> extractTextFromImage(String imagePath) async {
    final imageFile = File(imagePath);

    if (!await imageFile.exists()) {
      throw Exception('Selected image file was not found.');
    }

    final textRecognizer = TextRecognizer(
      script: TextRecognitionScript.latin,
    );

    try {
      final inputImage = InputImage.fromFilePath(imagePath);

      final recognizedText =
      await textRecognizer.processImage(inputImage);

      return recognizedText.text.trim();
    } catch (e) {
      throw Exception('Failed to extract text from image: $e');
    } finally {
      await textRecognizer.close();
    }
  }
}
