package com.quandapdf.app.viewmodel

import android.app.Application
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.quandapdf.app.model.Bookmark
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch

private val android.content.Context.bookmarkDataStore: DataStore<Preferences> by preferencesDataStore(
    name = "bookmarks"
)

data class BookmarkState(
    val bookmarks: List<Bookmark> = emptyList(),
    val showAddDialog: Boolean = false
)

class BookmarkViewModel(application: Application) : AndroidViewModel(application) {

    private val dataStore = application.applicationContext.bookmarkDataStore
    private val bookmarksKey = stringPreferencesKey("bookmarks_data")

    private val _state = MutableStateFlow(BookmarkState())
    val state: StateFlow<BookmarkState> = _state.asStateFlow()

    init {
        loadBookmarks()
    }

    private fun loadBookmarks() {
        viewModelScope.launch {
            try {
                val prefs = dataStore.data.first()
                val json = prefs[bookmarksKey] ?: ""
                val bookmarks = Bookmark.fromJson(json)
                _state.value = _state.value.copy(bookmarks = bookmarks)
            } catch (_: Exception) {}
        }
    }

    private fun saveBookmarks() {
        viewModelScope.launch {
            try {
                dataStore.edit { prefs ->
                    prefs[bookmarksKey] = Bookmark.toJson(_state.value.bookmarks)
                }
            } catch (_: Exception) {}
        }
    }

    fun addBookmark(pdfUri: String, pageIndex: Int, name: String) {
        val bookmark = Bookmark(
            pdfUri = pdfUri,
            pageIndex = pageIndex,
            name = name
        )
        val state = _state.value
        val newBookmarks = state.bookmarks + bookmark
        _state.value = state.copy(bookmarks = newBookmarks, showAddDialog = false)
        saveBookmarks()
    }

    fun removeBookmark(bookmarkId: String) {
        val state = _state.value
        val newBookmarks = state.bookmarks.filterNot { it.id == bookmarkId }
        _state.value = state.copy(bookmarks = newBookmarks)
        saveBookmarks()
    }

    fun getBookmarksForPdf(pdfUri: String): List<Bookmark> {
        return _state.value.bookmarks.filter { it.pdfUri == pdfUri }
    }

    fun isPageBookmarked(pdfUri: String, pageIndex: Int): Boolean {
        return _state.value.bookmarks.any { it.pdfUri == pdfUri && it.pageIndex == pageIndex }
    }

    fun toggleBookmark(pdfUri: String, pageIndex: Int, name: String) {
        val existing = _state.value.bookmarks.find {
            it.pdfUri == pdfUri && it.pageIndex == pageIndex
        }
        if (existing != null) {
            removeBookmark(existing.id)
        } else {
            addBookmark(pdfUri, pageIndex, name)
        }
    }

    fun showAddBookmarkDialog() {
        _state.value = _state.value.copy(showAddDialog = true)
    }

    fun dismissAddBookmarkDialog() {
        _state.value = _state.value.copy(showAddDialog = false)
    }
}
