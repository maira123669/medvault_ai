import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class MedVaultMedicalKB {
  MedVaultMedicalKB._(this._topics);

  final List<dynamic> _topics;
  static MedVaultMedicalKB? _instance;

  static final List<Map<String, dynamic>> _defaultTopics = [
    {
      'id': 'mri',
      'keywords': ['mri', 'magnetic resonance imaging', 'mri scan', 'میا آر آئی', 'ایم آر آئی'],
      'answers': {
        'english': 'MRI (Magnetic Resonance Imaging) is a medical imaging procedure that uses a strong magnetic field and radio waves to generate detailed 3D views of organs and internal body structures. Always discuss scan findings with your radiologist or physician.',
        'roman_urdu': 'MRI aik aisi imaging procedure hai jo strong magnetic field aur radio waves ka istemal kar ke jism ke andar ke organs aur tissues ki tafseeli tasweerein banati hai. Iske results ko apne doctor ke sath discuss karein.',
        'urdu': 'MRI (میگنیٹک ریزوننس امیجنگ) ایک طبی جانچ ہے جو جسم کے اندرونی اعضاء کی تفصیلی تصاویر فراہم کرتی ہے۔ اس کی رپورٹ پر ہمیشہ اپنے معالج سے مشورہ کریں۔'
      }
    },
    {
      'id': 'ct_scan',
      'keywords': ['ct scan', 'computed tomography', 'cat scan', 'سی ٹی اسکین'],
      'answers': {
        'english': 'A CT (Computed Tomography) scan is a diagnostic imaging test combining X-rays and computer processing to display cross-sectional educational views of tissues and bones. Consult your healthcare provider for clinical interpretation.',
        'roman_urdu': 'CT scan aik diagnostic imaging test hai jo X-rays aur computer processing ke zariye bones aur tissues ki cross-sectional views deta hai. Isay doctor ki guidance ke mutabiq samjhain.',
        'urdu': 'سی ٹی اسکین ایک تشخیصی ٹیسٹ ہے جو ہڈیوں اور بافتوں کی تفصیلی تراشی ہوئی تصاویر فراہم کرتا ہے۔ طبی تشریح کے لیے اپنے ڈاکٹر سے رجوع کریں۔'
      }
    },
    {
      'id': 'xray',
      'keywords': ['x-ray', 'xray', 'x ray', 'chest x-ray', 'ایکس رے'],
      'answers': {
        'english': 'An X-ray is an imaging test utilizing low-dose electromagnetic radiation to visualize skeletal structures and chest anatomy. Results should be reviewed by a qualified professional.',
        'roman_urdu': 'X-ray aik imaging test hai jo hiddiyon aur chest ki anatomy ko dekhne ke liye use hota hai. Iski report ko doctor se check karwayein.',
        'urdu': 'ایکس رے ہڈیوں اور سینے کی ساخت کا جائزہ لینے کا ایک ٹیسٹ ہے۔ اس کے نتائج کو کسی مستند ڈاکٹر سے لازمی دکھائیں۔'
      }
    },
    {
      'id': 'ultrasound',
      'keywords': ['ultrasound', 'sonography', 'usg', 'الٹراساؤنڈ'],
      'answers': {
        'english': 'An ultrasound uses reflected high-frequency sound waves for educational visualization of soft internal organs and fetal development during pregnancy.',
        'roman_urdu': 'Ultrasound sound waves ka istemal kar ke soft internal organs aur pregnancy ke doran checkup ke liye images banata hai.',
        'urdu': 'الٹراساؤنڈ آواز کی لہروں کا استعمال کرکے اندرونی اعضاء اور حمل کے دوران جائزے کے لیے تصاویر بناتا ہے۔'
      }
    },
    {
      'id': 'ecg',
      'keywords': ['ecg', 'ekg', 'electrocardiogram', 'heart trace', 'ای سی جی'],
      'answers': {
        'english': 'An ECG (Electrocardiogram) records electrical waveforms produced by the heart during each beat, helping physicians evaluate cardiac rhythm and electrical patterns. It does not provide a standalone diagnosis.',
        'roman_urdu': 'ECG dil ki electrical activity ko record karta hai taake doctor dil ki rhythm aur electrical patterns ka andaza laga sakein. Yeh aik standalone diagnosis nahi hai.',
        'urdu': 'ای سی جی (الیکٹرو کارڈیوگرام) دل کی برقی سرگرمی کو ریکارڈ کرتا ہے تاکہ معالج دل کی تال کا جائزہ لے سکیں۔ یہ اکیلے میں کوئی حتمی تشخیص نہیں ہے۔'
      }
    },
    {
      'id': 'cbc',
      'keywords': ['cbc', 'complete blood count', 'cbc test', 'blood count', 'سی بی سی'],
      'answers': {
        'english': 'A CBC (Complete Blood Count) is a laboratory blood test measuring cellular components including red blood cells, white blood cells, and platelets for educational health tracking.',
        'roman_urdu': 'CBC aik lab test hai jo red blood cells, white blood cells aur platelets ko measure karta hai. Isay doctor ki salah se interpret karein.',
        'urdu': 'سی بی سی خون کا ایک لیبارٹری ٹیسٹ ہے جو سرخ اور سفید خلیات اور پلیٹلیٹس کی پیمائش کرتا ہے۔'
      }
    },
    {
      'id': 'lft',
      'keywords': ['lft', 'liver function test', 'liver tests', 'lft report', 'ایل ایف ٹی'],
      'answers': {
        'english': 'LFT (Liver Function Tests) measure blood markers such as enzymes and bilirubin to assess hepatic health. Always consult your physician for evaluation.',
        'roman_urdu': 'LFT khoon ke zariye liver enzymes aur bilirubin ki satah ko measure karta hai. Iski report par doctor ki raaye zaroori hai.',
        'urdu': 'ایل ایف ٹی جگر کی صحت جانچنے کے لیے خون میں انزائمز اور بلیروبن کی مقدار کی پیمائش کرتا ہے۔'
      }
    },
    {
      'id': 'kft',
      'keywords': ['kft', 'renal function test', 'kidney test', 'creatinine', 'urea', 'کے ایف ٹی'],
      'answers': {
        'english': 'KFT (Kidney Function Tests) evaluate renal status by measuring indicators like serum creatinine and blood urea nitrogen (BUN).',
        'roman_urdu': 'KFT test creatinine aur urea ki satah se kidneys ki filtering status ko measure karta hai.',
        'urdu': 'کے ایف ٹی کریٹینائن اور یوریا کی پیمائش کے ذریعے گردوں کے افعال کا جائزہ لیتا ہے۔'
      }
    },
    {
      'id': 'hba1c',
      'keywords': ['hba1c', 'glycated hemoglobin', 'a1c test', 'sugar test 3 months', 'ایچ بی اے ون سی'],
      'answers': {
        'english': 'HbA1c is a laboratory test reflecting average blood glucose concentrations over the preceding 2 to 3 months.',
        'roman_urdu': 'HbA1c test pichle 2 se 3 mahino ki average blood sugar level ko reflect karta hai.',
        'urdu': 'ایچ بی اے ون سی پچھلے 2 سے 3 ماہ کے دوران اوسط بلڈ شوگر کی سطح کا جائزہ لیتا ہے۔'
      }
    },
    {
      'id': 'blood_pressure',
      'keywords': ['blood pressure', 'bp', 'hypertension', 'high blood pressure', 'بلڈ پریشر'],
      'answers': {
        'english': 'Blood pressure represents the measurement of circulating blood force against arterial walls. Standard reference ranges are typically below 120/80 mmHg, though individual targets vary under physician guidance.',
        'roman_urdu': 'Blood pressure (BP) khoon ke dabao ki measurement hai jo arteries par lagta hai. Standard reference range 120/80 mmHg se kam hoti hai, lekin doctor ki guidance zaroori hai.',
        'urdu': 'بلڈ پریشر شریانوں پر خون کے دباؤ کی پیمائش ہے۔ عام حوالہ جاتی حد 120/80 ملی میٹر مرکری سے کم ہوتی ہے، تاہم ڈاکٹر کی ہدایت اہم ہے۔'
      }
    },
    {
      'id': 'diabetes',
      'keywords': ['diabetes', 'ziyabetis', 'high sugar', 'blood sugar', 'شوگر', 'ذیابیطس'],
      'answers': {
        'english': 'Diabetes is a medical condition involving impaired glucose regulation requiring professional clinical management and monitoring.',
        'roman_urdu': 'Diabetes aik aisi condition hai jismein blood sugar regulation mutasir hoti hai aur iske liye professional medical care darkaar hoti hai.',
        'urdu': 'ذیابیطس خون میں شوگر کو کنٹرول کرنے کے نظام سے متعلق ایک طبی حالت ہے جس کے لیے پیشہ ورانہ طبی نگرانی ضروری ہے۔'
      }
    },
    {
      'id': 'anemia',
      'keywords': ['anemia', 'kmi-e-khoon', 'low hemoglobin', 'low hb', 'خون کی کمی'],
      'answers': {
        'english': 'Anemia is a term for reduced hemoglobin or red blood cell count, which can be evaluated by a healthcare professional.',
        'roman_urdu': 'Anemia hemoglobin ya red blood cells ki kami ki state hai, jiska ilaaj doctor ki salah se kiya jata hai.',
        'urdu': 'انیمیا ہیموگلوبن یا سرخ خون کے خلیات کی کمی کی حالت ہے، جس کی تشخیص معالج کرتا ہے۔'
      }
    },
    {
      'id': 'asthma',
      'keywords': ['asthma', 'damah', 'breathing difficulty', 'wheezing', 'دمه'],
      'answers': {
        'english': 'Asthma is a chronic respiratory condition marked by airway hypersensitivity and inflammation, managed under medical supervision.',
        'roman_urdu': 'Asthma aik chronic respiratory condition hai jismein airways inflammation hoti hai aur iski management doctor ki supervision mein hoti hai.',
        'urdu': 'دمہ سانس کی نالیوں کی دائمی سوزش کی بیماری ہے جس کی دیکھ بھال طبی نگرانی میں کی جاتی ہے۔'
      }
    },
    {
      'id': 'thyroid',
      'keywords': ['thyroid', 'tsh', 'hypothyroidism', 'hyperthyroidism', 'تھائیرائڈ'],
      'answers': {
        'english': 'The thyroid gland produces metabolic hormones evaluated through TSH and thyroid panel blood tests interpreted by a clinician.',
        'roman_urdu': 'Thyroid gland metabolism ke hormones banata hai jinki testing TSH blood test ke zariye hoti hai.',
        'urdu': 'تھائیرائڈ غدود میٹابولزم کے ہارمونز بناتا ہے جن کی جانچ ٹی ایس ایچ بلڈ ٹیسٹ کے ذریعے معالج کرتا ہے۔'
      }
    },
    {
      'id': 'preventive_health',
      'keywords': ['preventive health', 'wellness', 'healthy lifestyle'],
      'answers': {
        'english': 'Preventive health education emphasizes balanced nutrition, hydration, physical activity, and periodic wellness checkups with qualified providers.',
        'roman_urdu': 'Preventive health mein balanced diet, physical activity aur regular medical checkups shamil hain.',
        'urdu': 'احتیاطی صحت میں متوازن غذا، جسمانی سرگرمی اور باقاعدہ طبی معائنے شامل ہیں۔'
      }
    }
  ];

  static Future<MedVaultMedicalKB> load() async {
    if (_instance != null) return _instance!;

    try {
      final raw = await rootBundle.loadString('assets/ai/medvault_medical_kb.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final topics = decoded['topics'] as List<dynamic>? ?? _defaultTopics;
      _instance = MedVaultMedicalKB._(topics);
      return _instance!;
    } catch (e) {
      debugPrint('MedVaultMedicalKB load error (using default in-memory KB): $e');
      _instance = MedVaultMedicalKB._(_defaultTopics);
      return _instance!;
    }
  }

  String? search(String query, {String language = 'english'}) {
    final cleanQuery = query.toLowerCase().trim();
    if (cleanQuery.isEmpty) return null;

    final normalizedQuery = cleanQuery
        .replaceAll(
          RegExp(r'[^\p{L}\p{N}]+', unicode: true),
          ' ',
        )
        .trim();

    final queryWords = normalizedQuery
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toSet();

    if (queryWords.isEmpty) return null;

    Map<String, dynamic>? bestTopic;
    int bestScore = 0;

    for (final topic in _topics) {
      if (topic is! Map<String, dynamic>) continue;

      final keywords = List<String>.from(topic['keywords'] ?? []);
      int topicScore = 0;

      for (final keyword in keywords) {
        final normalizedKeyword = keyword
            .toLowerCase()
            .trim()
            .replaceAll(
              RegExp(r'[^\p{L}\p{N}]+', unicode: true),
              ' ',
            )
            .trim();

        if (normalizedKeyword.isEmpty) continue;

        final keywordWords = normalizedKeyword
            .split(RegExp(r'\s+'))
            .where((word) => word.isNotEmpty)
            .toSet();

        if (keywordWords.isEmpty) continue;

        if (normalizedQuery.contains(normalizedKeyword)) {
          if (topicScore < 100) topicScore = 100;
          continue;
        }

        if (keywordWords.every(queryWords.contains)) {
          final score = 50 + keywordWords.length;
          if (score > topicScore) topicScore = score;
        }
      }

      if (topicScore > bestScore) {
        bestScore = topicScore;
        bestTopic = topic;
      }
    }

    if (bestTopic == null || bestScore < 51) return null;

    final answers =
        Map<String, dynamic>.from(bestTopic['answers'] ?? {});

    final selectedLanguage = language.toLowerCase().trim();

    if (selectedLanguage == 'urdu' && answers['urdu'] != null) {
      return answers['urdu'].toString();
    }

    if (selectedLanguage == 'roman_urdu' &&
        answers['roman_urdu'] != null) {
      return answers['roman_urdu'].toString();
    }

    return answers['english']?.toString();
  }
}
