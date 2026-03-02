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
import com.quandapdf.app.model.SerializableOffset
import com.quandapdf.app.model.SignatureData
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch

private val android.content.Context.signatureDataStore: DataStore<Preferences> by preferencesDataStore(
    name = "signatures"
)

data class SignatureState(
    val savedSignatures: List<SignatureData> = emptyList(),
    val showSignatureDialog: Boolean = false,
    val isPlacingSignature: Boolean = false,
    val selectedSignature: SignatureData? = null,
    val currentPaths: List<List<Offset>> = emptyList(),
    val currentPath: List<Offset> = emptyList(),
    val isDrawing: Boolean = false,
    val strokeColor: Color = Color.Black,
    val strokeWidth: Float = 3f,
    val canvasWidth: Float = 0f,
    val canvasHeight: Float = 0f
)

class SignatureViewModel(application: Application) : AndroidViewModel(application) {

    private val dataStore = application.applicationContext.signatureDataStore
    private val signaturesKey = stringPreferencesKey("signatures_data")

    private val _state = MutableStateFlow(SignatureState())
    val state: StateFlow<SignatureState> = _state.asStateFlow()

    init {
        loadSignatures()
    }

    private fun loadSignatures() {
        viewModelScope.launch {
            try {
                val prefs = dataStore.data.first()
                val json = prefs[signaturesKey] ?: ""
                val signatures = SignatureData.fromJson(json)
                _state.value = _state.value.copy(savedSignatures = signatures)
            } catch (_: Exception) {}
        }
    }

    private fun saveSignatures() {
        viewModelScope.launch {
            try {
                dataStore.edit { prefs ->
                    prefs[signaturesKey] = SignatureData.toJson(_state.value.savedSignatures)
                }
            } catch (_: Exception) {}
        }
    }

    fun showSignatureDialog() {
        _state.value = _state.value.copy(
            showSignatureDialog = true,
            currentPaths = emptyList(),
            currentPath = emptyList()
        )
    }

    fun dismissSignatureDialog() {
        _state.value = _state.value.copy(
            showSignatureDialog = false,
            currentPaths = emptyList(),
            currentPath = emptyList()
        )
    }

    fun onDrawStart(position: Offset) {
        _state.value = _state.value.copy(
            isDrawing = true,
            currentPath = listOf(position)
        )
    }

    fun onDrawMove(position: Offset) {
        if (!_state.value.isDrawing) return
        _state.value = _state.value.copy(
            currentPath = _state.value.currentPath + position
        )
    }

    fun onDrawEnd() {
        val state = _state.value
        if (state.currentPath.size >= 2) {
            _state.value = state.copy(
                currentPaths = state.currentPaths + listOf(state.currentPath),
                currentPath = emptyList(),
                isDrawing = false
            )
        } else {
            _state.value = state.copy(
                currentPath = emptyList(),
                isDrawing = false
            )
        }
    }

    fun clearCanvas() {
        _state.value = _state.value.copy(
            currentPaths = emptyList(),
            currentPath = emptyList()
        )
    }

    fun undoLastStroke() {
        val state = _state.value
        if (state.currentPaths.isNotEmpty()) {
            _state.value = state.copy(
                currentPaths = state.currentPaths.dropLast(1)
            )
        }
    }

    fun setCanvasSize(width: Float, height: Float) {
        _state.value = _state.value.copy(canvasWidth = width, canvasHeight = height)
    }

    fun setStrokeColor(color: Color) {
        _state.value = _state.value.copy(strokeColor = color)
    }

    fun setStrokeWidth(width: Float) {
        _state.value = _state.value.copy(strokeWidth = width)
    }

    fun saveCurrentSignature(name: String = "Signature") {
        val state = _state.value
        if (state.currentPaths.isEmpty()) return

        val serializablePaths = state.currentPaths.map { path ->
            path.map { SerializableOffset.fromOffset(it) }
        }

        val signature = SignatureData(
            name = name,
            paths = serializablePaths,
            strokeWidth = state.strokeWidth,
            colorArgb = state.strokeColor.value.toLong(),
            width = state.canvasWidth,
            height = state.canvasHeight
        )

        val newSignatures = state.savedSignatures + signature
        _state.value = state.copy(
            savedSignatures = newSignatures,
            showSignatureDialog = false,
            currentPaths = emptyList(),
            currentPath = emptyList()
        )
        saveSignatures()
    }

    fun selectSignatureForPlacement(signature: SignatureData) {
        _state.value = _state.value.copy(
            selectedSignature = signature,
            isPlacingSignature = true,
            showSignatureDialog = false
        )
    }

    fun cancelPlacement() {
        _state.value = _state.value.copy(
            selectedSignature = null,
            isPlacingSignature = false
        )
    }

    fun deleteSignature(signatureId: String) {
        val state = _state.value
        val newSignatures = state.savedSignatures.filterNot { it.id == signatureId }
        _state.value = state.copy(savedSignatures = newSignatures)
        saveSignatures()
    }
}
