import 'package:flutter_application_1/models/matched_result.dart';
import 'package:flutter_application_1/models/productmodels.dart';
import 'package:flutter_application_1/repository/products_repository.dart';
import 'package:flutter_application_1/utils/phonetic_engine.dart';
import 'package:flutter_application_1/utils/text_processor.dart';
import 'package:flutter_application_1/utils/whisper_output_normalizer.dart';

class ProductMatcher {
  // Singleton
  static final ProductMatcher instance = ProductMatcher._init();
  ProductMatcher._init();

  // Cache products to avoid DB hit every time
  List<Products> _cachedProducts = [];
  DateTime? _lastCacheTime;
  static const _cacheDuration = Duration(minutes: 5);

  // ── Confidence thresholds ──────────────────
  static const double _highThreshold = 0.80; // add instantly
  static const double _mediumThreshold = 0.60; // show options
  // below 0.60 = ask retry

  // ══════════════════════════════════════════
  // MAIN PUBLIC METHOD
  // Called after Whisper returns text
  // ══════════════════════════════════════════

  // Future<MatchResponse> matchFromSpeech(String whisperText) async {
  //   if (whisperText.trim().isEmpty) {
  //     return MatchResponse.empty();
  //   }

  //   print('ProductMatcher: input="$whisperText"');

  //   // Step 1: Extract product keyword + quantity
  //   final extraction = TextProcessor.extract(whisperText);
  //   print(
  //     'ProductMatcher: keyword="${extraction.productKeyword}" qty=${extraction.quantity}',
  //   );

  //   // Step 2: Load products (from cache or DB)
  //   final products = await _getProducts();
  //   if (products.isEmpty) {
  //     print('ProductMatcher: No products in DB!');
  //     return MatchResponse.noProducts();
  //   }

  //   // Step 3: Run matching on keyword
  //   final matches = _findMatches(extraction.productKeyword, products);

  //   if (matches.isEmpty) {
  //     print('ProductMatcher: No matches found');
  //     return MatchResponse(
  //       status: MatchStatus.noMatch,
  //       extraction: extraction,
  //       matches: [],
  //     );
  //   }

  //   // Step 4: Get best match
  //   final best = matches.first;
  //   print(
  //     'ProductMatcher: best="${best.product.itemName}" '
  //     'confidence=${(best.confidence * 100).toStringAsFixed(1)}% '
  //     'layer=${best.matchedLayer}',
  //   );

  //   // Step 5: Determine response based on confidence
  //   if (best.confidence >= _highThreshold) {
  //     return MatchResponse(
  //       status: MatchStatus.highConfidence,
  //       extraction: extraction,
  //       matches: [best],
  //     );
  //   } else if (best.confidence >= _mediumThreshold) {
  //     // Return top 3 for user to pick
  //     final topMatches = matches.take(3).toList();
  //     return MatchResponse(
  //       status: MatchStatus.lowConfidence,
  //       extraction: extraction,
  //       matches: topMatches,
  //     );
  //   } else {
  //     return MatchResponse(
  //       status: MatchStatus.noMatch,
  //       extraction: extraction,
  //       matches: matches.take(3).toList(),
  //     );
  //   }
  // }
  // In matchFromSpeech - add normalization step
  Future<MatchResponse> matchFromSpeech(String whisperText) async {
    if (whisperText.trim().isEmpty) return MatchResponse.empty();

    // Step 0: Normalize whisper output
    final normalized = WhisperOutputNormalizer.normalize(whisperText);
    final denormalized = WhisperOutputNormalizer.tryDenormalize(normalized);

    print('ProductMatcher: raw="$whisperText"');
    print('ProductMatcher: normalized="$normalized"');
    print('ProductMatcher: denormalized="$denormalized"');

    // Try matching with BOTH normalized and denormalized
    final extraction1 = TextProcessor.extract(normalized);
    final extraction2 = TextProcessor.extract(denormalized);

    final products = await _getProducts();
    if (products.isEmpty) return MatchResponse.noProducts();

    // Get matches for both versions
    final matches1 = _findMatches(extraction1.productKeyword, products);
    final matches2 = _findMatches(extraction2.productKeyword, products);

    // Use better result
    final allMatches = <MatchResult>[];
    allMatches.addAll(matches1);

    // Add matches2 if they have higher confidence
    for (final m2 in matches2) {
      final existing = allMatches.indexWhere(
        (m) => m.product.id == m2.product.id,
      );
      if (existing >= 0) {
        if (m2.confidence > allMatches[existing].confidence) {
          allMatches[existing] = m2;
        }
      } else {
        allMatches.add(m2);
      }
    }

    // Sort by confidence
    allMatches.sort((a, b) => b.confidence.compareTo(a.confidence));

    if (allMatches.isEmpty) {
      return MatchResponse(
        status: MatchStatus.noMatch,
        extraction: extraction1,
        matches: [],
      );
    }

    final best = allMatches.first;
    // Use extraction with better qty
    final bestExtraction = extraction1.quantity > 1 ? extraction1 : extraction2;

    print(
      'ProductMatcher: best="${best.product.itemName}" '
      '${(best.confidence * 100).toStringAsFixed(1)}%',
    );

    if (best.confidence >= _highThreshold) {
      return MatchResponse(
        status: MatchStatus.highConfidence,
        extraction: bestExtraction,
        matches: [best],
      );
    } else if (best.confidence >= _mediumThreshold) {
      return MatchResponse(
        status: MatchStatus.lowConfidence,
        extraction: bestExtraction,
        matches: allMatches.take(5).toList(),
      );
    } else {
      return MatchResponse(
        status: MatchStatus.noMatch,
        extraction: bestExtraction,
        matches: allMatches.take(5).toList(),
      );
    }
  }

