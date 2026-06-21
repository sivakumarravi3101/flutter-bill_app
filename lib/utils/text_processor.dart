import 'package:flutter_application_1/models/matched_result.dart';

class TextProcessor {
  // ══════════════════════════════════════════
  // QUANTITY WORD MAPS
  // ══════════════════════════════════════════

  static const Map<String, int> _tamilNumbers = {
    // Basic numbers
    'ஒன்று': 1, 'ஒரு': 1, 'ஒண்ணு': 1,
    'இரண்டு': 2, 'ரெண்டு': 2, 'இரட்டை': 2,
    'மூன்று': 3, 'மூணு': 3,
    'நான்கு': 4, 'நாலு': 4,
    'ஐந்து': 5, 'ஐஞ்சு': 5,
    'ஆறு': 6,
    'ஏழு': 7,
    'எட்டு': 8,
    'ஒன்பது': 9, 'ஒம்பது': 9,
    'பத்து': 10,
    'இருபது': 20,
    'முப்பது': 30,
    'நாற்பது': 40,
    'ஐம்பது': 50,
    'நூறு': 100,
    'இருநூறு': 200,
    'ஐநூறு': 500,
    'ஆயிரம்': 1000,
  };

  static const Map<String, int> _englishNumbers = {
    'one': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
    'dozen': 12,
    'twenty': 20,
    'fifty': 50,
    'hundred': 100,
  };

  // ══════════════════════════════════════════
  // UNIT WORD MAPS
  // ══════════════════════════════════════════

  static const Map<String, String> _unitMap = {
    // Weight - Tamil
    'கிராம்': 'g', 'கிரம்': 'g',
    'கிலோ': 'kg', 'கிலோகிராம்': 'kg',
    'கிலோகிரம்': 'kg',
    // Weight - English
    'gram': 'g', 'grams': 'g', 'g': 'g',
    'kg': 'kg', 'kilo': 'kg', 'kilogram': 'kg',
    'mg': 'mg',

    // Volume - Tamil
    'லிட்டர்': 'L', 'லிட்டல்': 'L',
    'மில்லி': 'ml', 'மிலி': 'ml',
    // Volume - English
    'litre': 'L', 'liter': 'L', 'l': 'L',
    'ml': 'ml', 'milliliter': 'ml',

    // Count - Tamil
    'பீஸ்': 'pc', 'நக்': 'pc',
    'பாக்கெட்': 'pkt', 'பாக்': 'pkt',
    'டஜன்': 'dz',
    // Count - English
    'piece': 'pc', 'pieces': 'pc', 'pc': 'pc',
    'packet': 'pkt', 'pack': 'pkt', 'pkt': 'pkt',
    'dozen': 'dz', 'box': 'box', 'bottle': 'btl',
    'btl': 'btl',
  };

  // ══════════════════════════════════════════
  // SIZE PATTERNS
  // ══════════════════════════════════════════

  static const Map<String, String> _sizePatterns = {
    // Size keywords in Tamil
    'சின்ன': 'small', 'சிறிய': 'small',
    'பெரிய': 'large', 'பெரிசு': 'large',
    'நடுத்தர': 'medium',
    // Size keywords in English
    'small': 'small', 'large': 'large',
    'medium': 'medium', 'big': 'large',
  };

  // ══════════════════════════════════════════
  // FILLER WORDS TO REMOVE
  // ══════════════════════════════════════════

  // Words that don't help identify product
  static const Set<String> _fillerWords = {
    // Tamil fillers
    'ஒரு', 'அந்த', 'இந்த', 'அது', 'இது',
    'கொஞ்சம்', 'கொஞ்ச', 'சற்று',
    'வேண்டும்', 'வேணும்', 'தாங்க',
    'தரும்', 'குடுங்க', 'போட்டு',
    // English fillers
    'the', 'a', 'an', 'some', 'give',
    'me', 'please', 'want', 'need',
  };

  // Add this method to TextProcessor class
  static String cleanWhisperOutput(String raw) {
    // Remove non-Tamil, non-English, non-numeric characters
    // Keep: Tamil unicode, English letters, numbers, spaces
    String cleaned = raw.replaceAll(
      RegExp(r'[^\u0B80-\u0BFF\u0020-\u007Eா-ௌ]'),
      ' ',
    );

    // Remove extra spaces
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();

    print('TextProcessor: cleaned "$raw" → "$cleaned"');
    return cleaned;
  }

