
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';

class MedVaultV55Result {
  final bool accepted;
  final String answer;
  final double score;
  final double margin;
  final List<Map<String, dynamic>> results;

  const MedVaultV55Result({
    required this.accepted,
    required this.answer,
    required this.score,
    required this.margin,
    required this.results,
  });
}

class MedVaultV55Engine {
  MedVaultV55Engine._(this._model);

  final Map<String, dynamic> _model;

  late final List<dynamic> _examples = _model['examples'];
  late final Map<String, dynamic> _wordVectorizer =
  _model['word_vectorizer'];
  late final Map<String, dynamic> _charVectorizer =
  _model['char_vectorizer'];
  late final Map<String, dynamic> _wordMatrix = _model['word_matrix'];
  late final Map<String, dynamic> _charMatrix = _model['char_matrix'];
  late final Map<String, dynamic> _bm25 = _model['bm25'];
  late final Map<String, dynamic> _config = _model['configuration'];

  static const String fallback =
      "I'm not confident that I found a sufficiently relevant answer. "
      "Please rephrase your question or consult a qualified professional "
      "for medical concerns.";

  static Future<MedVaultV55Engine> load() async {
    final raw =
    await rootBundle.loadString('assets/ai/medvault_v55.json');

    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final engine = MedVaultV55Engine._(decoded);

    engine._validate();
    return engine;
  }

  int get exampleCount => _examples.length;

  String get version => (_model['version'] ?? 'V5.5').toString();

  void _validate() {
    if (_examples.length != 302) {
      throw const FormatException('Expected 302 examples.');
    }

    _validateMatrix(_wordMatrix, 302, 1402);
    _validateMatrix(_charMatrix, 302, 9319);

    if ((_wordVectorizer['idf'] as List).length != 1402 ||
        (_charVectorizer['idf'] as List).length != 9319) {
      throw const FormatException('Invalid vectorizer dimensions.');
    }
  }

  void _validateMatrix(
      Map<String, dynamic> matrix,
      int rows,
      int columns,
      ) {
    final shape = List<int>.from(matrix['shape']);
    final indptr = List<int>.from(matrix['indptr']);
    final indices = List<int>.from(matrix['indices']);
    final data = matrix['data'] as List;

    if (shape.length != 2 ||
        shape[0] != rows ||
        shape[1] != columns ||
        indptr.length != rows + 1 ||
        indices.length != data.length ||
        indptr.last != data.length) {
      throw const FormatException('Invalid sparse matrix.');
    }
  }

  static String normalizeText(String input) {
    var text = input.toLowerCase().trim();

    text = text
        .replaceAll('Ã˜Â¢', 'Ã˜Â§')
        .replaceAll('Ã˜Â£', 'Ã˜Â§')
        .replaceAll('Ã˜Â¥', 'Ã˜Â§')
        .replaceAll('Ã˜Â¤', 'Ã™Ë†')
        .replaceAll('Ã˜Â¦', 'Ã›Å’');

    text = text.replaceAll(
      RegExp(r'[^\p{L}\p{N}_\s]', unicode: true),
      ' ',
    );

    text = text.replaceAll(RegExp(r'\s+'), ' ');
    return text.trim();
  }

  static const Set<String> _romanUrduWords = {
    'kya',
    'kia',
    'hai',
    'hain',
    'tha',
    'thi',
    'the',
    'ka',
    'ki',
    'ke',
    'ko',
    'mein',
    'main',
    'se',
    'aur',
    'ye',
    'yah',
    'kyun',
    'kiun',
    'kaise',
    'kese',
    'konsa',
    'konsi',
    'kon',
    'kab',
    'kahan',
    'nahi',
    'nahin',
    'acha',
    'achha',
    'batao',
    'samjhao',
    'hota',
    'hoti',
    'hote',
    'karna',
    'karta',
    'karti',
    'sakta',
    'sakti',
    'liye',
    'mera',
    'meri',
    'mujhe',
    'hum',
    'agar',
    'toh',
    'tou',
    'chahiye',
    'hoga',
    'hogaya',
    'aap',
    'apka',
    'apni',
    'karo',
    'kar',
    'batayein',
    'btao',
    'ghalti',
    'galti',
    'kyunke',
    'jab',
    'wala',
    'wali',
    'walay',
  };

