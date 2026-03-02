package com.quandapdf.app.viewmodel

import android.app.Application
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.quandapdf.app.model.AnnotationData
import com.quandapdf.app.model.AnnotationType
import com.quandapdf.app.model.SerializableOffset
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch

private val android.content.Context.annotationDataStore: DataStore<Preferences> by preferencesDataStore(
    name = "annotations"
)

data class AnnotationState(
    val annotations: List<AnnotationData> = emptyList(),
    val currentTool: AnnotationType? = null,
    val currentColor: Color = Color.Yellow,
    val currentStrokeWidth: Float = 4f,
    val isDrawing: Boolean = false,
    val currentDrawingPoints: List<Offset> = emptyList(),
    val showNoteDialog: Boolean = false,
    val pendingNotePosition: Offset = Offset.Zero,
    val undoStack: List<AnnotationData> = emptyList()
)

class AnnotationViewModel(application: Application) : AndroidViewModel(application) {

    private val dataStore = application.applicationContext.annotationDataStore
    private val annotationsKey = stringPreferencesKey("annotations_data")

    private val _state = MutableStateFlow(AnnotationState())
    val state: StateFlow<AnnotationState> = _state.asStateFlow()

    init {
        loadAnnotations()
    }

    private fun loadAnnotations() {
        viewModelScope.launch {
            try {
                val prefs = dataStore.data.first()
                val json = prefs[annotationsKey] ?: ""
                val annotations = AnnotationData.fromJson(json)
                _state.value = _state.value.copy(annotations = annotations)
            } catch (_: Exception) {}
        }
    }

    private fun saveAnnotations() {
        viewModelScope.launch {
            try {
                dataStore.edit { prefs ->
                    prefs[annotationsKey] = AnnotationData.toJson(_state.value.annotations)
                }
            } catch (_: Exception) {}
        }
    }

    fun selectTool(tool: AnnotationType?) {
        _state.value = _state.value.copy(
            currentTool = tool,
            isDrawing = false,
            currentDrawingPoints = emptyList()
        )
    }

    fun setColor(color: Color) {
        _state.value = _state.value.copy(currentColor = color)
    }

    fun setStrokeWidth(width: Float) {
        _state.value = _state.value.copy(currentStrokeWidth = width)
    }

    fun onDrawStart(position: Offset) {
        val state = _state.value
        when (state.currentTool) {
            AnnotationType.FREEHAND -> {
                _state.value = state.copy(
                    isDrawing = true,
                    currentDrawingPoints = listOf(position)
                )
            }
            AnnotationType.HIGHLIGHT -> {
                _state.value = state.copy(
                    isDrawing = true,
                    currentDrawingPoints = listOf(position)
                )
            }
            AnnotationType.TEXT_NOTE -> {
                _state.value = state.copy(
                    showNoteDialog = true,
                    pendingNotePosition = position
                )
            }
            else -> {}
        }
    }

    fun onDrawMove(position: Offset) {
        val state = _state.value
        if (!state.isDrawing) return

        _state.value = state.copy(
            currentDrawingPoints = state.currentDrawingPoints + position
        )
    }

