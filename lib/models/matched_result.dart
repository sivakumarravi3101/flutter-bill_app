import 'package:flutter_application_1/models/productmodels.dart';

// ── Match confidence levels ────────────────
enum MatchConfidence {
  high, // > 85% → add instantly
  medium, // 65-85% → show options
  low, // < 65% → ask retry
}

// ── Single match result ────────────────────
class MatchResult {
  final Products product;
  final double confidence; // 0.0 to 1.0
  final String matchedLayer; // which layer matched
  final String matchedTerm; // what term matched

  const MatchResult({
    required this.product,
    required this.confidence,
    required this.matchedLayer,
    required this.matchedTerm,
  });

  MatchConfidence get confidenceLevel {
    if (confidence >= 0.85) return MatchConfidence.high;
    if (confidence >= 0.65) return MatchConfidence.medium;
    return MatchConfidence.low;
  }

  @override
  String toString() {
    return 'MatchResult(${product.itemName}, '
        '${(confidence * 100).toStringAsFixed(1)}%, '
        'layer: $matchedLayer)';
  }
}

// ── Extracted speech info ──────────────────
class SpeechExtraction {
  final String productKeyword; // "கோல்கேட்"
  final int quantity; // 2
  final String? unit; // "kg", "litre", "piece"
  final String rawText; // original whisper output

  const SpeechExtraction({
    required this.productKeyword,
    required this.quantity,
    this.unit,
    required this.rawText,
  });

  @override
  String toString() {
    return 'SpeechExtraction('
        'keyword: $productKeyword, '
        'qty: $quantity, '
        'unit: $unit)';
  }
}
