// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:flutter_application_1/models/productmodels.dart';
// import 'package:flutter_application_1/repository/product_matcher.dart';
// import 'package:flutter_application_1/repository/whisper_service.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:permission_handler/permission_handler.dart';
// import 'package:record/record.dart';
// import 'package:flutter_application_1/repository/custome_whisper_service.dart';

// class Speak extends StatefulWidget {
//   const Speak({super.key});

//   @override
//   State<Speak> createState() => _SpeakState();
// }

// class _SpeakState extends State<Speak> {
//   final CustomWhisperService _whisperService = CustomWhisperService();
//   final AudioRecorder _recorder = AudioRecorder();

//   // ── State ──────────────────────────────────
//   String _transcribedText = "Initializing engine...";
//   bool _isLoading = true;
//   bool _isEngineReady = false;
//   bool _isRecording = false;
//   bool _isSwitchingModel = false;
//   String _processingTime = "";
//   DateTime? _processingStartTime;

//   // ── Settings ───────────────────────────────
//   String _selectedModel = 'ggml-base.bin';
//   String _selectedLanguage = 'ta';
//   TranscribeMode _selectedMode = TranscribeMode.productName;

//   // ── Available Options ──────────────────────
//   static const Map<String, String> _models = {
//     'Tiny (Fast, Less Accurate)': 'ggml-tiny.bin',
//     'Base (Balanced)': 'ggml-base.bin',
//     'Small (Medium-Balanced)': 'ggml-small.bin',
//     // 'Large (Well-Balanced)': 'ggml-large-v3.bin',
//   };

//   static const Map<String, String> _languages = {
//     'Tamil தமிழ்': 'ta',
//     'English': 'en',
//     'Hindi हिन्दी': 'hi',
//     'Telugu తెలుగు': 'te',
//     'Kannada ಕನ್ನಡ': 'kn',
//     'Malayalam മലയാളം': 'ml',
//     'Auto Detect': 'auto',
//   };

//   static const Map<String, TranscribeMode> _modes = {
//     '⚡ Product Name (Fast)': TranscribeMode.productName,
//     '📝 Full Sentence (Slow)': TranscribeMode.fullSentence,
//   };

//   // ── Auto stop timer for product name mode ──
//   static const int _maxRecordSeconds = 5;

//   @override
//   void initState() {
//     super.initState();
//     _setupEngine();
//   }

//   // ══════════════════════════════════════════
//   // ENGINE SETUP
//   // ══════════════════════════════════════════

//   Future<void> _setupEngine() async {
//     setState(() {
//       _isLoading = true;
//       _transcribedText = "Loading model...";
//     });

//     try {
//       await _whisperService.initModel(modelFileName: _selectedModel);
//       setState(() {
//         _transcribedText = "Hold mic and say product name...";
//         _isLoading = false;
//         _isEngineReady = true;
//         _processingTime = "";
//       });
//     } catch (e) {
//       setState(() {
//         _transcribedText = "Engine Failed: $e";
//         _isLoading = false;
//         _isEngineReady = false;
//       });
//     }
//   }

//   // ══════════════════════════════════════════
//   // MODEL SWITCHING
//   // ══════════════════════════════════════════

//   Future<void> _onModelChanged(String modelFile) async {
//     if (modelFile == _selectedModel && _isEngineReady) return;
//     if (_isRecording || _isSwitchingModel) return;

//     setState(() {
//       _selectedModel = modelFile;
//       _isSwitchingModel = true;
//       _isEngineReady = false;
//       _transcribedText = "Switching model...";
//       _processingTime = "";
//     });

//     try {
//       await _whisperService.switchModel(modelFile);
//       setState(() {
//         _isEngineReady = true;
//         _isSwitchingModel = false;
//         _transcribedText = "Model loaded. Hold mic to speak...";
//       });
//     } catch (e) {
//       setState(() {
//         _isSwitchingModel = false;
//         _transcribedText = "Model switch failed: $e";
//       });
//     }
//   }

