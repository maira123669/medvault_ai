class HealthTip {
  final String english;
  final String romanUrdu;
  final String urdu;

  const HealthTip({
    required this.english,
    required this.romanUrdu,
    required this.urdu,
  });
}

class HealthTipsService {
  static const List<HealthTip> tips = [
    HealthTip(
      english: 'Stay hydrated: Drinking 8 glasses of water daily helps maintain kidney function, energy levels, and cellular health.',
      romanUrdu: 'Pani poora piyein: Rozana 8 glass pani peene se kidneys theek rehti hain aur energy milti hai.',
      urdu: 'پانی کا استعمال زیادہ کریں: روزانہ 8 گلاس پانی پینے سے گردے صحت مند رہتے ہیں اور توانائی بحال رہتی ہے۔',
    ),
    HealthTip(
      english: 'Regular movement: A 30-minute brisk daily walk strengthens your cardiovascular system and lowers blood pressure.',
      romanUrdu: 'Rozana sair karein: Rozana 30 minute ki tez chal dil ki sehat ke liye bohot faida mand hai.',
      urdu: 'باقاعدہ ورزش: روزانہ 30 منٹ کی تیز چہل قدمی دل کی صحت کو مضبوط بناتی ہے اور بلڈ پریشر کنٹرول میں رکھتی ہے۔',
    ),
    HealthTip(
      english: 'Quality sleep: 7 to 8 hours of uninterrupted sleep every night boosts immunity, memory, and emotional well-being.',
      romanUrdu: 'Behtareen neend: Raat ko 7 se 8 ghante ki pur-sukoon neend imuniity aur dimaghi taqat barhati hai.',
      urdu: 'معیاری نیند: ہر رات 7 سے 8 گھنٹے کی پرسکون نیند مدافعتی نظام اور یادداشت کو بہتر بناتی ہے۔',
    ),
    HealthTip(
      english: 'Balanced nutrition: Incorporate colorful vegetables, whole grains, and lean proteins into every meal to nourish your body.',
      romanUrdu: 'Mutوازن ghiza: Apni diet mein sabziyan, phal aur fiber-rich khana shamil karein.',
      urdu: 'متوازن غذا: اپنے کھانے میں تازہ سبزیاں، پھل اور صحت بخش اجزاء کو شامل کریں۔',
    ),
    HealthTip(
      english: 'Stress management: Deep breathing exercises and mindful moments help reduce cortisol levels and protect heart health.',
      romanUrdu: 'Stress kam karein: Lambi saansein lene aur sukoon karne se zehni sakoon milta hai.',
      urdu: 'تناؤ سے بچاؤ: گہرے سانس لینے کی ورزشیں ذہنی تناؤ کو کم کرتی ہیں اور دل کی حفاظت کرتی ہیں۔',
    ),
  ];

  static HealthTip getDailyTip() {
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    final index = dayOfYear % tips.length;
    return tips[index];
  }

  static String getTipForLanguage(String lang) {
    final tip = getDailyTip();
    if (lang == 'urdu') return tip.urdu;
    if (lang == 'roman_urdu') return tip.romanUrdu;
    return tip.english;
  }
}
