package com.example.flutter_application_1

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.res.AssetManager
import android.util.Log
import com.whispercpp.whisper.WhisperLib  // ← ADD THIS LINE

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.example.whisper/native"
    private val TAG = "WhisperChannel"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        Log.d(TAG, "✅ configureFlutterEngine - channel: $CHANNEL")

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->

            Log.d(TAG, "📨 Method: ${call.method}")

            when (call.method) {

                "initModel" -> {
                    val modelPath = call.argument<String>("modelPath")
                    if (modelPath == null) {
                        result.error("NULL_ARG", "modelPath is null", null)
                        return@setMethodCallHandler
                    }
                    Thread {
                        try {
                            Log.d(TAG, "initModel: $modelPath")
                            val ptr = WhisperLib.initContext(modelPath)
                            Log.d(TAG, "initContext returned: $ptr")
                            runOnUiThread {
                                if (ptr == 0L) {
                                    result.error("INIT_FAILED", "returned 0", null)
                                } else {
                                    whisperContextPtr = ptr
                                    result.success(ptr)
                                }
                            }
                        } catch (e: Exception) {
                            Log.e(TAG, "initModel error: ${e.message}")
                            runOnUiThread {
                                result.error("EXCEPTION", e.message, null)
                            }
                        }
                    }.start()
                }

                "transcribe" -> {
                    val audioData = call.argument<FloatArray>("audioData")
                    val numThreads = call.argument<Int>("numThreads") ?: 4
                    val language = call.argument<String>("language") ?: "ta"
                    val translate = call.argument<Boolean>("translate") ?: false
                    val audioCtx   = call.argument<Int>("audioCtx") ?: 512
                    val maxTokens  = call.argument<Int>("maxTokens") ?: 32
                    if (whisperContextPtr == 0L) {
                        result.error("NOT_INIT", "Model not initialized", null)
                        return@setMethodCallHandler
                    }
                    if (audioData == null || audioData.isEmpty()) {
                        result.error("NO_AUDIO", "audioData empty", null)
                        return@setMethodCallHandler
                    }

                    Thread {
                        try {
                            Log.d(TAG, "Transcribe: ${audioData.size} samples lang=$language audioCtx=$audioCtx maxTokens=$maxTokens")

            WhisperLib.fullTranscribe(
                whisperContextPtr,
                numThreads,
                audioData,
                language,
                translate,
                audioCtx,    // ← pass
                maxTokens    // ← pass
            )

                            val count = WhisperLib.getTextSegmentCount(whisperContextPtr)
                            Log.d(TAG, "segments: $count")

                            val sb = StringBuilder()
                            for (i in 0 until count) {
                                sb.append(WhisperLib.getTextSegment(whisperContextPtr, i))
                            }

                            val text = sb.toString().trim()
                            Log.d(TAG, "result: $text")

                            runOnUiThread { result.success(text) }
                        } catch (e: Exception) {
                            Log.e(TAG, "transcribe error: ${e.message}")
                            runOnUiThread {
                                result.error("TRANSCRIBE_ERR", e.message, null)
                            }
                        }
                    }.start()
                }

                "freeModel" -> {
                    if (whisperContextPtr != 0L) {
                        WhisperLib.freeContext(whisperContextPtr)
                        whisperContextPtr = 0L
                    }
                    result.success(null)
                }

                "isInitialized" -> {
                    result.success(whisperContextPtr != 0L)
                }

                else -> result.notImplemented()
            }
        }
    }

    private var whisperContextPtr: Long = 0L

    override fun onDestroy() {
        super.onDestroy()
        if (whisperContextPtr != 0L) {
            WhisperLib.freeContext(whisperContextPtr)
            whisperContextPtr = 0L
        }
    }
}