//   // ══════════════════════════════════════════
//   // RECORDING
//   // ══════════════════════════════════════════

//   Future<bool> _requestMicPermission() async {
//     final status = await Permission.microphone.request();
//     if (status.isGranted) return true;
//     if (status.isPermanentlyDenied) await openAppSettings();
//     setState(() {
//       _transcribedText = "Microphone permission denied";
//     });
//     return false;
//   }

//   Future<void> _startRecording() async {
//     if (!_isEngineReady || _isRecording || _isSwitchingModel) return;

//     final hasPermission = await _requestMicPermission();
//     if (!hasPermission) return;

//     try {
//       final docDir = await getApplicationDocumentsDirectory();
//       final path =
//           '${docDir.path}/rec_${DateTime.now().millisecondsSinceEpoch}.wav';

//       await _recorder.start(
//         RecordConfig(
//           encoder: AudioEncoder.wav,
//           sampleRate: 16000,
//           numChannels: 1,
//           echoCancel: true, // remove echo
//           noiseSuppress: true, // suppress background noise
//           autoGain: true,
//         ),
//         path: path,
//       );

//       setState(() {
//         _isRecording = true;
//         _transcribedText = "🎤 Listening...";
//         _processingTime = "";
//       });

//       // Auto stop for product name mode
//       if (_selectedMode == TranscribeMode.productName) {
//         Future.delayed(const Duration(seconds: _maxRecordSeconds), () {
//           if (_isRecording && mounted) {
//             _stopAndTranscribe();
//           }
//         });
//       }
//     } catch (e) {
//       setState(() {
//         _transcribedText = "Recording failed: $e";
//         _isRecording = false;
//       });
//     }
//   }

//   Future<void> _stopAndTranscribe() async {
//     if (!_isRecording) return;

//     setState(() {
//       _isRecording = false;
//       _isLoading = true;
//       _transcribedText = "⚡ Processing...";
//     });

//     _processingStartTime = DateTime.now();

//     try {
//       final path = await _recorder.stop();
//       if (path == null || !File(path).existsSync()) {
//         setState(() {
//           _transcribedText = "Recording not saved";
//           _isLoading = false;
//         });
//         return;
//       }

//       // Step 1: Whisper transcription
//       final whisperText = await _whisperService.transcribeAudioFile(
//         path,
//         language: _selectedLanguage,
//         mode: _selectedMode,
//       );

//       print('Whisper output: "$whisperText"');

//       // Step 2: Match to product
//       final response = await ProductMatcher.instance.matchFromSpeech(
//         whisperText,
//       );

//       final elapsed = DateTime.now().difference(_processingStartTime!);
//       print('⚡ Total: ${elapsed.inMilliseconds}ms');

//       setState(() {
//         _transcribedText = whisperText;
//         _isLoading = false;
//         _processingTime =
//             "${(elapsed.inMilliseconds / 1000).toStringAsFixed(1)}s";
//       });

//       // Step 3: Handle match result
//       _handleMatchResponse(response);

//       try {
//         File(path).deleteSync();
//       } catch (_) {}
//     } catch (e) {
//       setState(() {
//         _transcribedText = "Error: $e";
//         _isLoading = false;
//         _isRecording = false;
//       });
//     }
//   }

//   void _handleMatchResponse(MatchResponse response) {
//     switch (response.status) {
//       case MatchStatus.highConfidence:
//         // Add to bill instantly!
//         final match = response.bestMatch!;
//         _addToBill(
//           product: match.product,
//           quantity: response.extraction?.quantity ?? 1,
//           unit: response.extraction?.unit,
//         );
//         break;

//       case MatchStatus.lowConfidence:
//         // Show picker - user selects correct product
//         _showProductPicker(response);
//         break;

//       case MatchStatus.noMatch:
//         // Show retry message
//         setState(() {
//           _transcribedText =
//               "No match found for: ${response.extraction?.productKeyword ?? ''}\n"
//               "Try speaking more clearly";
//         });
//         break;