  static String detectLanguage(String input) {
    final text = normalizeText(input);

    if (RegExp(r'[\u0600-\u06FF]').hasMatch(text)) {
      return 'urdu';
    }

    final tokens = text.split(RegExp(r'\s+'));

    final romanMatches = tokens
        .where((word) => _romanUrduWords.contains(word))
        .length;

    if (romanMatches >= 1) {
      return 'roman_urdu';
    }

    return 'english';
  }

  String detectResponseLanguage(String input) {
    final text = normalizeText(input);

    // Explicit language requests take priority.
    if (RegExp(
      r'\b(simple english|english mein|angrezi mein)\b',
    ).hasMatch(text) ||
        text.contains('Ã˜Â§Ã™â€ ÃšÂ¯Ã˜Â±Ã›Å’Ã˜Â²Ã›Å’ Ã™â€¦Ã›Å’ÃšÂº') ||
        text.contains('Ã˜Â³Ã˜Â§Ã˜Â¯Ã›Â Ã˜Â§Ã™â€ ÃšÂ¯Ã˜Â±Ã›Å’Ã˜Â²Ã›Å’')) {
      return 'english';
    }

    if (RegExp(
      r'\b(roman urdu|roman mein)\b',
    ).hasMatch(text) ||
        text.contains('Ã˜Â±Ã™Ë†Ã™â€¦Ã™â€  Ã˜Â§Ã˜Â±Ã˜Â¯Ã™Ë†')) {
      return 'roman_urdu';
    }

    if (RegExp(
      r'\b(urdu mein|urdu me)\b',
    ).hasMatch(text) ||
        text.contains('Ã˜Â§Ã˜Â±Ã˜Â¯Ã™Ë† Ã™â€¦Ã›Å’ÃšÂº') ||
        text.contains('Ã˜Â³Ã˜Â§Ã˜Â¯Ã›Â Ã˜Â§Ã˜Â±Ã˜Â¯Ã™Ë†')) {
      return 'urdu';
    }

    return detectLanguage(input);
  }

  String _localizedFallback(String language) {
    switch (language) {
      case 'urdu':
        return 'Ã™â€¦Ã˜Â¬ÃšÂ¾Ã›â€™ Ã˜Â§Ã˜Â³ Ã˜Â³Ã™Ë†Ã˜Â§Ã™â€ž ÃšÂ©Ã˜Â§ Ã™â€šÃ˜Â§Ã˜Â¨Ã™â€žÃ™Â Ã˜Â§Ã˜Â¹Ã˜ÂªÃ™â€¦Ã˜Â§Ã˜Â¯ Ã˜Â¬Ã™Ë†Ã˜Â§Ã˜Â¨ Ã™â€ Ã›ÂÃ›Å’ÃšÂº Ã™â€¦Ã™â€žÃ˜Â§Ã›â€ Ã˜Â¨Ã˜Â±Ã˜Â§Ã›ÂÃ™Â ÃšÂ©Ã˜Â±Ã™â€¦ Ã˜Â³Ã™Ë†Ã˜Â§Ã™â€ž ÃšÂ©Ã™Ë† Ã˜Â¯Ã™Ë†Ã˜Â³Ã˜Â±Ã›â€™ Ã˜Â§Ã™â€ Ã˜Â¯Ã˜Â§Ã˜Â² Ã™â€¦Ã›Å’ÃšÂº Ã™Â¾Ã™Ë†Ãšâ€ ÃšÂ¾Ã›Å’ÃšÂº Ã›Å’Ã˜Â§ Ã˜Â·Ã˜Â¨Ã›Å’ Ã™â€¦Ã˜Â¹Ã˜Â§Ã™â€¦Ã™â€žÃ›â€™ Ã™â€¦Ã›Å’ÃšÂº Ã™â€¦Ã˜Â³Ã˜ÂªÃ™â€ Ã˜Â¯ ÃšË†Ã˜Â§ÃšÂ©Ã™Â¹Ã˜Â± Ã˜Â³Ã›â€™ Ã™â€¦Ã˜Â´Ã™Ë†Ã˜Â±Ã›Â ÃšÂ©Ã˜Â±Ã›Å’ÃšÂºÃ›â€';

      case 'roman_urdu':
        return 'Mujhe is sawal ka bharosemand jawab nahi mila. Barah-e-karam sawal ko doosre andaaz mein poochain ya medical concern ke liye qualified doctor se mashwara karein.';

      default:
        return fallback;
    }
  }

