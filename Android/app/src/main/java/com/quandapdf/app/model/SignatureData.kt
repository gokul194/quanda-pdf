package com.quandapdf.app.model

import com.google.gson.Gson
import com.google.gson.reflect.TypeToken

data class SignatureData(
    val id: String = java.util.UUID.randomUUID().toString(),
    val name: String = "Signature",
    val paths: List<List<SerializableOffset>> = emptyList(),
    val strokeWidth: Float = 3f,
    val colorArgb: Long = 0xFF000000,
    val width: Float = 0f,
    val height: Float = 0f,
    val timestamp: Long = System.currentTimeMillis()
) {
    companion object {
        private val gson = Gson()

        fun toJson(signatures: List<SignatureData>): String {
            return gson.toJson(signatures)
        }

        fun fromJson(json: String): List<SignatureData> {
            if (json.isBlank()) return emptyList()
            val type = object : TypeToken<List<SignatureData>>() {}.type
            return try {
                gson.fromJson(json, type) ?: emptyList()
            } catch (e: Exception) {
                emptyList()
            }
        }
    }
}
