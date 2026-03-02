package com.quandapdf.app.viewmodel

import android.app.Application
import android.graphics.Bitmap
import android.net.Uri
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.quandapdf.app.util.FileHelper
import com.quandapdf.app.util.OCRService
import com.quandapdf.app.util.PDFRendererHelper
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

data class PDFState(
    val isLoaded: Boolean = false,
    val currentPage: Int = 0,
    val pageCount: Int = 0,
    val fileName: String = "",
    val fileSize: String = "",
    val pdfUri: Uri? = null,
    val currentPageBitmap: Bitmap? = null,
    val isLoading: Boolean = false,
    val error: String? = null,
    val ocrText: String? = null,
    val isOcrProcessing: Boolean = false,
    val searchQuery: String = "",
    val searchResults: List<Int> = emptyList(),
    val currentSearchResultIndex: Int = -1,
    val pageRotations: Map<Int, Float> = emptyMap(),
    val zoom: Float = 1f,
    val offsetX: Float = 0f,
    val offsetY: Float = 0f
)

class PDFViewModel(application: Application) : AndroidViewModel(application) {

    private val _state = MutableStateFlow(PDFState())
    val state: StateFlow<PDFState> = _state.asStateFlow()

    val rendererHelper = PDFRendererHelper(application.applicationContext)
    private val ocrService = OCRService()

    private val pageTextCache = mutableMapOf<Int, String>()

    fun openPdf(uri: Uri) {
        viewModelScope.launch {
            _state.value = _state.value.copy(isLoading = true, error = null)

            val context = getApplication<Application>().applicationContext
            val fileName = FileHelper.getFileNameFromUri(context, uri)
            val fileSize = FileHelper.getFileSizeFromUri(context, uri)

            val result = rendererHelper.openPdf(uri)
            result.onSuccess { pageCount ->
                _state.value = _state.value.copy(
                    isLoaded = true,
                    currentPage = 0,
                    pageCount = pageCount,
                    fileName = fileName,
                    fileSize = FileHelper.formatFileSize(fileSize),
                    pdfUri = uri,
                    isLoading = false,
                    error = null,
                    searchQuery = "",
                    searchResults = emptyList(),
                    currentSearchResultIndex = -1,
                    pageRotations = emptyMap(),
                    ocrText = null,
                    zoom = 1f,
                    offsetX = 0f,
                    offsetY = 0f
                )
                pageTextCache.clear()
                loadCurrentPage()
            }.onFailure { e ->
                _state.value = _state.value.copy(
                    isLoading = false,
                    error = e.message ?: "Failed to open PDF"
                )
            }
        }
    }

    fun goToPage(pageIndex: Int) {
        val state = _state.value
        if (!state.isLoaded) return
        if (pageIndex < 0 || pageIndex >= state.pageCount) return

        _state.value = state.copy(
            currentPage = pageIndex,
            ocrText = null,
            zoom = 1f,
            offsetX = 0f,
            offsetY = 0f
        )
        loadCurrentPage()
    }

    fun nextPage() {
        goToPage(_state.value.currentPage + 1)
    }

    fun previousPage() {
        goToPage(_state.value.currentPage - 1)
    }

    fun updateZoom(zoom: Float, offsetX: Float, offsetY: Float) {
        _state.value = _state.value.copy(
            zoom = zoom.coerceIn(0.5f, 5f),
            offsetX = offsetX,
            offsetY = offsetY
        )
    }

    fun resetZoom() {
        _state.value = _state.value.copy(zoom = 1f, offsetX = 0f, offsetY = 0f)
    }

    private fun loadCurrentPage() {
        viewModelScope.launch {
            val pageIndex = _state.value.currentPage
            val bitmap = rendererHelper.renderPage(pageIndex)
            _state.value = _state.value.copy(currentPageBitmap = bitmap)
        }
    }