  List<String> _wordTokens(String text) {
    return RegExp(
      r'[\p{L}\p{N}_]{2,}',
      unicode: true,
    ).allMatches(normalizeText(text))
        .map((m) => m.group(0)!)
        .toList();
  }

  List<String> _wordNgrams(String text) {
    final tokens = _wordTokens(text);
    final output = <String>[...tokens];

    for (var i = 0; i + 1 < tokens.length; i++) {
      output.add('${tokens[i]} ${tokens[i + 1]}');
    }

    return output;
  }

  List<String> _charNgrams(String text) {
    final chars = normalizeText(text).runes.toList();
    final output = <String>[];

    for (var n = 2; n <= 5; n++) {
      for (var i = 0; i + n <= chars.length; i++) {
        output.add(
          String.fromCharCodes(chars.sublist(i, i + n)),
        );
      }
    }

    return output;
  }

  Map<int, double> _tfidf(
      List<String> terms,
      Map<String, dynamic> vectorizer,
      ) {
    final vocabulary =
    Map<String, dynamic>.from(vectorizer['vocabulary']);

    final idf = List<double>.from(
      (vectorizer['idf'] as List)
          .map((e) => (e as num).toDouble()),
    );

    final counts = <int, int>{};

    for (final term in terms) {
      final index = vocabulary[term];

      if (index is int) {
        counts[index] = (counts[index] ?? 0) + 1;
      }
    }

    final vector = <int, double>{};
    var normSquared = 0.0;

    for (final entry in counts.entries) {
      final value =
          (1 + math.log(entry.value)) * idf[entry.key];

      vector[entry.key] = value;
      normSquared += value * value;
    }

    if (normSquared > 0) {
      final norm = math.sqrt(normSquared);

      for (final key in vector.keys.toList()) {
        vector[key] = vector[key]! / norm;
      }
    }

    return vector;
  }

  List<double> _matrixScores(
      Map<int, double> query,
      Map<String, dynamic> matrix,
      ) {
    final indptr = List<int>.from(matrix['indptr']);
    final indices = List<int>.from(matrix['indices']);

    final data = List<double>.from(
      (matrix['data'] as List)
          .map((e) => (e as num).toDouble()),
    );

    final scores = List<double>.filled(_examples.length, 0);

    for (var row = 0; row < scores.length; row++) {
      var score = 0.0;

      for (var i = indptr[row]; i < indptr[row + 1]; i++) {
        score += (query[indices[i]] ?? 0) * data[i];
      }

      scores[row] = score;
    }

    return scores;
  }