    fun onDrawEnd(pdfUri: String, pageIndex: Int) {
        val state = _state.value
        if (!state.isDrawing) return

        val points = state.currentDrawingPoints
        if (points.size < 2) {
            _state.value = state.copy(isDrawing = false, currentDrawingPoints = emptyList())
            return
        }

        val annotation = when (state.currentTool) {
            AnnotationType.FREEHAND -> {
                AnnotationData(
                    pdfUri = pdfUri,
                    pageIndex = pageIndex,
                    type = AnnotationType.FREEHAND,
                    colorArgb = state.currentColor.value.toLong(),
                    strokeWidth = state.currentStrokeWidth,
                    points = points.map { SerializableOffset.fromOffset(it) }
                )
            }
            AnnotationType.HIGHLIGHT -> {
                val minX = points.minOf { it.x }
                val maxX = points.maxOf { it.x }
                val minY = points.minOf { it.y }
                val maxY = points.maxOf { it.y }
                AnnotationData(
                    pdfUri = pdfUri,
                    pageIndex = pageIndex,
                    type = AnnotationType.HIGHLIGHT,
                    colorArgb = state.currentColor.value.toLong(),
                    x = minX,
                    y = minY,
                    width = maxX - minX,
                    height = (maxY - minY).coerceAtLeast(30f)
                )
            }
            else -> null
        }

        if (annotation != null) {
            val newAnnotations = state.annotations + annotation
            _state.value = state.copy(
                annotations = newAnnotations,
                isDrawing = false,
                currentDrawingPoints = emptyList(),
                undoStack = state.undoStack + annotation
            )
            saveAnnotations()
        } else {
            _state.value = state.copy(isDrawing = false, currentDrawingPoints = emptyList())
        }
    }

    fun addTextNote(pdfUri: String, pageIndex: Int, text: String) {
        val state = _state.value
        val annotation = AnnotationData(
            pdfUri = pdfUri,
            pageIndex = pageIndex,
            type = AnnotationType.TEXT_NOTE,
            text = text,
            x = state.pendingNotePosition.x,
            y = state.pendingNotePosition.y,
            colorArgb = state.currentColor.value.toLong()
        )
        val newAnnotations = state.annotations + annotation
        _state.value = state.copy(
            annotations = newAnnotations,
            showNoteDialog = false,
            pendingNotePosition = Offset.Zero,
            undoStack = state.undoStack + annotation
        )
        saveAnnotations()
    }

    fun dismissNoteDialog() {
        _state.value = _state.value.copy(
            showNoteDialog = false,
            pendingNotePosition = Offset.Zero
        )
    }

    fun addSignatureAnnotation(pdfUri: String, pageIndex: Int, signatureData: com.quandapdf.app.model.SignatureData, x: Float, y: Float) {
        val points = signatureData.paths.flatten()
        val annotation = AnnotationData(
            pdfUri = pdfUri,
            pageIndex = pageIndex,
            type = AnnotationType.SIGNATURE,
            colorArgb = signatureData.colorArgb,
            strokeWidth = signatureData.strokeWidth,
            points = points,
            x = x,
            y = y,
            width = signatureData.width,
            height = signatureData.height
        )
        val state = _state.value
        val newAnnotations = state.annotations + annotation
        _state.value = state.copy(
            annotations = newAnnotations,
            undoStack = state.undoStack + annotation
        )
        saveAnnotations()
    }

    fun undoLastAnnotation() {
        val state = _state.value
        if (state.undoStack.isEmpty()) return

        val lastAnnotation = state.undoStack.last()
        val newAnnotations = state.annotations.filterNot { it.id == lastAnnotation.id }
        val newUndoStack = state.undoStack.dropLast(1)

        _state.value = state.copy(
            annotations = newAnnotations,
            undoStack = newUndoStack
        )
        saveAnnotations()
    }

    fun deleteAnnotation(annotationId: String) {
        val state = _state.value
        val newAnnotations = state.annotations.filterNot { it.id == annotationId }
        _state.value = state.copy(annotations = newAnnotations)
        saveAnnotations()
    }

    fun getAnnotationsForPage(pdfUri: String, pageIndex: Int): List<AnnotationData> {
        return _state.value.annotations.filter {
            it.pdfUri == pdfUri && it.pageIndex == pageIndex
        }
    }

    fun clearAnnotationsForPage(pdfUri: String, pageIndex: Int) {
        val state = _state.value
        val newAnnotations = state.annotations.filterNot {
            it.pdfUri == pdfUri && it.pageIndex == pageIndex
        }
        _state.value = state.copy(annotations = newAnnotations)
        saveAnnotations()
    }
}
