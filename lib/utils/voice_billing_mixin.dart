import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/repository/whisper_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:flutter_application_1/models/productmodels.dart';

import 'package:flutter_application_1/repository/product_matcher.dart';

mixin VoiceBillingMixin<T extends StatefulWidget> on State<T> {
  // ── Voice instances ────────────────────────
  final CustomWhisperService whisperService = CustomWhisperService();
  final AudioRecorder voiceRecorder = AudioRecorder();

  // ── Voice state ────────────────────────────
  bool isVoiceReady = false;
  bool isRecording = false;
  bool isSwitchingModel = false;
  bool isProcessingVoice = false;
  String voiceStatus = '';
  String processingTime = '';
  DateTime? processingStartTime;

  // ── Settings ───────────────────────────────
  String selectedModel = 'ggml-base.bin';
  String selectedLanguage = 'ta';
  TranscribeMode selectedMode = TranscribeMode.productName;

  // ── Available options ──────────────────────
  static const Map<String, String> availableModels = {
    'Tiny (Fast, Less Accurate)': 'ggml-tiny.bin',
    'Base (Balanced)': 'ggml-base.bin',
    'Small (Medium-Balanced)': 'ggml-small.bin',
  };

  static const Map<String, String> availableLanguages = {
    'Tamil தமிழ்': 'ta',
    'English': 'en',
    'Hindi हिन्दी': 'hi',
    'Telugu తెలుగు': 'te',
    'Kannada ಕನ್ನಡ': 'kn',
    'Malayalam മലയാളം': 'ml',
    'Auto Detect': 'auto',
  };

  static const Map<String, TranscribeMode> availableModes = {
    '⚡ Product Name (Fast)': TranscribeMode.productName,
    '📝 Full Sentence (Slow)': TranscribeMode.fullSentence,
  };

  static const int maxRecordSeconds = 5;

  // ══════════════════════════════════════════
  // ENGINE SETUP
  // ══════════════════════════════════════════

  Future<void> initVoiceEngine() async {
    try {
      await whisperService.initModel(modelFileName: selectedModel);
      ProductMatcher.instance.invalidateCache();
      if (mounted) {
        setState(() {
          isVoiceReady = true;
          voiceStatus = '';
        });
      }
      print('VoiceMixin: Engine ready ✅');
    } catch (e) {
      print('VoiceMixin: Engine failed: $e');
      if (mounted) setState(() => isVoiceReady = false);
    }
  }

  // ══════════════════════════════════════════
  // MODEL SWITCHING
  // ══════════════════════════════════════════

  Future<void> switchVoiceModel(String modelFile) async {
    if (modelFile == selectedModel && isVoiceReady) return;
    if (isRecording || isSwitchingModel) return;

    setState(() {
      selectedModel = modelFile;
      isSwitchingModel = true;
      isVoiceReady = false;
      voiceStatus = 'Switching model...';
    });

    try {
      await whisperService.switchModel(modelFile);
      setState(() {
        isVoiceReady = true;
        isSwitchingModel = false;
        voiceStatus = '';
      });
    } catch (e) {
      setState(() {
        isSwitchingModel = false;
        voiceStatus = 'Switch failed: $e';
      });
    }
  }

  // ══════════════════════════════════════════
  // RECORDING
  // ══════════════════════════════════════════

  Future<bool> requestMicPermission() async {
    final status = await Permission.microphone.request();
    if (status.isPermanentlyDenied) await openAppSettings();
    return status.isGranted;
  }

  Future<void> startVoiceRecording() async {
    if (!isVoiceReady || isRecording || isSwitchingModel) return;

    final hasPermission = await requestMicPermission();
    if (!hasPermission) {
      showVoiceSnackBar('Microphone permission denied', Colors.red);
      return;
    }

    try {
      final docDir = await getApplicationDocumentsDirectory();
      final path =
          '${docDir.path}/rec_${DateTime.now().millisecondsSinceEpoch}.wav';

      await voiceRecorder.start(
        RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
          echoCancel: true,
          noiseSuppress: true,
          autoGain: true,
        ),
        path: path,
      );

      setState(() {
        isRecording = true;
        voiceStatus = '🎤 Listening...';
        processingTime = '';
      });

      // Auto stop for product name mode
      if (selectedMode == TranscribeMode.productName) {
        Future.delayed(const Duration(seconds: maxRecordSeconds), () {
          if (isRecording && mounted) stopAndTranscribe();
        });
      }
    } catch (e) {
      setState(() {
        isRecording = false;
        voiceStatus = '';
      });
      showVoiceSnackBar('Recording failed: $e', Colors.red);
    }
  }

  Future<void> stopAndTranscribe() async {
    if (!isRecording) return;

    setState(() {
      isRecording = false;
      isProcessingVoice = true;
      voiceStatus = '⚡ Processing...';
    });

    processingStartTime = DateTime.now();

    try {
      final path = await voiceRecorder.stop();

      if (path == null || !File(path).existsSync()) {
        setState(() {
          isProcessingVoice = false;
          voiceStatus = '';
        });
        return;
      }

      final fileSize = File(path).lengthSync();
      if (fileSize < 1000) {
        setState(() {
          isProcessingVoice = false;
          voiceStatus = '';
        });
        showVoiceSnackBar('Too short. Hold and speak.', Colors.orange);
        try {
          File(path).deleteSync();
        } catch (_) {}
        return;
      }

      // Step 1: Whisper transcription
      final whisperText = await whisperService.transcribeAudioFile(
        path,
        language: selectedLanguage,
        mode: selectedMode,
      );

      print('VoiceMixin: Whisper = "$whisperText"');

      // Step 2: Product matching
      final response = await ProductMatcher.instance.matchFromSpeech(
        whisperText,
      );

      final elapsed = DateTime.now().difference(processingStartTime!);
      setState(() {
        isProcessingVoice = false;
        voiceStatus = '';
        processingTime =
            '${(elapsed.inMilliseconds / 1000).toStringAsFixed(1)}s';
      });

      print('VoiceMixin: ⚡ ${elapsed.inMilliseconds}ms');

      // Step 3: Handle result
      handleVoiceMatchResponse(response, whisperText);

      try {
        File(path).deleteSync();
      } catch (_) {}
    } catch (e) {
      print('VoiceMixin: Error: $e');
      setState(() {
        isProcessingVoice = false;
        voiceStatus = '';
        isRecording = false;
      });
      showVoiceSnackBar('Error: $e', Colors.red);
    }
  }

  // ══════════════════════════════════════════
  // MATCH HANDLING - Override in each page
  // ══════════════════════════════════════════

  // Each page implements this differently:
  // Speak page → show in text box
  // Bill page  → add to bill list
  void handleVoiceMatchResponse(MatchResponse response, String whisperText);

  // ══════════════════════════════════════════
  // SHARED UI WIDGETS
  // ══════════════════════════════════════════

  // ── Product picker bottom sheet ────────────
  void showVoiceProductPicker({
    required MatchResponse response,
    required Function(Products product, int quantity) onProductSelected,
  }) {
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isDismissible: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Title
              Row(
                children: [
                  const Icon(
                    Icons.help_outline,
                    color: Colors.orange,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Did you mean? '
                      '"${response.extraction?.productKeyword ?? ""}"',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Product options
              ...response.matches.map((match) {
                final color =
                    match.confidence >= 0.80
                        ? Colors.green
                        : match.confidence >= 0.60
                        ? Colors.orange
                        : Colors.red;

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    onTap: () {
                      Navigator.pop(ctx);
                      onProductSelected(
                        match.product,
                        response.extraction?.quantity ?? 1,
                      );
                    },
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    tileColor: Colors.grey.shade50,
                    leading: CircleAvatar(
                      backgroundColor: color.withOpacity(0.1),
                      child: Icon(
                        Icons.shopping_bag_outlined,
                        color: color,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      match.product.itemName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: Text(
                      '₹${match.product.price}',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${(match.confidence * 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                );
              }),

              const SizedBox(height: 8),

              // Retry / Cancel buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Cancel'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.grey,
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        startVoiceRecording();
                      },
                      icon: const Icon(Icons.mic, size: 18),
                      label: const Text('Retry'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  // ── Settings bottom sheet ──────────────────
  void showVoiceSettingsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  const Text(
                    'Settings',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),

                  // ── Model ──────────────────
                  const Text(
                    'Model',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildDropdownContainer(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedModel,
                        isExpanded: true,
                        items:
                            availableModels.entries.map((e) {
                              return DropdownMenuItem(
                                value: e.value,
                                child: Text(
                                  e.key,
                                  style: const TextStyle(fontSize: 14),
                                ),
                              );
                            }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setSheetState(() => selectedModel = val);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Language ───────────────
                  const Text(
                    'Language',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildDropdownContainer(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedLanguage,
                        isExpanded: true,
                        items:
                            availableLanguages.entries.map((e) {
                              return DropdownMenuItem(
                                value: e.value,
                                child: Text(
                                  e.key,
                                  style: const TextStyle(fontSize: 14),
                                ),
                              );
                            }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setSheetState(() => selectedLanguage = val);
                            setState(() => selectedLanguage = val);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Mode ───────────────────
                  const Text(
                    'Transcription Mode',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildDropdownContainer(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<TranscribeMode>(
                        value: selectedMode,
                        isExpanded: true,
                        items:
                            availableModes.entries.map((e) {
                              return DropdownMenuItem(
                                value: e.value,
                                child: Text(
                                  e.key,
                                  style: const TextStyle(fontSize: 14),
                                ),
                              );
                            }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setSheetState(() => selectedMode = val);
                            setState(() => selectedMode = val);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // ── Info ───────────────────
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 16,
                          color: Colors.blue.shade700,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            selectedMode == TranscribeMode.productName
                                ? 'Fast mode: ~5 sec max, ~2-3s processing'
                                : 'Full mode: up to 30 sec, slower processing',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Apply button ────────────
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        switchVoiceModel(selectedModel);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Apply Settings',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ── Mic button widget ──────────────────────
  Widget buildMicButton({double size = 72}) {
    final bool canRecord =
        isVoiceReady && !isSwitchingModel && !isProcessingVoice;

    return GestureDetector(
      onLongPressStart: canRecord ? (_) => startVoiceRecording() : null,
      onLongPressEnd: (_) => stopAndTranscribe(),
      onTap: () {
        if (!canRecord) return;
        if (!isRecording) {
          startVoiceRecording();
        } else {
          stopAndTranscribe();
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: isRecording ? size + 18 : size,
        height: isRecording ? size + 18 : size,
        decoration: BoxDecoration(
          color:
              !canRecord
                  ? Colors.grey
                  : isProcessingVoice
                  ? Colors.orange
                  : isRecording
                  ? Colors.red
                  : Colors.blue,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: (isRecording ? Colors.red : Colors.blue).withOpacity(
                canRecord ? 0.3 : 0.1,
              ),
              blurRadius: isRecording ? 20 : 8,
              spreadRadius: isRecording ? 4 : 0,
            ),
          ],
        ),
        child:
            isProcessingVoice
                ? const Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: Colors.white,
                    ),
                  ),
                )
                : Icon(
                  isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                  color: Colors.white,
                  size: isRecording ? size * 0.45 : size * 0.42,
                ),
      ),
    );
  }

  // ── Snackbar helper ────────────────────────
  void showVoiceSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(bottom: 80, left: 16, right: 16),
      ),
    );
  }

  // ── Dropdown container helper ──────────────
  Widget _buildDropdownContainer({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  // ── Dispose voice resources ────────────────
  void disposeVoice() {
    voiceRecorder.dispose();
    whisperService.dispose();
  }
}