  List<double> _bm25Scores(String query) {
    final documents = _bm25['documents'] as List;
    final lengths = List<int>.from(_bm25['doc_lengths']);

    final df =
    Map<String, dynamic>.from(_bm25['document_frequency']);

    final n = (_bm25['total_documents'] as num).toDouble();
    final average =
    (_bm25['average_length'] as num).toDouble();
    final k1 = (_bm25['k1'] as num).toDouble();
    final b = (_bm25['b'] as num).toDouble();

    final scores = List<double>.filled(documents.length, 0);
    final words = normalizeText(query).split(' ');

    for (var i = 0; i < documents.length; i++) {
      final frequencies = <String, int>{};

      for (final word in List<String>.from(documents[i])) {
        frequencies[word] = (frequencies[word] ?? 0) + 1;
      }

      var score = 0.0;

      for (final word in words) {
        final tf = frequencies[word] ?? 0;
        if (tf == 0) continue;

        final documentFrequency =
            (df[word] as num?)?.toDouble() ?? 0;

        final idf = math.log(
          1 +
              (n - documentFrequency + 0.5) /
                  (documentFrequency + 0.5),
        );

        final denominator = tf +
            k1 *
                (1 - b +
                    b * lengths[i] / math.max(average, 1));

        score +=
            idf * (tf * (k1 + 1)) / denominator;
      }

      scores[i] = score;
    }

    final maximum =
    scores.fold<double>(0, (a, b) => math.max(a, b));

    if (maximum > 0) {
      for (var i = 0; i < scores.length; i++) {
        scores[i] /= maximum;
      }
    }

    return scores;
  }

  bool _matches(String text, String pattern) {
    try {
      return RegExp(pattern, unicode: true).hasMatch(text);
    } catch (_) {
      return false;
    }
  }

  String detectIntent(String input) {
    final text = normalizeText(input);

    if (RegExp(
      r'\b(why is|why does|what causes|reason for)\b',
    ).hasMatch(text)) {
      return 'problem_cause';
    }

    if (RegExp(
      r'\b(what is .+ used for|why do we use|purpose of|uses of)\b',
    ).hasMatch(text)) {
      return 'purpose';
    }

    if (RegExp(
      r'(ÃšÂ©Ã›Å’Ã™Ë†ÃšÂº.*Ã˜ÂºÃ™â€žÃ˜Â·Ã›Å’|Ã˜ÂºÃ™â€žÃ˜Â·Ã›Å’.*ÃšÂ©Ã›Å’Ã™Ë†ÃšÂº|ÃšÂ©Ã›Å’Ã™Ë†ÃšÂº Ã›ÂÃ™Ë† Ã˜Â³ÃšÂ©Ã˜ÂªÃ›Å’|ÃšÂ©Ã›Å’Ã™Ë†ÃšÂº Ã›ÂÃ™Ë†Ã˜ÂªÃ˜Â§ Ã›ÂÃ›â€™)',
    ).hasMatch(text)) {
      return 'problem_cause';
    }

    if (RegExp(
      r'(Ã˜Â§Ã˜Â±Ã˜Â¯Ã™Ë† Ã™â€¦Ã›Å’ÃšÂº|Ã˜Â§Ã™â€ ÃšÂ¯Ã˜Â±Ã›Å’Ã˜Â²Ã›Å’ Ã™â€¦Ã›Å’ÃšÂº|Ã˜Â³Ã˜Â§Ã˜Â¯Ã›Â Ã˜Â§Ã™â€ ÃšÂ¯Ã˜Â±Ã›Å’Ã˜Â²Ã›Å’|Ã˜Â³Ã˜Â§Ã˜Â¯Ã›Â Ã˜Â§Ã˜Â±Ã˜Â¯Ã™Ë†)',
    ).hasMatch(text)) {
      return 'language_preference';
    }

    final patterns =
    Map<String, dynamic>.from(_config['intent_patterns']);

    final found = <String>[];

    for (final entry in patterns.entries) {
      final expressions = List<String>.from(entry.value);

      if (expressions.any((pattern) => _matches(text, pattern))) {
        found.add(entry.key);
      }
    }

    if (found.contains('purpose') && found.contains('definition')) {
      found.remove('definition');
    }

    if (found.isEmpty) return 'unknown';
    if (found.length > 1) return 'mixed';

    return found.first;
  }

  bool _containsAlias(String text, String alias) {
    final normalizedText = normalizeText(text);
    final normalizedAlias = normalizeText(alias);

    if (normalizedText.isEmpty || normalizedAlias.isEmpty) {
      return false;
    }

    final paddedText = ' $normalizedText ';
    final paddedAlias = ' $normalizedAlias ';

    return paddedText.contains(paddedAlias);
  }

