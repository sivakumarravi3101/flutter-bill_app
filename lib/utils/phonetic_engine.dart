// ── Phonetic Engine ────────────────────────
// Converts Tamil and English text to
// sound-based codes for matching

class PhoneticEngine {
  // ══════════════════════════════════════════
  // TAMIL PHONETIC MAPS
  // ══════════════════════════════════════════

  // Tamil vowels → sound code
  static const Map<String, String> _tamilVowels = {
    'அ': 'A',
    'ஆ': 'A',
    'இ': 'I',
    'ஈ': 'I',
    'உ': 'U',
    'ஊ': 'U',
    'எ': 'E',
    'ஏ': 'E',
    'ஐ': 'AI',
    'ஒ': 'O',
    'ஓ': 'O',
    'ஔ': 'AU',
  };

  // Tamil vowel signs (உயிர்மெய்) → sound code
  static const Map<String, String> _tamilVowelSigns = {
    'ா': 'A',
    'ி': 'I',
    'ீ': 'I',
    'ு': 'U',
    'ூ': 'U',
    'ெ': 'E',
    'ே': 'E',
    'ை': 'AI',
    'ொ': 'O',
    'ோ': 'O',
    'ௌ': 'AU',
  };

  // Tamil consonants → sound code
  // Similar sounding consonants → SAME code
  static const Map<String, String> _tamilConsonants = {
    // K sounds
    'க': 'K', 'க்': 'K',
    // NG sound
    'ங': 'NG', 'ங்': 'NG',
    // S/CH sounds
    'ச': 'S', 'ச்': 'S',
    // NY sound
    'ஞ': 'N', 'ஞ்': 'N',
    // T sounds (retroflex - same as T)
    'ட': 'T', 'ட்': 'T',
    // N sounds (all map to N)
    'ண': 'N', 'ண்': 'N',
    'ன': 'N', 'ன்': 'N',
    'ந': 'N', 'ந்': 'N',
    // TH sound
    'த': 'TH', 'த்': 'TH',
    // P sound
    'ப': 'P', 'ப்': 'P',
    // M sound
    'ம': 'M', 'ம்': 'M',
    // Y sound
    'ய': 'Y', 'ய்': 'Y',
    // R sounds (both map to R)
    'ர': 'R', 'ர்': 'R',
    'ற': 'R', 'ற்': 'R',
    // L sounds (all map to L)
    'ல': 'L', 'ல்': 'L',
    'ள': 'L', 'ள்': 'L',
    'ழ': 'L', 'ழ்': 'L',
    // V sound
    'வ': 'V', 'வ்': 'V',
    // SH sound
    'ஷ': 'SH', 'ஷ்': 'SH',
    'ஸ': 'S', 'ஸ்': 'S',
    // H sound
    'ஹ': 'H', 'ஹ்': 'H',
    // J sound
    'ஜ': 'J', 'ஜ்': 'J',
  };

  // English consonants that sound similar → same code
  // This handles English product names

  // ══════════════════════════════════════════
  // PUBLIC METHODS
  // ══════════════════════════════════════════

  // ── Generate phonetic key from any text ───
  // Detects Tamil vs English automatically
  static String generateKey(String text) {
    if (text.trim().isEmpty) return '';

    final cleaned = text.trim().toLowerCase();

    // Check if text contains Tamil characters
    if (_containsTamil(cleaned)) {
      return _tamilToPhonetic(cleaned);
    } else {
      return _englishToPhonetic(cleaned);
    }
  }

  // ── Generate key for mixed text ───────────
  // "Colgate கோல்கேட்" → "KLKT-KLKT"
  static String generateMixedKey(String text) {
    if (text.trim().isEmpty) return '';

    // Split by spaces and process each word
    final words = text.trim().split(RegExp(r'\s+'));
    final codes = <String>[];

    for (final word in words) {
      if (word.isEmpty) continue;
      final code = generateKey(word);
      if (code.isNotEmpty) codes.add(code);
    }

    return codes.join('-');
  }

  // ── Compare two texts phonetically ────────
  // Returns similarity 0.0 to 1.0
  static double comparePhonetic(String text1, String text2) {
    final key1 = generateKey(text1);
    final key2 = generateKey(text2);

    if (key1.isEmpty || key2.isEmpty) return 0.0;
    if (key1 == key2) return 1.0;

    return _stringSimilarity(key1, key2);
  }

  // ══════════════════════════════════════════
  // TAMIL CONVERSION
  // ══════════════════════════════════════════