//       case MatchStatus.noProducts:
//         setState(() {
//           _transcribedText = "No products in database. Add products first!";
//         });
//         break;

//       case MatchStatus.empty:
//         setState(() {
//           _transcribedText = "No speech detected. Try again.";
//         });
//         break;
//     }
//   }

//   @override
//   void dispose() {
//     _recorder.dispose();
//     _whisperService.dispose();
//     super.dispose();
//   }

//   // ── Add to bill ────────────────────────────
//   void _addToBill({
//     required Products product,
//     required int quantity,
//     String? unit,
//   }) {
//     // TODO: We will connect this to billing screen later
//     // For now just show success message
//     setState(() {
//       _transcribedText =
//           "✅ Added: ${product.itemName}\n"
//           "Qty: $quantity ${unit ?? 'pc'}\n"
//           "Price: ₹${product.price} × $quantity = ₹${(product.price * quantity).toStringAsFixed(2)}";
//     });

//     print('Bill: ${product.itemName} × $quantity @ ₹${product.price}');
//   }

//   // ── Show product picker for low confidence ──
//   void _showProductPicker(MatchResponse response) {
//     if (!mounted) return;

//     showModalBottomSheet(
//       context: context,
//       isDismissible: true,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       builder: (ctx) {
//         return Padding(
//           padding: const EdgeInsets.all(20),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // ── Handle bar ──────────────────
//               Center(
//                 child: Container(
//                   width: 40,
//                   height: 4,
//                   margin: const EdgeInsets.only(bottom: 16),
//                   decoration: BoxDecoration(
//                     color: Colors.grey.shade300,
//                     borderRadius: BorderRadius.circular(2),
//                   ),
//                 ),
//               ),

//               // ── Title ───────────────────────
//               Row(
//                 children: [
//                   const Icon(
//                     Icons.help_outline,
//                     color: Colors.orange,
//                     size: 20,
//                   ),
//                   const SizedBox(width: 8),
//                   Expanded(
//                     child: Text(
//                       'Did you mean? '
//                       '"${response.extraction?.productKeyword ?? ""}"',
//                       style: const TextStyle(
//                         fontSize: 16,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 16),

//               // ── Product options ─────────────
//               ...response.matches.map((match) {
//                 final confidenceColor =
//                     match.confidence >= 0.80
//                         ? Colors.green
//                         : match.confidence >= 0.60
//                         ? Colors.orange
//                         : Colors.red;

//                 return Container(
//                   margin: const EdgeInsets.only(bottom: 8),
//                   child: ListTile(
//                     onTap: () {
//                       Navigator.pop(ctx);
//                       _addToBill(
//                         product: match.product,
//                         quantity: response.extraction?.quantity ?? 1,
//                         unit: response.extraction?.unit,
//                       );
//                     },
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(12),
//                       side: BorderSide(color: Colors.grey.shade200),
//                     ),
//                     tileColor: Colors.grey.shade50,
//                     leading: CircleAvatar(
//                       backgroundColor: confidenceColor.withOpacity(0.1),
//                       child: Icon(
//                         Icons.shopping_bag_outlined,
//                         color: confidenceColor,
//                         size: 20,
//                       ),
//                     ),
//                     title: Text(
//                       match.product.itemName,
//                       style: const TextStyle(
//                         fontWeight: FontWeight.w600,
//                         fontSize: 15,
//                       ),
//                     ),
//                     subtitle: Text(
//                       '₹${match.product.price}',
//                       style: TextStyle(
//                         color: Colors.grey.shade600,
//                         fontSize: 13,
//                       ),
//                     ),
//                     trailing: Container(
//                       padding: const EdgeInsets.symmetric(
//                         horizontal: 8,
//                         vertical: 4,
//                       ),
//                       decoration: BoxDecoration(
//                         color: confidenceColor.withOpacity(0.1),
//                         borderRadius: BorderRadius.circular(8),
//                       ),
//                       child: Text(
//                         '${(match.confidence * 100).toStringAsFixed(0)}%',
//                         style: TextStyle(
//                           color: confidenceColor,
//                           fontWeight: FontWeight.bold,
//                           fontSize: 13,
//                         ),
//                       ),
//                     ),
//                   ),
//                 );
//               }),