  Set<String> _concepts(String text) {
    final aliases =
    Map<String, dynamic>.from(_config['concept_aliases']);

    final result = <String>{};

    for (final entry in aliases.entries) {
      final terms = List<String>.from(entry.value);

      if (terms.any((alias) => _containsAlias(text, alias))) {
        result.add(entry.key);
      }
    }

    return result;
  }

  Set<String> _anchors(String text) {
    final stopwords =
    Set<String>.from(_config['anchor_stopwords']);

    return _wordTokens(text)
        .where((token) =>
    token.length > 1 && !stopwords.contains(token))
        .toSet();
  }

  Map<String, dynamic> _conceptAdjustment(
      String query,
      String question,
      String answer,
      ) {
    final queryConcepts = _concepts(query);
    final questionConcepts = _concepts(question);
    final answerConcepts = _concepts(answer);

    final allCandidateConcepts = {
      ...questionConcepts,
      ...answerConcepts,
    };

    final queryAnchors = _anchors(query);
    final questionAnchors = _anchors(question);

    var mismatch = false;
    var coverage = 0.0;

    if (queryConcepts.isNotEmpty) {
      final sharedQuestion =
      queryConcepts.intersection(questionConcepts);

      final sharedAll =
      queryConcepts.intersection(allCandidateConcepts);

      coverage = sharedAll.length / queryConcepts.length;

      if (queryConcepts.contains('reading_error')) {
        if (queryConcepts.contains('medical_report')) {
          mismatch = !allCandidateConcepts.contains('ocr');
        } else {
          mismatch = !allCandidateConcepts.contains('reading_error') &&
              !allCandidateConcepts.contains('ocr');
        }
      } else {
        mismatch = sharedQuestion.isEmpty || coverage < 0.75;
      }
    } else if (queryAnchors.isNotEmpty &&
        queryAnchors.intersection(questionAnchors).isEmpty) {
      mismatch = true;
    }

    final penalty = mismatch
        ? -(_config['concept_mismatch_penalty'] as num).toDouble()
        : 0.0;

    return {
      'adjustment': penalty,
      'mismatch': mismatch,
      'query_concepts': queryConcepts.toList()..sort(),
      'candidate_concepts': allCandidateConcepts.toList()..sort(),
      'coverage': double.parse(coverage.toStringAsFixed(4)),
    };
  }

  Map<String, dynamic> _intentAdjustment(
      String queryIntent,
      String candidateIntent,
      ) {
    const ignored = {'unknown', 'mixed', 'conversation'};

    final mismatch = !ignored.contains(queryIntent) &&
        !ignored.contains(candidateIntent) &&
        queryIntent != candidateIntent;

    final penalty = mismatch
        ? -(_config['intent_mismatch_penalty'] as num).toDouble()
        : 0.0;

    return {
      'adjustment': penalty,
      'mismatch': mismatch,
    };
  }

