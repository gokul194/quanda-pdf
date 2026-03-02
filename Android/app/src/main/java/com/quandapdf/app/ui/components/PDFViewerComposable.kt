package com.quandapdf.app.ui.components

import android.graphics.Bitmap
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.rememberTransformableState
import androidx.compose.foundation.gestures.transformable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import com.quandapdf.app.model.AnnotationData
import com.quandapdf.app.model.AnnotationType

@Composable
fun PDFViewerComposable(
    bitmap: Bitmap?,
    isLoading: Boolean,
    zoom: Float,
    offsetX: Float,
    offsetY: Float,
    annotations: List<AnnotationData>,
    currentDrawingPoints: List<Offset>,
    isDrawing: Boolean,
    currentToolColor: Color,
    currentStrokeWidth: Float,
    currentTool: AnnotationType?,
    onZoomChange: (Float, Float, Float) -> Unit,
    onTap: (Offset) -> Unit,
    onDragStart: (Offset) -> Unit,
    onDrag: (Offset) -> Unit,
    onDragEnd: () -> Unit,
    modifier: Modifier = Modifier
) {
    var scale by remember { mutableFloatStateOf(zoom) }
    var offsetXState by remember { mutableFloatStateOf(offsetX) }
    var offsetYState by remember { mutableFloatStateOf(offsetY) }

    // Sync with external state
    scale = zoom
    offsetXState = offsetX
    offsetYState = offsetY

    val transformableState = rememberTransformableState { zoomChange, panChange, _ ->
        if (currentTool == null) {
            val newScale = (scale * zoomChange).coerceIn(0.5f, 5f)
            val newOffsetX = offsetXState + panChange.x
            val newOffsetY = offsetYState + panChange.y
            scale = newScale
            offsetXState = newOffsetX
            offsetYState = newOffsetY
            onZoomChange(newScale, newOffsetX, newOffsetY)
        }
    }

    Box(
        modifier = modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.surfaceVariant),
        contentAlignment = Alignment.Center
    ) {
        if (isLoading) {
            CircularProgressIndicator()
        } else if (bitmap != null) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .then(
                        if (currentTool == null) {
                            Modifier.transformable(state = transformableState)
                        } else {
                            Modifier
                        }
                    )
                    .graphicsLayer(
                        scaleX = scale,
                        scaleY = scale,
                        translationX = offsetXState,
                        translationY = offsetYState
                    )
            ) {
                Canvas(
                    modifier = Modifier
                        .fillMaxSize()
                        .pointerInput(currentTool) {
                            if (currentTool != null) {
                                detectTapGestures(
                                    onPress = { offset ->
                                        onDragStart(offset)
                                        val result = tryAwaitRelease()
                                        if (result) {
                                            onDragEnd()
                                        }
                                    },
                                    onTap = { offset ->
                                        onTap(offset)
                                    }
                                )
                            }
                        }
                        .pointerInput(currentTool) {
                            if (currentTool == AnnotationType.FREEHAND || currentTool == AnnotationType.HIGHLIGHT) {
                                awaitPointerEventScope {
                                    while (true) {
                                        val event = awaitPointerEvent()
                                        val position = event.changes.firstOrNull()?.position
                                        if (position != null) {
                                            event.changes.forEach { it.consume() }
                                            onDrag(position)
                                        }
                                    }
                                }
                            }
                        }
                ) {
                    val imageBitmap = bitmap.asImageBitmap()

                    // Calculate how to fit the bitmap in the canvas
                    val canvasWidth = size.width
                    val canvasHeight = size.height
                    val bitmapRatio = bitmap.width.toFloat() / bitmap.height.toFloat()
                    val canvasRatio = canvasWidth / canvasHeight

                    val drawWidth: Float
                    val drawHeight: Float
                    val drawOffsetX: Float
                    val drawOffsetY: Float

                    if (bitmapRatio > canvasRatio) {
                        drawWidth = canvasWidth
                        drawHeight = canvasWidth / bitmapRatio
                        drawOffsetX = 0f
                        drawOffsetY = (canvasHeight - drawHeight) / 2f
                    } else {
                        drawHeight = canvasHeight
                        drawWidth = canvasHeight * bitmapRatio
                        drawOffsetX = (canvasWidth - drawWidth) / 2f
                        drawOffsetY = 0f
                    }

                    // Draw the PDF page
                    drawImage(
                        image = imageBitmap,
                        dstOffset = IntOffset(drawOffsetX.toInt(), drawOffsetY.toInt()),
                        dstSize = IntSize(drawWidth.toInt(), drawHeight.toInt())
                    )

                    // Draw annotations
                    for (annotation in annotations) {
                        when (annotation.type) {
                            AnnotationType.HIGHLIGHT -> {
                                drawRect(
                                    color = Color(annotation.colorArgb.toULong()),
                                    topLeft = Offset(
                                        annotation.x + drawOffsetX,
                                        annotation.y + drawOffsetY
                                    ),
                                    size = androidx.compose.ui.geometry.Size(
                                        annotation.width,
                                        annotation.height
                                    ),
                                    alpha = 0.4f
                                )
                            }
                            AnnotationType.FREEHAND -> {
                                if (annotation.points.size >= 2) {
                                    val path = Path()
                                    val first = annotation.points.first().toOffset()
                                    path.moveTo(first.x + drawOffsetX, first.y + drawOffsetY)
                                    for (i in 1 until annotation.points.size) {
                                        val point = annotation.points[i].toOffset()
                                        path.lineTo(point.x + drawOffsetX, point.y + drawOffsetY)
                                    }
                                    drawPath(
                                        path = path,
                                        color = Color(annotation.colorArgb.toULong()),
                                        style = Stroke(width = annotation.strokeWidth)
                                    )
                                }
                            }
                            AnnotationType.TEXT_NOTE -> {
                                // Draw a note indicator
                                drawCircle(
                                    color = Color(annotation.colorArgb.toULong()),
                                    radius = 12f,
                                    center = Offset(
                                        annotation.x + drawOffsetX,
                                        annotation.y + drawOffsetY
                                    )
                                )
                                drawCircle(
                                    color = Color.White,
                                    radius = 8f,
                                    center = Offset(
                                        annotation.x + drawOffsetX,
                                        annotation.y + drawOffsetY
                                    )
                                )
                                drawCircle(
                                    color = Color(annotation.colorArgb.toULong()),
                                    radius = 4f,
                                    center = Offset(
                                        annotation.x + drawOffsetX,
                                        annotation.y + drawOffsetY
                                    )
                                )
                            }
                            AnnotationType.SIGNATURE -> {
                                if (annotation.points.size >= 2) {
                                    val path = Path()
                                    val first = annotation.points.first().toOffset()
                                    path.moveTo(
                                        first.x + annotation.x + drawOffsetX,
                                        first.y + annotation.y + drawOffsetY
                                    )
                                    for (i in 1 until annotation.points.size) {
                                        val point = annotation.points[i].toOffset()
                                        path.lineTo(
                                            point.x + annotation.x + drawOffsetX,
                                            point.y + annotation.y + drawOffsetY
                                        )
                                    }
                                    drawPath(
                                        path = path,
                                        color = Color(annotation.colorArgb.toULong()),
                                        style = Stroke(width = annotation.strokeWidth)
                                    )
                                }
                            }
                        }
                    }

                    // Draw current drawing path
                    if (isDrawing && currentDrawingPoints.size >= 2) {
                        when (currentTool) {
                            AnnotationType.FREEHAND -> {
                                val path = Path()
                                path.moveTo(currentDrawingPoints[0].x, currentDrawingPoints[0].y)
                                for (i in 1 until currentDrawingPoints.size) {
                                    path.lineTo(currentDrawingPoints[i].x, currentDrawingPoints[i].y)
                                }
                                drawPath(
                                    path = path,
                                    color = currentToolColor,
                                    style = Stroke(width = currentStrokeWidth)
                                )
                            }
                            AnnotationType.HIGHLIGHT -> {
                                val minX = currentDrawingPoints.minOf { it.x }
                                val maxX = currentDrawingPoints.maxOf { it.x }
                                val minY = currentDrawingPoints.minOf { it.y }
                                val maxY = currentDrawingPoints.maxOf { it.y }
                                drawRect(
                                    color = currentToolColor,
                                    topLeft = Offset(minX, minY),
                                    size = androidx.compose.ui.geometry.Size(
                                        maxX - minX,
                                        (maxY - minY).coerceAtLeast(30f)
                                    ),
                                    alpha = 0.4f
                                )
                            }
                            else -> {}
                        }
                    }
                }
            }
        } else {
            Text(
                text = "No page to display",
                style = MaterialTheme.typography.bodyLarge,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(16.dp)
            )
        }
    }
}
