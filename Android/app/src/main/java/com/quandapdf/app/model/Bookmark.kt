package com.quandapdf.app.model

import com.google.gson.Gson
import com.google.gson.reflect.TypeToken

data class Bookmark(
    val id: String = java.util.UUID.randomUUID().toString(),
    val pdfUri: String,
    val pageIndex: Int,
    val name: String,
    val timestamp: Long = System.currentTimeMillis()
) {
    companion object {
        private val gson = Gson()

        fun toJson(bookmarks: List<Bookmark>): String {
            return gson.toJson(bookmarks)
        }

        fun fromJson(json: String): List<Bookmark> {
            if (json.isBlank()) return emptyList()
            val type = object : TypeToken<List<Bookmark>>() {}.type
            return try {
                gson.fromJson(json, type) ?: emptyList()
            } catch (e: Exception) {
                emptyList()
            }
        }
    }
}