//               const SizedBox(height: 8),

//               // ── Retry and Cancel buttons ────
//               Row(
//                 children: [
//                   Expanded(
//                     child: OutlinedButton.icon(
//                       onPressed: () => Navigator.pop(ctx),
//                       icon: const Icon(Icons.close, size: 18),
//                       label: const Text('Cancel'),
//                       style: OutlinedButton.styleFrom(
//                         foregroundColor: Colors.grey,
//                         side: BorderSide(color: Colors.grey.shade300),
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(10),
//                         ),
//                       ),
//                     ),
//                   ),
//                   const SizedBox(width: 12),
//                   Expanded(
//                     child: ElevatedButton.icon(
//                       onPressed: () {
//                         Navigator.pop(ctx);
//                         // Trigger recording again
//                         _startRecording();
//                       },
//                       icon: const Icon(Icons.mic, size: 18),
//                       label: const Text('Retry'),
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: Colors.blue,
//                         foregroundColor: Colors.white,
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(10),
//                         ),
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 8),
//             ],
//           ),
//         );
//       },
//     );
//   }
//   // ══════════════════════════════════════════
//   // UI BUILD
//   // ══════════════════════════════════════════

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Voice Billing"),
//         backgroundColor: Colors.blue,
//         foregroundColor: Colors.white,
//         actions: [
//           // Settings gear icon
//           IconButton(
//             icon: const Icon(Icons.settings),
//             onPressed: _isRecording ? null : () => _showSettingsSheet(context),
//           ),
//         ],
//       ),
//       body: Padding(
//         padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
//         child: Column(
//           children: [
//             // ── Status Bar ────────────────────
//             _buildStatusBar(),
//             const SizedBox(height: 8),

//             // ── Current Settings Chips ────────
//             _buildSettingsChips(),
//             const SizedBox(height: 16),

//             // ── Output Box ────────────────────
//             _buildOutputBox(),
//             const SizedBox(height: 8),

//             // ── Processing Time ───────────────
//             if (_processingTime.isNotEmpty)
//               Text(
//                 "⚡ $_processingTime",
//                 style: TextStyle(
//                   color: Colors.blue.shade700,
//                   fontSize: 13,
//                   fontWeight: FontWeight.w500,
//                 ),
//               ),

//             const Spacer(),

//             // ── Mic Button ────────────────────
//             _buildMicButton(),
//             const SizedBox(height: 12),

//             // ── Instruction ───────────────────
//             Text(
//               !_isEngineReady
//                   ? "Loading engine..."
//                   : _isRecording
//                   ? (_selectedMode == TranscribeMode.productName
//                       ? "Release or auto-stops in ${_maxRecordSeconds}s"
//                       : "Release to transcribe")
//                   : "Hold mic • Say product name",
//               style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
//               textAlign: TextAlign.center,
//             ),
//             const SizedBox(height: 24),
//           ],
//         ),
//       ),
//     );
//   }

//   // ── Status Bar Widget ──────────────────────
//   Widget _buildStatusBar() {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//       decoration: BoxDecoration(
//         color: _isEngineReady ? Colors.green.shade50 : Colors.red.shade50,
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: _isEngineReady ? Colors.green : Colors.red),
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           if (_isSwitchingModel)
//             const SizedBox(
//               width: 12,
//               height: 12,
//               child: CircularProgressIndicator(strokeWidth: 2),
//             )
//           else
//             Icon(
//               _isEngineReady ? Icons.check_circle : Icons.error,
//               size: 14,
//               color: _isEngineReady ? Colors.green : Colors.red,
//             ),
//           const SizedBox(width: 6),
//           Text(
//             _isSwitchingModel
//                 ? "Switching Model..."
//                 : _isEngineReady
//                 ? "Engine Ready"
//                 : "Not Ready",
//             style: TextStyle(
//               color: _isEngineReady ? Colors.green : Colors.red,
//               fontSize: 12,
//               fontWeight: FontWeight.w500,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ── Settings Chips Widget ──────────────────
//   Widget _buildSettingsChips() {
//     final modelName =
//         _models.entries
//             .firstWhere((e) => e.value == _selectedModel)
//             .key
//             .split(' ')
//             .first;