  // ══════════════════════════════════════════
  // CORE MATCHING ENGINE
  // ══════════════════════════════════════════

  List<MatchResult> _findMatches(String keyword, List<Products> products) {
    if (keyword.trim().isEmpty) return [];

    final results = <MatchResult>[];

    for (final product in products) {
      final score = _scoreProduct(keyword, product);

      if (score.confidence > 0.40) {
        // minimum threshold to consider
        results.add(score);
      }
    }

    // Sort by confidence descending
    results.sort((a, b) => b.confidence.compareTo(a.confidence));

    // Log top 5
    for (int i = 0; i < results.length && i < 5; i++) {
      print(
        'ProductMatcher: #${i + 1} "${results[i].product.itemName}" '
        '→ ${(results[i].confidence * 100).toStringAsFixed(1)}% '
        '[${results[i].matchedLayer}]',
      );
    }

    return results;
  }

  // ── Score a single product against keyword ─
  MatchResult _scoreProduct(String keyword, Products product) {
    double bestScore = 0.0;
    String bestLayer = 'none';

    // ── Layer A: Exact match ─────────────────
    final exactScore = _layerExact(keyword, product.itemName);
    if (exactScore > bestScore) {
      bestScore = exactScore;
      bestLayer = 'exact';
    }

    // ── Layer B: Phonetic match ──────────────
    final phoneticScore = _layerPhonetic(keyword, product);
    if (phoneticScore > bestScore) {
      bestScore = phoneticScore;
      bestLayer = 'phonetic';
    }

    // ── Layer C: Smart comparison ────────────
    final smartScore = PhoneticEngine.compareSmart(keyword, product.itemName);
    if (smartScore > bestScore) {
      bestScore = smartScore;
      bestLayer = 'smart';
    }

    // ── Layer D: Token overlap ───────────────
    final tokenScore = _layerToken(keyword, product.itemName);
    if (tokenScore > bestScore) {
      bestScore = tokenScore;
      bestLayer = 'token';
    }

    return MatchResult(
      product: product,
      confidence: bestScore,
      matchedLayer: bestLayer,
      matchedTerm: keyword,
    );
  }

  // ══════════════════════════════════════════
  // MATCHING LAYERS
  // ══════════════════════════════════════════

  // ── Layer A: Exact string match ────────────
  double _layerExact(String input, String productName) {
    final a = input.toLowerCase().trim();
    final b = productName.toLowerCase().trim();

    if (a == b) return 1.0;

    // Check if product name contains input exactly
    if (b.contains(a) && a.length >= 3) return 0.92;
    if (a.contains(b) && b.length >= 3) return 0.90;

    return 0.0;
  }

  // ── Layer B: Phonetic key match ────────────
  double _layerPhonetic(String input, Products product) {
    // Convert input to phonetic key
    final inputKey = PhoneticEngine.generateKey(input);
    if (inputKey.isEmpty) return 0.0;

    double bestScore = 0.0;

    // Compare against stored English phonetic key
    if (product.phoneticEn != null && product.phoneticEn!.isNotEmpty) {
      final score = _phoneticKeyScore(inputKey, product.phoneticEn!);
      if (score > bestScore) bestScore = score;
    }

    // Compare against stored Tamil phonetic key
    if (product.phoneticTa != null && product.phoneticTa!.isNotEmpty) {
      final score = _phoneticKeyScore(inputKey, product.phoneticTa!);
      if (score > bestScore) bestScore = score;
    }

    // Also generate phonetic from product name directly and compare
    final productKeyEn = PhoneticEngine.generateKey(product.itemName);
    if (productKeyEn.isNotEmpty) {
      final score = _phoneticKeyScore(inputKey, productKeyEn);
      if (score > bestScore) bestScore = score;
    }

    return bestScore;
  }

