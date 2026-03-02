package com.quandapdf.app.ui.components

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.BorderColor
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Draw
import androidx.compose.material.icons.filled.FormatColorFill
import androidx.compose.material.icons.filled.NoteAdd
import androidx.compose.material.icons.filled.Undo
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import com.quandapdf.app.model.AnnotationType
import com.quandapdf.app.ui.theme.FreehandBlack
import com.quandapdf.app.ui.theme.FreehandBlue
import com.quandapdf.app.ui.theme.FreehandGreen
import com.quandapdf.app.ui.theme.FreehandPurple
import com.quandapdf.app.ui.theme.FreehandRed
import com.quandapdf.app.ui.theme.HighlightBlue
import com.quandapdf.app.ui.theme.HighlightGreen
import com.quandapdf.app.ui.theme.HighlightOrange
import com.quandapdf.app.ui.theme.HighlightPink
import com.quandapdf.app.ui.theme.HighlightYellow

@Composable
fun AnnotationToolbar(
    currentTool: AnnotationType?,
    currentColor: Color,
    currentStrokeWidth: Float,
    onToolSelected: (AnnotationType?) -> Unit,
    onColorSelected: (Color) -> Unit,
    onStrokeWidthChanged: (Float) -> Unit,
    onUndo: () -> Unit,
    modifier: Modifier = Modifier
) {
    var showColorPicker by remember { mutableStateOf(false) }
    var showStrokeSlider by remember { mutableStateOf(false) }

    Surface(
        modifier = modifier.fillMaxWidth(),
        color = MaterialTheme.colorScheme.surfaceVariant,
        shadowElevation = 4.dp,
        shape = RoundedCornerShape(topStart = 12.dp, topEnd = 12.dp)
    ) {
        Column(
            modifier = Modifier.padding(8.dp)
        ) {
            // Main tool row
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceEvenly,
                verticalAlignment = Alignment.CenterVertically
            ) {
                // Highlight tool
                ToolButton(
                    icon = Icons.Default.FormatColorFill,
                    label = "Highlight",
                    isSelected = currentTool == AnnotationType.HIGHLIGHT,
                    onClick = {
                        onToolSelected(
                            if (currentTool == AnnotationType.HIGHLIGHT) null
                            else AnnotationType.HIGHLIGHT
                        )
                    }
                )

                // Freehand tool
                ToolButton(
                    icon = Icons.Default.Draw,
                    label = "Draw",
                    isSelected = currentTool == AnnotationType.FREEHAND,
                    onClick = {
                        onToolSelected(
                            if (currentTool == AnnotationType.FREEHAND) null
                            else AnnotationType.FREEHAND
                        )
                    }
                )

                // Text note tool
                ToolButton(
                    icon = Icons.Default.NoteAdd,
                    label = "Note",
                    isSelected = currentTool == AnnotationType.TEXT_NOTE,
                    onClick = {
                        onToolSelected(
                            if (currentTool == AnnotationType.TEXT_NOTE) null
                            else AnnotationType.TEXT_NOTE
                        )
                    }
                )

                // Color picker toggle
                IconButton(onClick = { showColorPicker = !showColorPicker }) {
                    Box(
                        modifier = Modifier
                            .size(28.dp)
                            .clip(CircleShape)
                            .background(currentColor)
                            .border(2.dp, MaterialTheme.colorScheme.outline, CircleShape)
                    )
                }

                // Stroke width toggle
                IconButton(onClick = { showStrokeSlider = !showStrokeSlider }) {
                    Icon(
                        imageVector = Icons.Default.BorderColor,
                        contentDescription = "Stroke width",
                        tint = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }

                // Undo
                IconButton(onClick = onUndo) {
                    Icon(
                        imageVector = Icons.Default.Undo,
                        contentDescription = "Undo",
                        tint = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }

                // Close toolbar
                IconButton(onClick = { onToolSelected(null) }) {
                    Icon(
                        imageVector = Icons.Default.Close,
                        contentDescription = "Close",
                        tint = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }

            // Color picker row
            AnimatedVisibility(visible = showColorPicker) {
                Column(modifier = Modifier.padding(top = 8.dp)) {
                    Text(
                        text = if (currentTool == AnnotationType.HIGHLIGHT) "Highlight Color" else "Drawing Color",
                        style = MaterialTheme.typography.labelMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.padding(start = 8.dp, bottom = 4.dp)
                    )
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceEvenly
                    ) {
                        val colors = if (currentTool == AnnotationType.HIGHLIGHT) {
                            listOf(
                                HighlightYellow,
                                HighlightGreen,
                                HighlightBlue,
                                HighlightPink,
                                HighlightOrange
                            )
                        } else {
                            listOf(
                                FreehandBlack,
                                FreehandRed,
                                FreehandBlue,
                                FreehandGreen,
                                FreehandPurple
                            )
                        }

                        colors.forEach { color ->
                            Box(
                                modifier = Modifier
                                    .size(36.dp)
                                    .clip(CircleShape)
                                    .background(color)
                                    .border(
                                        width = if (color == currentColor) 3.dp else 1.dp,
                                        color = if (color == currentColor) {
                                            MaterialTheme.colorScheme.primary
                                        } else {
                                            MaterialTheme.colorScheme.outline
                                        },
                                        shape = CircleShape
                                    )
                                    .clickable { onColorSelected(color) }
                            )
                        }
                    }
                }
            }

            // Stroke width slider
            AnimatedVisibility(visible = showStrokeSlider) {
                Column(modifier = Modifier.padding(top = 8.dp, start = 16.dp, end = 16.dp)) {
                    Text(
                        text = "Stroke Width: ${currentStrokeWidth.toInt()}",
                        style = MaterialTheme.typography.labelMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(modifier = Modifier.height(4.dp))
                    Slider(
                        value = currentStrokeWidth,
                        onValueChange = onStrokeWidthChanged,
                        valueRange = 1f..20f,
                        steps = 18
                    )
                }
            }
        }
    }
}

@Composable
private fun ToolButton(
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    label: String,
    isSelected: Boolean,
    onClick: () -> Unit
) {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = Modifier.clickable(onClick = onClick)
    ) {
        Box(
            modifier = Modifier
                .size(40.dp)
                .clip(CircleShape)
                .background(
                    if (isSelected) MaterialTheme.colorScheme.primaryContainer
                    else Color.Transparent
                ),
            contentAlignment = Alignment.Center
        ) {
            Icon(
                imageVector = icon,
                contentDescription = label,
                tint = if (isSelected) {
                    MaterialTheme.colorScheme.onPrimaryContainer
                } else {
                    MaterialTheme.colorScheme.onSurfaceVariant
                },
                modifier = Modifier.size(24.dp)
            )
        }
        Spacer(modifier = Modifier.height(2.dp))
        Text(
            text = label,
            style = MaterialTheme.typography.labelSmall,
            color = if (isSelected) {
                MaterialTheme.colorScheme.primary
            } else {
                MaterialTheme.colorScheme.onSurfaceVariant
            }
        )
    }
}