//     final langName =
//         _languages.entries
//             .firstWhere((e) => e.value == _selectedLanguage)
//             .key
//             .split(' ')
//             .first;

//     final modeName =
//         _selectedMode == TranscribeMode.productName ? "Fast" : "Full";

//     return Wrap(
//       spacing: 8,
//       children: [
//         Chip(
//           avatar: const Icon(Icons.memory, size: 14),
//           label: Text(modelName, style: const TextStyle(fontSize: 11)),
//           materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
//           visualDensity: VisualDensity.compact,
//         ),
//         Chip(
//           avatar: const Icon(Icons.language, size: 14),
//           label: Text(langName, style: const TextStyle(fontSize: 11)),
//           materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
//           visualDensity: VisualDensity.compact,
//         ),
//         Chip(
//           avatar: Icon(
//             _selectedMode == TranscribeMode.productName
//                 ? Icons.bolt
//                 : Icons.article,
//             size: 14,
//           ),
//           label: Text(modeName, style: const TextStyle(fontSize: 11)),
//           materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
//           visualDensity: VisualDensity.compact,
//         ),
//       ],
//     );
//   }

//   // ── Output Box Widget ──────────────────────
//   Widget _buildOutputBox() {
//     return Container(
//       width: double.infinity,
//       padding: const EdgeInsets.all(20),
//       constraints: const BoxConstraints(minHeight: 120),
//       decoration: BoxDecoration(
//         color: Colors.grey.shade50,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(
//           color: _isRecording ? Colors.red.shade300 : Colors.grey.shade300,
//           width: _isRecording ? 2 : 1,
//         ),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.04),
//             blurRadius: 8,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child:
//           _isLoading && !_isRecording
//               ? const Center(
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     CircularProgressIndicator(),
//                     SizedBox(height: 12),
//                     Text(
//                       "Processing...",
//                       style: TextStyle(color: Colors.grey, fontSize: 14),
//                     ),
//                   ],
//                 ),
//               )
//               : SingleChildScrollView(
//                 child: SelectableText(
//                   _transcribedText,
//                   style: const TextStyle(
//                     fontSize: 18,
//                     color: Colors.black87,
//                     height: 1.5,
//                   ),
//                   textAlign: TextAlign.center,
//                 ),
//               ),
//     );
//   }

//   // ── Mic Button Widget ──────────────────────
//   Widget _buildMicButton() {
//     final bool canRecord = _isEngineReady && !_isSwitchingModel && !_isLoading;

//     return GestureDetector(
//       onLongPressStart: canRecord ? (_) => _startRecording() : null,
//       onLongPressEnd: (_) => _stopAndTranscribe(),
//       onTap: () {
//         if (!canRecord) return;
//         if (!_isRecording) {
//           _startRecording();
//         } else {
//           _stopAndTranscribe();
//         }
//       },
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 200),
//         width: _isRecording ? 90 : 72,
//         height: _isRecording ? 90 : 72,
//         decoration: BoxDecoration(
//           color:
//               !canRecord
//                   ? Colors.grey
//                   : _isRecording
//                   ? Colors.red
//                   : Colors.blue,
//           shape: BoxShape.circle,
//           boxShadow: [
//             BoxShadow(
//               color: (_isRecording ? Colors.red : Colors.blue).withOpacity(
//                 canRecord ? 0.3 : 0.1,
//               ),
//               blurRadius: _isRecording ? 20 : 8,
//               spreadRadius: _isRecording ? 4 : 0,
//             ),
//           ],
//         ),
//         child: Icon(
//           _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
//           color: Colors.white,
//           size: _isRecording ? 36 : 30,
//         ),
//       ),
//     );
//   }