    fun performOcr() {
        viewModelScope.launch {
            val state = _state.value
            if (!state.isLoaded) return@launch

            _state.value = state.copy(isOcrProcessing = true, ocrText = null)

            val bitmap = rendererHelper.getPageBitmapForOcr(state.currentPage)
            if (bitmap != null) {
                val result = ocrService.recognizeText(bitmap)
                result.onSuccess { text ->
                    _state.value = _state.value.copy(
                        ocrText = text.ifBlank { "No text found on this page" },
                        isOcrProcessing = false
                    )
                    pageTextCache[state.currentPage] = text
                }.onFailure { e ->
                    _state.value = _state.value.copy(
                        ocrText = "OCR failed: ${e.message}",
                        isOcrProcessing = false
                    )
                }
            } else {
                _state.value = _state.value.copy(
                    ocrText = "Failed to render page for OCR",
                    isOcrProcessing = false
                )
            }
        }
    }

    fun searchText(query: String) {
        viewModelScope.launch {
            _state.value = _state.value.copy(
                searchQuery = query,
                searchResults = emptyList(),
                currentSearchResultIndex = -1
            )

            if (query.isBlank()) return@launch

            val results = mutableListOf<Int>()
            val state = _state.value

            for (pageIndex in 0 until state.pageCount) {
                var text = pageTextCache[pageIndex]
                if (text == null) {
                    val bitmap = rendererHelper.getPageBitmapForOcr(pageIndex)
                    if (bitmap != null) {
                        val ocrResult = ocrService.recognizeText(bitmap)
                        ocrResult.onSuccess {
                            text = it
                            pageTextCache[pageIndex] = it
                        }
                    }
                }

                if (text?.contains(query, ignoreCase = true) == true) {
                    results.add(pageIndex)
                }
            }

            _state.value = _state.value.copy(
                searchResults = results,
                currentSearchResultIndex = if (results.isNotEmpty()) 0 else -1
            )

            if (results.isNotEmpty()) {
                goToPage(results[0])
            }
        }
    }

    fun nextSearchResult() {
        val state = _state.value
        if (state.searchResults.isEmpty()) return
        val nextIndex = (state.currentSearchResultIndex + 1) % state.searchResults.size
        _state.value = state.copy(currentSearchResultIndex = nextIndex)
        goToPage(state.searchResults[nextIndex])
    }

    fun previousSearchResult() {
        val state = _state.value
        if (state.searchResults.isEmpty()) return
        val prevIndex = if (state.currentSearchResultIndex <= 0) {
            state.searchResults.size - 1
        } else {
            state.currentSearchResultIndex - 1
        }
        _state.value = state.copy(currentSearchResultIndex = prevIndex)
        goToPage(state.searchResults[prevIndex])
    }

    fun rotatePage(pageIndex: Int, degrees: Float) {
        viewModelScope.launch {
            val context = getApplication<Application>().applicationContext
            val uri = _state.value.pdfUri ?: return@launch

            val result = FileHelper.rotatePage(context, uri, pageIndex, degrees)
            result.onSuccess { newUri ->
                openPdf(newUri)
            }.onFailure { e ->
                _state.value = _state.value.copy(error = "Failed to rotate page: ${e.message}")
            }
        }
    }

    fun deletePage(pageIndex: Int) {
        viewModelScope.launch {
            val context = getApplication<Application>().applicationContext
            val uri = _state.value.pdfUri ?: return@launch

            val result = FileHelper.deletePage(context, uri, pageIndex)
            result.onSuccess { newUri ->
                val newCurrentPage = if (pageIndex >= _state.value.pageCount - 1) {
                    (pageIndex - 1).coerceAtLeast(0)
                } else {
                    pageIndex
                }
                openPdf(newUri)
                goToPage(newCurrentPage)
            }.onFailure { e ->
                _state.value = _state.value.copy(error = "Failed to delete page: ${e.message}")
            }
        }
    }

    fun sharePdf() {
        val context = getApplication<Application>().applicationContext
        val uri = _state.value.pdfUri ?: return
        FileHelper.sharePdf(context, uri)
    }

    fun exportPdf() {
        val context = getApplication<Application>().applicationContext
        val uri = _state.value.pdfUri ?: return
        FileHelper.exportPdf(context, uri)
    }

    fun clearError() {
        _state.value = _state.value.copy(error = null)
    }

    fun clearOcrText() {
        _state.value = _state.value.copy(ocrText = null)
    }

    override fun onCleared() {
        super.onCleared()
        rendererHelper.close()
        ocrService.close()
    }
}
