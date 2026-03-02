package com.quandapdf.app.model

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import com.google.gson.Gson
import com.google.gson.GsonBuilder
import com.google.gson.reflect.TypeToken

enum class AnnotationType {
    HIGHLIGHT,
    FREEHAND,
    TEXT_NOTE,
    SIGNATURE
}

data class SerializableOffset(
    val x: Float,
    val y: Float
) {
    fun toOffset(): Offset = Offset(x, y)

    companion object {
        fun fromOffset(offset: Offset): SerializableOffset =
            SerializableOffset(offset.x, offset.y)
    }
}

data class AnnotationData(
    val id: String = java.util.UUID.randomUUID().toString(),
    val pdfUri: String,
    val pageIndex: Int,
    val type: AnnotationType,
    val colorArgb: Long = Color.Yellow.value.toLong(),
    val strokeWidth: Float = 4f,
    val points: List<SerializableOffset> = emptyList(),
    val text: String = "",
    val x: Float = 0f,
    val y: Float = 0f,
    val width: Float = 0f,
    val height: Float = 0f,
    val timestamp: Long = System.currentTimeMillis()
) {
    companion object {
        private val gson: Gson = GsonBuilder().create()

        fun toJson(annotations: List<AnnotationData>): String {
            return gson.toJson(annotations)
        }

        fun fromJson(json: String): List<AnnotationData> {
            if (json.isBlank()) return emptyList()
            val type = object : TypeToken<List<AnnotationData>>() {}.type
            return try {
                gson.fromJson(json, type) ?: emptyList()
            } catch (e: Exception) {
                emptyList()
            }
        }
    }
}