  double _phoneticKeyScore(String key1, String key2) {
    if (key1 == key2) return 1.0;

    // Handle hyphenated keys "THUVRAI-PRUPPU"
    // Split and compare each part
    final parts1 = key1.split('-');
    final parts2 = key2.split('-');

    double bestPartScore = 0.0;

    // Full key comparison
    final fullScore = PhoneticEngine.comparePhonetic(key1, key2);
    if (fullScore > bestPartScore) bestPartScore = fullScore;

    // Part-by-part comparison
    // Input "THUVRAI" vs product "THUVRAI-PRUPPU"
    for (final p1 in parts1) {
      for (final p2 in parts2) {
        if (p1.isEmpty || p2.isEmpty) continue;
        if (p1 == p2) {
          // Exact part match - score based on coverage
          final coverage = p1.length / key2.replaceAll('-', '').length;
          final partScore = 0.7 + (coverage * 0.25);
          if (partScore > bestPartScore) bestPartScore = partScore;
        } else {
          final sim = PhoneticEngine.comparePhonetic(p1, p2);
          final adjusted = sim * 0.85; // slight penalty for partial
          if (adjusted > bestPartScore) bestPartScore = adjusted;
        }
      }
    }

    return bestPartScore.clamp(0.0, 1.0);
  }

  // ── Layer C: Token overlap ─────────────────
  double _layerToken(String input, String productName) {
    final inputWords =
        input
            .toLowerCase()
            .trim()
            .split(RegExp(r'\s+'))
            .where((w) => w.length >= 2)
            .toList();

    final productWords =
        productName
            .toLowerCase()
            .trim()
            .split(RegExp(r'\s+'))
            .where((w) => w.length >= 2)
            .toList();

    if (inputWords.isEmpty || productWords.isEmpty) return 0.0;

    int matchedInputWords = 0;

    for (final inputWord in inputWords) {
      double wordBestScore = 0.0;
      for (final productWord in productWords) {
        final sim = PhoneticEngine.compareSmart(inputWord, productWord);
        if (sim > wordBestScore) wordBestScore = sim;
      }
      if (wordBestScore >= 0.70) matchedInputWords++;
    }

    // Score = what fraction of input words found in product
    return matchedInputWords / inputWords.length;
  }

  // ══════════════════════════════════════════
  // PRODUCT CACHE
  // ══════════════════════════════════════════

  Future<List<Products>> _getProducts() async {
    final now = DateTime.now();

    // Return cache if fresh
    if (_cachedProducts.isNotEmpty &&
        _lastCacheTime != null &&
        now.difference(_lastCacheTime!) < _cacheDuration) {
      print('ProductMatcher: Using cached ${_cachedProducts.length} products');
      return _cachedProducts;
    }

    // Reload from DB
    print('ProductMatcher: Loading products from DB...');
    _cachedProducts = await ProductRepository.getAllForMatching();
    _lastCacheTime = now;
    print('ProductMatcher: Cached ${_cachedProducts.length} products');

    return _cachedProducts;
  }

  // Force refresh cache (call after adding new product)
  void invalidateCache() {
    _cachedProducts = [];
    _lastCacheTime = null;
    print('ProductMatcher: Cache invalidated');
  }
}

// ══════════════════════════════════════════
// RESPONSE MODELS
// ══════════════════════════════════════════

enum MatchStatus {
  highConfidence, // > 80% → add instantly
  lowConfidence, // 60-80% → show options
  noMatch, // < 60% → retry
  noProducts, // DB empty
  empty, // no speech input
}

class MatchResponse {
  final MatchStatus status;
  final SpeechExtraction? extraction;
  final List<MatchResult> matches;

  const MatchResponse({
    required this.status,
    required this.extraction,
    required this.matches,
  });

  // Convenience getters
  bool get isHighConfidence => status == MatchStatus.highConfidence;
  bool get isLowConfidence => status == MatchStatus.lowConfidence;
  bool get hasMatch => matches.isNotEmpty;

  MatchResult? get bestMatch => matches.isNotEmpty ? matches.first : null;

  factory MatchResponse.empty() => const MatchResponse(
    status: MatchStatus.empty,
    extraction: null,
    matches: [],
  );

  factory MatchResponse.noProducts() => const MatchResponse(
    status: MatchStatus.noProducts,
    extraction: null,
    matches: [],
  );
}
