import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class CustomWhisperService {
  static final CustomWhisperService _instance =
      CustomWhisperService._internal();
  factory CustomWhisperService() => _instance;
  CustomWhisperService._internal();
  static const _channel = MethodChannel('com.example.whisper/native');

  bool _isInitialized = false;
  String _currentModel = 'ggml-base.bin';

  // ── Public Getters ─────────────────────────
  bool get isInitialized => _isInitialized;
  String get currentModel => _currentModel;

  // ── Available Models ───────────────────────
  static const Map<String, String> availableModels = {
    'Tiny (Fast)': 'ggml-tiny.bin',
    'Base (Balanced)': 'ggml-base.bin',
  };

  // ── Initialize Model ──────────────────────
  Future<void> initModel({String? modelFileName}) async {
    // If changing model, free old one first
    if (modelFileName != null && modelFileName != _currentModel) {
      await dispose();
      _currentModel = modelFileName;
    }

    if (_isInitialized) return;

    try {
      final modelPath = await _copyModelToLocal(_currentModel);
      print('WhisperService: init with $modelPath');

      final ptr = await _channel.invokeMethod<int>('initModel', {
        'modelPath': modelPath,
      });

      if (ptr == null || ptr == 0) {
        throw Exception('Init returned invalid context: $ptr');
      }

      _isInitialized = true;
      print('WhisperService: ✅ Ready (ptr=$ptr, model=$_currentModel)');
    } on PlatformException catch (e) {
      print('WhisperService: ❌ ${e.code}: ${e.message}');
      rethrow;
    }
  }

  // ── Switch Model ───────────────────────────
  Future<void> switchModel(String modelFileName) async {
    if (modelFileName == _currentModel && _isInitialized) return;

    await dispose();
    _currentModel = modelFileName;
    await initModel();
  }

  // ── Transcribe Audio File ──────────────────
  // Future<String> transcribeAudioFile(String audioFilePath) async {
  //   if (!_isInitialized) await initModel();

  //   final samples = await _loadWavAsFloat32(audioFilePath);
  //   if (samples.isEmpty) throw Exception('No audio samples loaded');

  //   print(
  //     'WhisperService: ${samples.length} samples, ${_optimalThreads()} threads',
  //   );

  //   try {
  //     final result = await _channel.invokeMethod<String>('transcribe', {
  //       'audioData': samples,
  //       'numThreads': _optimalThreads(),
  //       'language': 'ta',
  //       'translate': false,
  //     });

  //     final text = result?.trim() ?? '';
  //     print('WhisperService: "$text"');
  //     return text;
  //   } on PlatformException catch (e) {
  //     print('WhisperService: Transcribe error: ${e.code} - ${e.message}');
  //     rethrow;
  //   }
  // }
  // ── Transcription Modes ────────────────────

  Future<String> transcribeAudioFile(
    String audioFilePath, {
    String language = 'ta',
    bool translate = false,
    TranscribeMode mode = TranscribeMode.productName,
  }) async {
    if (!_isInitialized) await initModel();

    final samples = await _loadWavAsFloat32(audioFilePath);
    if (samples.isEmpty) throw Exception('No audio samples loaded');

    // ── Set params based on mode ───────────────
    final int audioCtx;
    final int maxTokens;

    switch (mode) {
      case TranscribeMode.productName:
        audioCtx = 512; // ~5 seconds - fast!
        maxTokens = 32; // short product names
        break;
      case TranscribeMode.fullSentence:
        audioCtx = 1500; // full 30 seconds
        maxTokens = 0; // unlimited tokens
        break;
    }

    print('WhisperService: mode=$mode audioCtx=$audioCtx maxTokens=$maxTokens');

    try {
      final result = await _channel.invokeMethod<String>('transcribe', {
        'audioData': samples,
        'numThreads': _optimalThreads(),
        'language': language,
        'translate': translate,
        'audioCtx': audioCtx,
        'maxTokens': maxTokens,
      });

      final text = result?.trim() ?? '';
      print('WhisperService: "$text"');
      return text;
    } on PlatformException catch (e) {
      print('WhisperService: Error: ${e.code} - ${e.message}');
      rethrow;
    }
  }

  // ── Copy Model Asset to Local Storage ──────
  Future<String> _copyModelToLocal(String fileName) async {
    final docDir = await getApplicationDocumentsDirectory();
    final localPath = '${docDir.path}/$fileName';
    final file = File(localPath);

    if (!await file.exists()) {
      print('WhisperService: Copying $fileName from assets...');
      final data = await rootBundle.load('assets/models/$fileName');
      await file.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      print('WhisperService: Copied to $localPath');
    }

    return localPath;
  }

  // ── Thread Count ───────────────────────────
  int _optimalThreads() => 6;

  // ── Load WAV File as Float32 PCM ───────────
  Future<Float32List> _loadWavAsFloat32(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('Audio file not found: $filePath');
    }

    final bytes = await file.readAsBytes();
    if (bytes.length < 44) {
      throw Exception('File too small: ${bytes.length} bytes');
    }

    // Validate WAV header "RIFF"
    if (bytes[0] != 0x52 ||
        bytes[1] != 0x49 ||
        bytes[2] != 0x46 ||
        bytes[3] != 0x46) {
      throw Exception('Not a WAV file');
    }

    return _parseWav(bytes);
  }

  // ── Parse WAV to Float32 ───────────────────
  Float32List _parseWav(Uint8List bytes) {
    final channels = bytes[22] | (bytes[23] << 8);
    final sampleRate =
        bytes[24] | (bytes[25] << 8) | (bytes[26] << 16) | (bytes[27] << 24);
    final bits = bytes[34] | (bytes[35] << 8);

    print('WAV: ${channels}ch, ${sampleRate}Hz, ${bits}bit');

    if (sampleRate != 16000) {
      print('⚠️ Whisper needs 16kHz, got ${sampleRate}Hz');
    }

    // Find "data" chunk
    int dataStart = 44;
    for (int i = 12; i < bytes.length - 8; i++) {
      if (bytes[i] == 0x64 &&
          bytes[i + 1] == 0x61 &&
          bytes[i + 2] == 0x74 &&
          bytes[i + 3] == 0x61) {
        dataStart = i + 8;
        break;
      }
    }

    final pcm = bytes.sublist(dataStart);

    switch (bits) {
      case 16:
        return _pcm16ToFloat(pcm, channels);
      case 32:
        return Float32List.fromList(pcm.buffer.asFloat32List().toList());
      case 8:
        return _pcm8ToFloat(pcm, channels);
      default:
        throw Exception('Unsupported bit depth: $bits');
    }
  }

  // ── PCM 16-bit to Float32 ─────────────────
  Float32List _pcm16ToFloat(Uint8List pcm, int channels) {
    final int16 = pcm.buffer.asInt16List();
    final mono = (int16.length / channels).floor();
    final out = Float32List(mono);

    for (int i = 0; i < mono; i++) {
      if (channels == 1) {
        out[i] = int16[i] / 32768.0;
      } else {
        double sum = 0;
        for (int c = 0; c < channels; c++) {
          sum += int16[i * channels + c];
        }
        out[i] = (sum / channels) / 32768.0;
      }
    }
    return out;
  }

  // ── PCM 8-bit to Float32 ──────────────────
  Float32List _pcm8ToFloat(Uint8List pcm, int channels) {
    final mono = (pcm.length / channels).floor();
    final out = Float32List(mono);

    for (int i = 0; i < mono; i++) {
      if (channels == 1) {
        out[i] = (pcm[i] - 128) / 128.0;
      } else {
        double sum = 0;
        for (int c = 0; c < channels; c++) {
          sum += (pcm[i * channels + c] - 128);
        }
        out[i] = (sum / channels) / 128.0;
      }
    }
    return out;
  }

  // ── Cleanup ────────────────────────────────
  Future<void> dispose() async {
    if (_isInitialized) {
      try {
        await _channel.invokeMethod('freeModel');
        _isInitialized = false;
        print('WhisperService: Freed ✅');
      } on PlatformException catch (e) {
        print('WhisperService: dispose error: ${e.message}');
      }
    }
  }
}

enum TranscribeMode {
  productName, // Fast: 5 sec audio, 32 tokens  → for billing
  fullSentence, // Full: 30 sec audio, 0 tokens  → for long audio
}