  static String _tamilToPhonetic(String text) {
    final buffer = StringBuffer();
    int i = 0;

    while (i < text.length) {
      final char = text[i];

      // Skip spaces and punctuation
      if (char == ' ' || char == ',' || char == '.' || char == '-') {
        if (buffer.isNotEmpty) buffer.write('-');
        i++;
        continue;
      }

      // Check 2-char sequences first (க் etc)
      if (i + 1 < text.length) {
        final twoChar = text[i] + text[i + 1];
        if (_tamilConsonants.containsKey(twoChar)) {
          buffer.write(_tamilConsonants[twoChar]);
          i += 2;
          continue;
        }
        // Check vowel signs
        if (_tamilVowelSigns.containsKey(text[i + 1])) {
          // Consonant + vowel sign
          if (_tamilConsonants.containsKey(char)) {
            buffer.write(_tamilConsonants[char]);
            buffer.write(_tamilVowelSigns[text[i + 1]]);
            i += 2;
            continue;
          }
        }
      }

      // Single Tamil vowel
      if (_tamilVowels.containsKey(char)) {
        buffer.write(_tamilVowels[char]);
        i++;
        continue;
      }

      // Single Tamil consonant
      if (_tamilConsonants.containsKey(char)) {
        buffer.write(_tamilConsonants[char]);
        i++;
        continue;
      }

      // Standalone vowel sign
      if (_tamilVowelSigns.containsKey(char)) {
        buffer.write(_tamilVowelSigns[char]);
        i++;
        continue;
      }

      // Unknown char - skip
      i++;
    }

    // Clean up: remove duplicate dashes, trailing dashes
    return buffer
        .toString()
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
  }

  // ══════════════════════════════════════════
  // ENGLISH CONVERSION
  // ══════════════════════════════════════════

  static const Map<String, String> _englishSoundMap = {
    // K sounds - IMPORTANT: hard 'g' and 'c' = K sound
    'c': 'K', 'k': 'K', 'q': 'K',
    // G sound - hard g = K, but keep as G for now
    'g': 'K', // "gate" → K sound not J
    // S sounds
    's': 'S', 'z': 'S',
    // F sounds
    'f': 'F',
    // N sounds
    'n': 'N',
    // R sounds
    'r': 'R',
    // T sounds
    't': 'T',
    // Others
    'b': 'B', 'd': 'D', 'h': 'H',
    'l': 'L', 'm': 'M', 'p': 'P',
    'v': 'V', 'w': 'V', // w sounds like v
    'x': 'KS', 'y': 'Y', 'j': 'J',
  };

  static String _englishToPhonetic(String text) {
    String cleaned =
        text.toLowerCase().replaceAll(RegExp(r'[^a-z\s]'), '').trim();

    // Handle special combos FIRST (order matters!)
    cleaned = cleaned
        .replaceAll('ph', 'F') // phone → fone
        .replaceAll('ck', 'K') // clock → klok
        .replaceAll('ch', 'S') // chair → sair
        .replaceAll('sh', 'SH') // shop → shop
        .replaceAll('th', 'T') // the → te
        .replaceAll('gh', '') // light → lit (silent)
        .replaceAll('kn', 'N') // knife → nife
        .replaceAll('wr', 'R') // write → rite
        .replaceAll('wh', 'V'); // what → vat

    final buffer = StringBuffer();

    for (int i = 0; i < cleaned.length; i++) {
      final char = cleaned[i];

      if (char == ' ') {
        if (buffer.isNotEmpty) buffer.write('-');
        continue;
      }

      // Remove trailing silent 'e' ("gate" → "gat")
      if (char == 'e' && i == cleaned.length - 1) continue;

      // Vowels - keep them
      if ('aeiou'.contains(char)) {
        buffer.write(char.toUpperCase());
        continue;
      }

      // Consonants - map to sound
      final code = _englishSoundMap[char] ?? char.toUpperCase();
      buffer.write(code);
    }

    return buffer
        .toString()
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
  } // ══════════════════════════════════════════
  // HELPER METHODS
  // ══════════════════════════════════════════

  // Check if text contains Tamil unicode chars
  static bool _containsTamil(String text) {
    // Tamil unicode range: U+0B80 to U+0BFF
    for (final char in text.runes) {
      if (char >= 0x0B80 && char <= 0x0BFF) return true;
    }
    return false;
  }

  // String similarity using Levenshtein
  static double _stringSimilarity(String s1, String s2) {
    if (s1 == s2) return 1.0;
    if (s1.isEmpty || s2.isEmpty) return 0.0;

    final distance = _levenshtein(s1, s2);
    final maxLen = s1.length > s2.length ? s1.length : s2.length;
    return 1.0 - (distance / maxLen);
  }