//   // ══════════════════════════════════════════
//   // SETTINGS BOTTOM SHEET
//   // ══════════════════════════════════════════

//   void _showSettingsSheet(BuildContext context) {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       builder: (ctx) {
//         // Use StatefulBuilder so dropdowns update inside sheet
//         return StatefulBuilder(
//           builder: (sheetCtx, setSheetState) {
//             return Padding(
//               padding: const EdgeInsets.all(24),
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // ── Title ───────────────────
//                   Center(
//                     child: Container(
//                       width: 40,
//                       height: 4,
//                       margin: const EdgeInsets.only(bottom: 16),
//                       decoration: BoxDecoration(
//                         color: Colors.grey.shade300,
//                         borderRadius: BorderRadius.circular(2),
//                       ),
//                     ),
//                   ),
//                   const Text(
//                     "Settings",
//                     style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
//                   ),
//                   const SizedBox(height: 20),

//                   // ── Model Selector ──────────
//                   const Text(
//                     "Model",
//                     style: TextStyle(
//                       fontWeight: FontWeight.w600,
//                       fontSize: 14,
//                       color: Colors.black54,
//                     ),
//                   ),
//                   const SizedBox(height: 8),
//                   Container(
//                     width: double.infinity,
//                     padding: const EdgeInsets.symmetric(horizontal: 12),
//                     decoration: BoxDecoration(
//                       border: Border.all(color: Colors.grey.shade300),
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: DropdownButtonHideUnderline(
//                       child: DropdownButton<String>(
//                         value: _selectedModel,
//                         isExpanded: true,
//                         items:
//                             _models.entries.map((e) {
//                               debugPrint(
//                                 "the selected model is$_selectedModel",
//                               );
//                               return DropdownMenuItem(
//                                 value: e.value,
//                                 child: Text(
//                                   e.key,
//                                   style: const TextStyle(fontSize: 14),
//                                 ),
//                               );
//                             }).toList(),
//                         onChanged: (val) {
//                           if (val != null) {
//                             setSheetState(() => _selectedModel = val);
//                           }
//                         },
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 16),

//                   // ── Language Selector ───────
//                   const Text(
//                     "Language",
//                     style: TextStyle(
//                       fontWeight: FontWeight.w600,
//                       fontSize: 14,
//                       color: Colors.black54,
//                     ),
//                   ),
//                   const SizedBox(height: 8),
//                   Container(
//                     width: double.infinity,
//                     padding: const EdgeInsets.symmetric(horizontal: 12),
//                     decoration: BoxDecoration(
//                       border: Border.all(color: Colors.grey.shade300),
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: DropdownButtonHideUnderline(
//                       child: DropdownButton<String>(
//                         value: _selectedLanguage,
//                         isExpanded: true,
//                         items:
//                             _languages.entries.map((e) {
//                               return DropdownMenuItem(
//                                 value: e.value,
//                                 child: Text(
//                                   e.key,
//                                   style: const TextStyle(fontSize: 14),
//                                 ),
//                               );
//                             }).toList(),
//                         onChanged: (val) {
//                           if (val != null) {
//                             setSheetState(() => _selectedLanguage = val);
//                             // Language change doesn't need model reload
//                             setState(() => _selectedLanguage = val);
//                           }
//                         },
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 16),

