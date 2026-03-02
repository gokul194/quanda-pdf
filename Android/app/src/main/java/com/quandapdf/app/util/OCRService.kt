package com.quandapdf.app.util

import android.graphics.Bitmap
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume

class OCRService {

    private val textRecognizer: TextRecognizer =
        TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)

    suspend fun recognizeText(bitmap: Bitmap): Result<String> {
        return suspendCancellableCoroutine { continuation ->
            val inputImage = InputImage.fromBitmap(bitmap, 0)

            textRecognizer.process(inputImage)
                .addOnSuccessListener { visionText ->
                    val fullText = buildString {
                        for (block in visionText.textBlocks) {
                            append(block.text)
                            append("\n\n")
                        }
                    }.trim()

                    if (continuation.isActive) {
                        continuation.resume(Result.success(fullText))
                    }
                }
                .addOnFailureListener { exception ->
                    if (continuation.isActive) {
                        continuation.resume(Result.failure(exception))
                    }
                }

            continuation.invokeOnCancellation {
                // ML Kit handles its own cleanup
            }
        }
    }

    data class TextBlock(
        val text: String,
        val boundingBox: android.graphics.Rect?,
        val lines: List<TextLine>
    )

    data class TextLine(
        val text: String,
        val boundingBox: android.graphics.Rect?,
        val words: List<TextWord>
    )

    data class TextWord(
        val text: String,
        val boundingBox: android.graphics.Rect?
    )

    suspend fun recognizeTextDetailed(bitmap: Bitmap): Result<List<TextBlock>> {
        return suspendCancellableCoroutine { continuation ->
            val inputImage = InputImage.fromBitmap(bitmap, 0)

            textRecognizer.process(inputImage)
                .addOnSuccessListener { visionText ->
                    val blocks = visionText.textBlocks.map { block ->
                        TextBlock(
                            text = block.text,
                            boundingBox = block.boundingBox,
                            lines = block.lines.map { line ->
                                TextLine(
                                    text = line.text,
                                    boundingBox = line.boundingBox,
                                    words = line.elements.map { element ->
                                        TextWord(
                                            text = element.text,
                                            boundingBox = element.boundingBox
                                        )
                                    }
                                )
                            }
                        )
                    }

                    if (continuation.isActive) {
                        continuation.resume(Result.success(blocks))
                    }
                }
                .addOnFailureListener { exception ->
                    if (continuation.isActive) {
                        continuation.resume(Result.failure(exception))
                    }
                }
        }
    }

    fun close() {
        textRecognizer.close()
    }
}