  // Levenshtein distance calculation
  static int _levenshtein(String s1, String s2) {
    final m = s1.length;
    final n = s2.length;

    // Use single array instead of matrix (memory efficient)
    List<int> prev = List.generate(n + 1, (i) => i);
    List<int> curr = List.filled(n + 1, 0);

    for (int i = 1; i <= m; i++) {
      curr[0] = i;
      for (int j = 1; j <= n; j++) {
        if (s1[i - 1] == s2[j - 1]) {
          curr[j] = prev[j - 1];
        } else {
          curr[j] =
              1 +
              [
                prev[j],
                curr[j - 1],
                prev[j - 1],
              ].reduce((a, b) => a < b ? a : b);
        }
      }
      final temp = prev;
      prev = curr;
      curr = temp;
    }

    return prev[n];
  }

  // ── Compare with token awareness ──────────
  // Handles partial matches like "துவரை" vs "துவரை பருப்பு"
  static double compareSmart(String input, String productName) {
    // Run both comparisons
    final phoneticScore = comparePhonetic(input, productName);
    final tokenScore = _tokenSimilarity(input, productName);
    final containsScore = _containsSimilarity(input, productName);

    // Return best score
    final scores = [phoneticScore, tokenScore, containsScore];
    return scores.reduce((a, b) => a > b ? a : b);
  }

  // Token overlap similarity
  static double _tokenSimilarity(String input, String target) {
    final inputTokens =
        input
            .toLowerCase()
            .trim()
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .toSet();

    final targetTokens =
        target
            .toLowerCase()
            .trim()
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .toSet();

    if (inputTokens.isEmpty || targetTokens.isEmpty) return 0.0;

    // ── Fix: Score based on BEST matching token pair ──
    // Not penalized by extra words in product name
    double bestScore = 0.0;

    for (final inputToken in inputTokens) {
      for (final targetToken in targetTokens) {
        final sim = comparePhonetic(inputToken, targetToken);
        if (sim > bestScore) bestScore = sim;
      }
    }

    // If input has multiple tokens, check how many matched
    if (inputTokens.length > 1) {
      int matchCount = 0;
      for (final inputToken in inputTokens) {
        double tokenBest = 0.0;
        for (final targetToken in targetTokens) {
          final sim = comparePhonetic(inputToken, targetToken);
          if (sim > tokenBest) tokenBest = sim;
        }
        if (tokenBest >= 0.7) matchCount++;
      }
      // All input tokens matched = high score
      return matchCount / inputTokens.length;
    }

    return bestScore;
  }

  // Contains similarity - if input is subset of product name
  static double _containsSimilarity(String input, String target) {
    final i = input.toLowerCase().trim();
    final t = target.toLowerCase().trim();

    if (t.contains(i)) return 0.9; // exact substring
    if (i.contains(t)) return 0.85; // product name inside input

    // Phonetic contains check
    final inputKey = generateKey(i);
    final targetKey = generateKey(t);

    if (targetKey.contains(inputKey) && inputKey.length > 2) return 0.8;
    if (inputKey.contains(targetKey) && targetKey.length > 2) return 0.75;

    return 0.0;
  }

  // In PhoneticEngine - detect script type
  static bool isEnglish(String text) {
    final englishChars = text.replaceAll(RegExp(r'[^a-zA-Z]'), '').length;
    return englishChars > text.length * 0.5;
  }

  static bool isTamil(String text) {
    int tamilCount = 0;
    for (final char in text.runes) {
      if (char >= 0x0B80 && char <= 0x0BFF) tamilCount++;
    }
    return tamilCount > text.length * 0.3;
  }

  // ── Quick test method ──────────────────────
  static void runTest() {
    final tests = [
      ('கோல்கேட்', 'கால்கேட்'),
      ('Colgate', 'கோல்கேட்'),
      ('துவரை பருப்பு', 'துவரை'),
      ('அரிசி', 'arisi'),
      ('Lux', 'லக்ஸ்'),
    ];

    print('=== Phonetic Engine Test ===');
    for (final test in tests) {
      final key1 = generateKey(test.$1);
      final key2 = generateKey(test.$2);
      final sim = comparePhonetic(test.$1, test.$2);
      print('${test.$1} → $key1');
      print('${test.$2} → $key2');
      print('Similarity: ${(sim * 100).toStringAsFixed(1)}%');
      print('---');
    }
  }
}