//                   // ── Mode Selector ───────────
//                   const Text(
//                     "Transcription Mode",
//                     style: TextStyle(
//                       fontWeight: FontWeight.w600,
//                       fontSize: 14,
//                       color: Colors.black54,
//                     ),
//                   ),
//                   const SizedBox(height: 8),
//                   Container(
//                     width: double.infinity,
//                     padding: const EdgeInsets.symmetric(horizontal: 12),
//                     decoration: BoxDecoration(
//                       border: Border.all(color: Colors.grey.shade300),
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: DropdownButtonHideUnderline(
//                       child: DropdownButton<TranscribeMode>(
//                         value: _selectedMode,
//                         isExpanded: true,
//                         items:
//                             _modes.entries.map((e) {
//                               return DropdownMenuItem(
//                                 value: e.value,
//                                 child: Text(
//                                   e.key,
//                                   style: const TextStyle(fontSize: 14),
//                                 ),
//                               );
//                             }).toList(),
//                         onChanged: (val) {
//                           if (val != null) {
//                             setSheetState(() => _selectedMode = val);
//                             setState(() => _selectedMode = val);
//                           }
//                         },
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 8),

//                   // ── Mode description ────────
//                   Container(
//                     padding: const EdgeInsets.all(12),
//                     decoration: BoxDecoration(
//                       color: Colors.blue.shade50,
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: Row(
//                       children: [
//                         Icon(
//                           Icons.info_outline,
//                           size: 16,
//                           color: Colors.blue.shade700,
//                         ),
//                         const SizedBox(width: 8),
//                         Expanded(
//                           child: Text(
//                             _selectedMode == TranscribeMode.productName
//                                 ? "Fast mode: Optimized for short product names (~5 sec max, ~2-3s processing)"
//                                 : "Full mode: For longer dictation (up to 30 sec, slower processing)",
//                             style: TextStyle(
//                               fontSize: 12,
//                               color: Colors.blue.shade700,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                   const SizedBox(height: 24),

//                   // ── Apply Button ────────────
//                   SizedBox(
//                     width: double.infinity,
//                     height: 48,
//                     child: ElevatedButton(
//                       onPressed: () {
//                         Navigator.pop(ctx);
//                         // Reload model if changed
//                         _onModelChanged(_selectedModel);
//                       },
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: Colors.blue,
//                         foregroundColor: Colors.white,
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                       ),
//                       child: const Text(
//                         "Apply Settings",
//                         style: TextStyle(
//                           fontSize: 16,
//                           fontWeight: FontWeight.w600,
//                         ),
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 16),
//                 ],
//               ),
//             );
//           },
//         );
//       },
//     );
//   }
// }

import 'package:flutter/material.dart';

import 'package:flutter_application_1/repository/product_matcher.dart';
import 'package:flutter_application_1/repository/whisper_service.dart';
import 'package:flutter_application_1/utils/voice_billing_mixin.dart';

class Speak extends StatefulWidget {
  const Speak({super.key});

  @override
  State<Speak> createState() => _SpeakState();
}

class _SpeakState extends State<Speak> with VoiceBillingMixin {
  String _transcribedText = "Initializing engine...";
  bool _isLoading = true;
  bool _isEngineReady = false;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  Future<void> _setup() async {
    setState(() {
      _isLoading = true;
      _transcribedText = "Loading model...";
    });
    await initVoiceEngine();
    setState(() {
      _isLoading = false;
      _isEngineReady = isVoiceReady;
      _transcribedText =
          isVoiceReady ? "Hold mic and say product name..." : "Engine failed";
    });
  }

