package com.whispercpp.whisper

import android.content.res.AssetManager
import android.util.Log

// ✅ This package name MUST match the JNI symbol:
// Java_com_whispercpp_whisper_WhisperLib_00024Companion_initContext
//      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
//      com.whispercpp.whisper.WhisperLib.Companion

class WhisperLib {
    companion object {

        init {
            try {
                System.loadLibrary("omp")
                Log.d("WhisperLib", "✅ omp loaded")
            } catch (e: UnsatisfiedLinkError) {
                Log.w("WhisperLib", "⚠️ omp: ${e.message}")
            }
            try {
                System.loadLibrary("ggml-base")
                Log.d("WhisperLib", "✅ ggml-base loaded")
            } catch (e: UnsatisfiedLinkError) {
                Log.w("WhisperLib", "⚠️ ggml-base: ${e.message}")
            }
            try {
                System.loadLibrary("ggml")
                Log.d("WhisperLib", "✅ ggml loaded")
            } catch (e: UnsatisfiedLinkError) {
                Log.w("WhisperLib", "⚠️ ggml: ${e.message}")
            }
            try {
                System.loadLibrary("ggml-cpu")
                Log.d("WhisperLib", "✅ ggml-cpu loaded")
            } catch (e: UnsatisfiedLinkError) {
                Log.w("WhisperLib", "⚠️ ggml-cpu: ${e.message}")
            }
            try {
                System.loadLibrary("whisper")
                Log.d("WhisperLib", "✅ whisper loaded")
            } catch (e: UnsatisfiedLinkError) {
                Log.e("WhisperLib", "❌ whisper FAILED: ${e.message}")
            }
        }

        // ✅ These external declarations now correctly map to:
        // Java_com_whispercpp_whisper_WhisperLib_00024Companion_initContext
        // Java_com_whispercpp_whisper_WhisperLib_00024Companion_freeContext
        // etc.

        external fun initContext(modelPath: String): Long

        external fun initContextFromAsset(
            assetManager: AssetManager,
            assetPath: String
        ): Long

        external fun freeContext(contextPtr: Long)

        external fun fullTranscribe(
            contextPtr: Long,
            numThreads: Int,
            audioData: FloatArray,
            language: String,
            translate: Boolean,
            audioCtx: Int,      // ← NEW
            maxTokens: Int 
        )

        external fun getTextSegmentCount(contextPtr: Long): Int

        external fun getTextSegment(contextPtr: Long, index: Int): String

        external fun getTextSegmentT0(contextPtr: Long, index: Int): Long

        external fun getTextSegmentT1(contextPtr: Long, index: Int): Long
    }
}