  // Update extract() to clean first
  // static SpeechExtraction extract(String rawText) {
  //   // ← Clean whisper output first!
  //   final cleanedText = cleanWhisperOutput(rawText);
  //   final text = cleanedText.trim().toLowerCase();
  //   // ... rest of method uses cleanedText
  // }
  // ══════════════════════════════════════════
  // MAIN EXTRACTION METHOD
  // ══════════════════════════════════════════

  static SpeechExtraction extract(String rawText) {
    //   final cleanedText = cleanWhisperOutput(rawText);

    // // ── Handle digit quantities like "colgate 2" ──
    // // Pattern: word(s) followed by digit
    // final digitPattern = RegExp(r'^(.+?)\s+(\d+)\s*$');
    // final digitMatch = digitPattern.firstMatch(cleanedText.trim());

    // if (digitMatch != null) {
    //   final productPart = digitMatch.group(1)!.trim();
    //   final qtyPart = int.tryParse(digitMatch.group(2)!) ?? 1;

    //   print('TextProcessor: digit pattern found '
    //         'product="$productPart" qty=$qtyPart');

    //   // Further process product part for units
    //   final text = productPart.toLowerCase();
    //   final words = text.split(RegExp(r'[\s,،]+'));
    //   final productWords = <String>[];
    //   String? unit;

    //   for (final word in words) {
    //     final u = _unitMap[word];
    //     if (u != null) { unit = u; continue; }
    //     if (_fillerWords.contains(word)) continue;
    //     productWords.add(word);
    //   }

    //   return SpeechExtraction(
    //     productKeyword: productWords.join(' ').trim(),
    //     quantity: qtyPart,
    //     unit: unit,
    //     rawText: rawText,
    //   );
    // }
    final text = rawText.trim().toLowerCase();
    final words = text.split(RegExp(r'[\s,،]+'));

    int quantity = 1;
    String? unit;
    String? size;
    final productWords = <String>[];

    for (int i = 0; i < words.length; i++) {
      final word = words[i].trim();
      if (word.isEmpty) continue;

      // ── Check quantity ───────────────────
      final qty = _parseQuantity(word);
      if (qty != null) {
        quantity = qty;
        continue;
      }

      // ── Check unit ───────────────────────
      final u = _unitMap[word];
      if (u != null) {
        unit = u;
        continue;
      }

      // ── Check size ───────────────────────
      final s = _sizePatterns[word];
      if (s != null) {
        size = s;
        continue;
      }

      // ── Check filler word ────────────────
      if (_fillerWords.contains(word)) continue;

      // ── Check numeric with unit ──────────
      // "100g", "500ml", "1kg"
      final numericUnit = _parseNumericWithUnit(word);
      if (numericUnit != null) {
        size = numericUnit;
        continue;
      }

      // ── Must be product word ─────────────
      productWords.add(word);
    }

    final keyword = productWords.join(' ').trim();

    print('TextProcessor: raw="$rawText"');
    print(
      'TextProcessor: keyword="$keyword" qty=$quantity unit=$unit size=$size',
    );

    return SpeechExtraction(
      productKeyword: keyword.isNotEmpty ? keyword : rawText.trim(),
      quantity: quantity,
      unit: unit,
      rawText: rawText,
    );
  }

  // ══════════════════════════════════════════
  // HELPER METHODS
  // ══════════════════════════════════════════

  static int? _parseQuantity(String word) {
    // Direct Tamil number word
    if (_tamilNumbers.containsKey(word)) {
      return _tamilNumbers[word];
    }

    // Direct English number word
    if (_englishNumbers.containsKey(word)) {
      return _englishNumbers[word];
    }

    // Numeric string "2", "10" etc
    final num = int.tryParse(word);
    if (num != null && num > 0 && num < 10000) return num;

    return null;
  }

  static String? _parseNumericWithUnit(String word) {
    // Match patterns like "100g", "500ml", "1kg", "200gm"
    final pattern = RegExp(r'^(\d+\.?\d*)\s*(g|kg|ml|l|mg|gm|gms|ltr)$');
    final match = pattern.firstMatch(word.toLowerCase());

    if (match != null) {
      final value = match.group(1);
      final u = match.group(2);
      return '$value$u';
    }

    return null;
  }
}