  // ── Required override ──────────────────────
  @override
  void handleVoiceMatchResponse(MatchResponse response, String whisperText) {
    setState(() {
      _transcribedText = whisperText;
      _isLoading = false;
    });

    switch (response.status) {
      case MatchStatus.highConfidence:
        final match = response.bestMatch!;
        setState(() {
          _transcribedText =
              "✅ ${match.product.itemName}\n"
              "Qty: ${response.extraction?.quantity ?? 1}\n"
              "₹${match.product.price} × ${response.extraction?.quantity ?? 1}"
              " = ₹${(match.product.price * (response.extraction?.quantity ?? 1)).toStringAsFixed(2)}";
        });
        break;

      case MatchStatus.lowConfidence:
        showVoiceProductPicker(
          response: response,
          onProductSelected: (product, qty) {
            setState(() {
              _transcribedText =
                  "✅ ${product.itemName}\n"
                  "Qty: $qty\n"
                  "₹${product.price} × $qty"
                  " = ₹${(product.price * qty).toStringAsFixed(2)}";
            });
          },
        );
        break;

      case MatchStatus.noMatch:
        setState(() {
          _transcribedText =
              "❌ Not found: "
              "${response.extraction?.productKeyword ?? whisperText}\n"
              "Try speaking more clearly";
        });
        break;

      case MatchStatus.noProducts:
        setState(() {
          _transcribedText = "No products in database!";
        });
        break;

      case MatchStatus.empty:
        setState(() {
          _transcribedText = "No speech detected. Try again.";
        });
        break;
    }
  }

  @override
  void dispose() {
    disposeVoice();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Voice Billing"),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed:
                isRecording ? null : () => showVoiceSettingsSheet(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          children: [
            // Status bar
            _buildStatusBar(),
            const SizedBox(height: 8),

            // Settings chips
            _buildSettingsChips(),
            const SizedBox(height: 16),

            // Output box
            _buildOutputBox(),
            const SizedBox(height: 8),

            // Processing time
            if (processingTime.isNotEmpty)
              Text(
                "⚡ $processingTime",
                style: TextStyle(
                  color: Colors.blue.shade700,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),

            const Spacer(),

            // Mic button from mixin
            buildMicButton(size: 72),
            const SizedBox(height: 12),

            Text(
              !isVoiceReady
                  ? "Loading engine..."
                  : isRecording
                  ? (selectedMode == TranscribeMode.productName
                      ? "Release or auto-stops in ${VoiceBillingMixin.maxRecordSeconds}s"
                      : "Release to transcribe")
                  : "Hold mic • Say product name",
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isVoiceReady ? Colors.green.shade50 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isVoiceReady ? Colors.green : Colors.red),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isSwitchingModel)
            const SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(
              isVoiceReady ? Icons.check_circle : Icons.error,
              size: 14,
              color: isVoiceReady ? Colors.green : Colors.red,
            ),
          const SizedBox(width: 6),
          Text(
            isSwitchingModel
                ? "Switching Model..."
                : isVoiceReady
                ? "Engine Ready"
                : "Not Ready",
            style: TextStyle(
              color: isVoiceReady ? Colors.green : Colors.red,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsChips() {
    final modelName =
        VoiceBillingMixin.availableModels.entries
            .firstWhere((e) => e.value == selectedModel)
            .key
            .split(' ')
            .first;

    final langName =
        VoiceBillingMixin.availableLanguages.entries
            .firstWhere((e) => e.value == selectedLanguage)
            .key
            .split(' ')
            .first;

    return Wrap(
      spacing: 8,
      children: [
        Chip(
          avatar: const Icon(Icons.memory, size: 14),
          label: Text(modelName, style: const TextStyle(fontSize: 11)),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
        Chip(
          avatar: const Icon(Icons.language, size: 14),
          label: Text(langName, style: const TextStyle(fontSize: 11)),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
        Chip(
          avatar: Icon(
            selectedMode == TranscribeMode.productName
                ? Icons.bolt
                : Icons.article,
            size: 14,
          ),
          label: Text(
            selectedMode == TranscribeMode.productName ? "Fast" : "Full",
            style: const TextStyle(fontSize: 11),
          ),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }

  Widget _buildOutputBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      constraints: const BoxConstraints(minHeight: 120),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isRecording ? Colors.red.shade300 : Colors.grey.shade300,
          width: isRecording ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child:
          _isLoading && !isRecording
              ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text(
                      "Processing...",
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  ],
                ),
              )
              : SingleChildScrollView(
                child: SelectableText(
                  _transcribedText,
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.black87,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
    );
  }
}
