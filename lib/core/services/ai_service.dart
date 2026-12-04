import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}

class AIService {
  // Configurable Gemini API Key (Optional environment variable or parameter)
  static String apiKey = '';

  static const String systemInstruction = '''
You are MedVault AI, a compassionate and knowledgeable medical report assistant and health companion.
Guidelines & Safety Rules:
1. Explain medical jargon, lab results, and health terminology in simple, reassuring, and accessible terms.
2. IMPORTANT: NEVER provide direct medical diagnoses or prescribe drug dosages.
3. ALWAYS include a clear note that your responses are for informational purposes only and do not replace professional medical consultation.
4. Advise consulting a licensed physician or specialist for diagnostic evaluations or treatment decisions.
5. Provide actionable, healthy lifestyle tips (hydration, sleep, balanced diet, exercise) when appropriate.
''';

  Future<String> askAI(String userPrompt, {String? reportContext}) async {
    final cleanPrompt = userPrompt.trim();
    if (cleanPrompt.isEmpty) {
      return "Please type a health or report question to get started.";
    }

    final fullPrompt = reportContext != null && reportContext.isNotEmpty
        ? "Medical Context:\n$reportContext\n\nUser Question:\n$cleanPrompt"
        : cleanPrompt;

    if (apiKey.isNotEmpty) {
      try {
        final url = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$apiKey',
        );

        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            "contents": [
              {
                "role": "user",
                "parts": [
                  {"text": "$systemInstruction\n\nUser Request: $fullPrompt"}
                ]
              }
            ]
          }),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final candidates = data['candidates'] as List?;
          if (candidates != null && candidates.isNotEmpty) {
            final content = candidates.first['content'];
            final parts = content['parts'] as List?;
            if (parts != null && parts.isNotEmpty) {
              return parts.first['text'].toString().trim();
            }
          }
        }
      } catch (e) {
        debugPrint('Gemini API call failed: $e');
      }
    }

    // Fallback Intelligent Health Assistant response generator
    return _generateIntelligentMedicalResponse(cleanPrompt, reportContext);
  }

  String _generateIntelligentMedicalResponse(String query, String? reportContext) {
    final q = query.toLowerCase();

    if (q.contains('cbc') || q.contains('blood count') || q.contains('hemoglobin') || q.contains('wbc') || q.contains('rbc')) {
      return '''
📋 **Complete Blood Count (CBC) Explanation:**

• **Hemoglobin (Hb):** Carries oxygen through your bloodstream. Low values may indicate anemia or fatigue.
• **WBC (White Blood Cells):** Key components of your immune system. Elevated levels often mean your body is fighting off an infection or inflammation.
• **Platelets:** Essential for blood clotting and wound healing.

💡 *Health Tip:* Stay well-hydrated and maintain a balanced diet rich in iron (leafy greens, lentils, dates).

⚠️ *Medical Disclaimer:* This summary is for educational guidance only. Please review your CBC lab values with your healthcare provider for clinical evaluation.''';
    }

    if (q.contains('cholesterol') || q.contains('lipid') || q.contains('triglycerides') || q.contains('hdl') || q.contains('ldl')) {
      return '''
❤️ **Lipid Profile (Cholesterol) Insights:**

• **HDL (Good Cholesterol):** Helps clear excess cholesterol from arteries back to the liver.
• **LDL (Bad Cholesterol):** High levels can lead to plaque buildup in blood vessels.
• **Triglycerides:** A type of fat found in blood related to energy intake and dietary fats.

💡 *Recommendation:* Engage in 30 minutes of aerobic activity daily and reduce saturated fats.

⚠️ *Disclaimer:* Informational explanation only. Please discuss metabolic lipid markers directly with your physician.''';
    }

    if (q.contains('sugar') || q.contains('glucose') || q.contains('hba1c') || q.contains('diabetes')) {
      return '''
🩸 **Blood Glucose & HbA1c Overview:**

• **Fasting Blood Sugar:** Measures blood glucose after 8 hours of fasting.
• **HbA1c:** Reflects your average blood glucose control over the past 2–3 months.

💡 *Tip:* Opt for complex carbohydrates, fiber-rich foods, and stay physically active after meals.

⚠️ *Disclaimer:* MedVault AI does not prescribe insulin or anti-diabetic medications. Consult your endocrinologist or primary doctor for guidance.''';
    }

    if (q.contains('bp') || q.contains('blood pressure') || q.contains('hypertension')) {
      return '''
🫀 **Blood Pressure Metrics:**

• **Systolic (Top number):** Measures arterial pressure when your heart contracts.
• **Diastolic (Bottom number):** Measures pressure when your heart rests between beats.

💡 *Lifestyle Advice:* Limit sodium intake, manage stress through breathing exercises, and maintain regular sleep schedules.

⚠️ *Disclaimer:* Consult your doctor for blood pressure target evaluation.''';
    }

    if (q.contains('report') || q.contains('understand') || q.contains('explain') || (reportContext != null && reportContext.isNotEmpty)) {
      return '''
📄 **Medical Report Summary Guide:**

Medical reports typically consist of:
1. **Reference Ranges:** Standard expected baseline values for healthy individuals.
2. **Flagged Values (High/Low):** Indicators that fall slightly outside standard statistical limits.
3. **Clinical Impression:** The pathologist's or radiologist's observation.

💡 *Next Step:* Upload your document in the **Reports** section to store it securely, and share it with your doctor using **Doctor Share**.

⚠️ *Safety Note:* Always seek direct guidance from a qualified doctor to interpret specific diagnostic findings.''';
    }

    return '''
🤖 **MedVault Health Assistant:**

I can assist you with:
• Translating complex medical jargon into clear terms.
• Explaining common blood test parameters (CBC, Lipid Panel, Blood Sugar, Thyroid).
• Summarizing diagnostic reports and lab findings.
• Offering general lifestyle, nutrition, and preventive health guidance.

*How can I help you understand your health records today?*

⚠️ *Reminder:* MedVault AI provides informational insights only and is not a substitute for professional medical advice, diagnosis, or treatment.''';
  }
}
