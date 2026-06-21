class WhisperOutputNormalizer {
  // Tamil to English common product name mappings
  // These are words Whisper often returns for English products
  static const Map<String, String> _tamilTransliterations = {
    // Colgate variations Whisper returns
    'கொல்கேட்': 'colgate',
    'கொல்கேட': 'colgate',
    'கொள்ள': 'col', // partial
    'கோல்கேட்': 'colgate',
    'கால்கேட்': 'colgate',
    'கோல்கட்': 'colgate',

    // Lux variations
    'லக்ஸ்': 'lux',
    'லக்ஸ': 'lux',
    'லக்': 'lux',

    // Common English brands in Tamil script
    'பேப்சி': 'pepsi',
    'கோக்': 'coke',
    'கோக்கா': 'coca cola',
    'மேகி': 'maggi',
    'பார்லே': 'parle',
    'டேட்டா': 'tata',
    'அம்மா': 'amma',
    'சன்': 'sun',
    'கிரீம்': 'cream',
    'பவுடர்': 'powder',
    'சோப்': 'soap',
    'ஆயில்': 'oil',
    'மில்க்': 'milk',

    // Units that might appear
    'கிலோ': 'kilo',
    'கிராம்': 'gram',
    'லிட்டர்': 'litre',
    'பீஸ்': 'piece',
  };

  // Clean and normalize whisper output
  static String normalize(String whisperOutput) {
    if (whisperOutput.trim().isEmpty) return '';

    String result = whisperOutput.trim();

    // Step 1: Remove non-standard characters
    // Keep Tamil, English, numbers, spaces, common punctuation
    result = result.replaceAll(RegExp(r'[^\u0B80-\u0BFFa-zA-Z0-9\s\.,]'), ' ');

    // Step 2: Clean extra spaces
    result = result.replaceAll(RegExp(r'\s+'), ' ').trim();

    print('Normalizer: "$whisperOutput" → "$result"');
    return result;
  }

  // Try to find if whisper returned Tamil transliteration
  // of an English product name
  static String tryDenormalize(String text) {
    final lower = text.toLowerCase().trim();
    final words = lower.split(RegExp(r'\s+'));
    final resultWords = <String>[];

    for (final word in words) {
      // Check if this Tamil word is a known transliteration
      if (_tamilTransliterations.containsKey(word)) {
        resultWords.add(_tamilTransliterations[word]!);
        print('Normalizer: "$word" → "${_tamilTransliterations[word]}"');
      } else {
        resultWords.add(word);
      }
    }

    return resultWords.join(' ');
  }
}