  MedVaultV55Result ask(String input) {
    final query = normalizeText(input);
    final responseLanguage = detectResponseLanguage(input);

    if (query.isEmpty) {
      return MedVaultV55Result(
        accepted: false,
        answer: _localizedFallback(responseLanguage),
        score: 0,
        margin: 0,
        results: const [],
      );
    }

    final word = _matrixScores(
      _tfidf(_wordNgrams(query), _wordVectorizer),
      _wordMatrix,
    );

    final char = _matrixScores(
      _tfidf(_charNgrams(query), _charVectorizer),
      _charMatrix,
    );

    final bm25 = _bm25Scores(query);

    final wordWeight =
    (_config['word_weight'] as num).toDouble();
    final charWeight =
    (_config['char_weight'] as num).toDouble();
    final bm25Weight =
    (_config['bm25_weight'] as num).toDouble();

    final queryIntent = detectIntent(query);
    final ranked = <Map<String, dynamic>>[];

    for (var i = 0; i < _examples.length; i++) {
      final example =
      Map<String, dynamic>.from(_examples[i]);

      final question = example['question'].toString();
      final answer = example['answer'].toString();

      final base = word[i] * wordWeight +
          char[i] * charWeight +
          bm25[i] * bm25Weight;

      final intent =
      _intentAdjustment(queryIntent, detectIntent(question));

      final concept =
      _conceptAdjustment(query, question, answer);

      ranked.add({
        'index': i,
        'question': question,
        'answer': answer,
        'score': base +
            (intent['adjustment'] as double) +
            (concept['adjustment'] as double),
        'word_score': word[i],
        'char_score': char[i],
        'bm25_score': bm25[i],
        'intent_mismatch': intent['mismatch'],
        'concept_mismatch': concept['mismatch'],
        'query_concepts': concept['query_concepts'],
        'candidate_concepts': concept['candidate_concepts'],
        'coverage': concept['coverage'],
      });
    }

    // Keep only answers written in the requested response language.
    final languageMatched = ranked.where((candidate) {
      final answer = candidate['answer'] as String;
      return detectLanguage(answer) == responseLanguage;
    }).toList();

    languageMatched.sort(
          (a, b) =>
          (b['score'] as double).compareTo(a['score'] as double),
    );

    if (languageMatched.isEmpty) {
      return MedVaultV55Result(
        accepted: false,
        answer: _localizedFallback(responseLanguage),
        score: 0,
        margin: 0,
        results: const [],
      );
    }

    ranked
      ..clear()
      ..addAll(languageMatched);

    final top = ranked.take(3).toList();
    final best = top.first;

    final second =
    top.length > 1 ? top[1]['score'] as double : 0.0;

    final bestScore = best['score'] as double;
    final margin = bestScore - second;

    final minimumScore =
    (_config['minimum_score'] as num).toDouble();

    final minimumMargin =
    (_config['minimum_margin'] as num).toDouble();

    final highScore =
    (_config['high_score_override'] as num).toDouble();

    final queryConcepts = _concepts(query);

    final querySubjects =
    queryConcepts.intersection({'medical_report', 'ocr'});

    var equivalentReadingErrorTie = false;

    if (top.length >= 2 &&
        queryConcepts.contains('reading_error') &&
        querySubjects.isNotEmpty) {
      final firstTwo = top.take(2).toList();

      equivalentReadingErrorTie = firstTwo.every((candidate) {
        final candidateQuestion =
        candidate['question'] as String;

        final candidateQuestionConcepts =
        _concepts(candidateQuestion);

        return candidateQuestionConcepts.contains('reading_error') &&
            candidateQuestionConcepts
                .intersection(querySubjects)
                .isNotEmpty &&
            (candidate['score'] as double) >= minimumScore &&
            candidate['intent_mismatch'] == false &&
            candidate['concept_mismatch'] == false;
      });
    }

    final accepted = bestScore >= minimumScore &&
        (margin >= minimumMargin ||
            bestScore >= highScore ||
            equivalentReadingErrorTie) &&
        best['intent_mismatch'] == false &&
        best['concept_mismatch'] == false;

    return MedVaultV55Result(
      accepted: accepted,
      answer: accepted
          ? best['answer'] as String
          : _localizedFallback(responseLanguage),
      score: bestScore,
      margin: margin,
      results: top,
    );
  }
}

// Background-isolate entry point. Only send and return isolate-safe data.
Map<String, dynamic> medVaultV55BackgroundAsk(
  Map<String, String> payload,
) {
  final decoded =
      jsonDecode(payload['modelJson']!) as Map<String, dynamic>;

  final engine = MedVaultV55Engine._(decoded);
  engine._validate();

  final result = engine.ask(payload['input']!);

  return {
    'accepted': result.accepted,
    'answer': result.answer,
    'score': result.score,
    'margin': result.margin,
  };
}
