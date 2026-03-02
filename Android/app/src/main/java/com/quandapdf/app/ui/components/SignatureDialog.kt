package com.quandapdf.app.ui.components

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.Draw
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Divider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import com.quandapdf.app.model.SignatureData

@Composable
fun SignatureDialog(
    savedSignatures: List<SignatureData>,
    paths: List<List<Offset>>,
    currentPath: List<Offset>,
    strokeColor: Color,
    strokeWidth: Float,
    onDrawStart: (Offset) -> Unit,
    onDrawMove: (Offset) -> Unit,
    onDrawEnd: () -> Unit,
    onClear: () -> Unit,
    onUndo: () -> Unit,
    onCanvasSizeChanged: (Float, Float) -> Unit,
    onSaveSignature: (String) -> Unit,
    onSelectSignature: (SignatureData) -> Unit,
    onDeleteSignature: (String) -> Unit,
    onDismiss: () -> Unit,
    modifier: Modifier = Modifier
) {
    var signatureName by remember { mutableStateOf("My Signature") }
    var isCreatingNew by remember { mutableStateOf(savedSignatures.isEmpty()) }

    Dialog(
        onDismissRequest = onDismiss,
        properties = DialogProperties(
            usePlatformDefaultWidth = false,
            dismissOnClickOutside = true
        )
    ) {
        Surface(
            modifier = modifier
                .fillMaxWidth()
                .padding(16.dp),
            shape = RoundedCornerShape(16.dp),
            color = MaterialTheme.colorScheme.surface,
            shadowElevation = 8.dp
        ) {
            Column(
                modifier = Modifier.padding(16.dp)
            ) {
                Text(
                    text = "Signature",
                    style = MaterialTheme.typography.headlineSmall,
                    color = MaterialTheme.colorScheme.onSurface
                )

                Spacer(modifier = Modifier.height(16.dp))

                // Saved signatures section
                if (savedSignatures.isNotEmpty() && !isCreatingNew) {
                    Text(
                        text = "Saved Signatures",
                        style = MaterialTheme.typography.titleSmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )

                    Spacer(modifier = Modifier.height(8.dp))

                    LazyRow(
                        contentPadding = PaddingValues(horizontal = 4.dp),
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        items(
                            items = savedSignatures,
                            key = { it.id }
                        ) { signature ->
                            SavedSignatureCard(
                                signature = signature,
                                onSelect = { onSelectSignature(signature) },
                                onDelete = { onDeleteSignature(signature.id) }
                            )
                        }
                    }

                    Spacer(modifier = Modifier.height(16.dp))
                    Divider()
                    Spacer(modifier = Modifier.height(16.dp))

                    OutlinedButton(
                        onClick = { isCreatingNew = true },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Icon(Icons.Default.Draw, contentDescription = null)
                        Spacer(modifier = Modifier.width(8.dp))
                        Text("Create New Signature")
                    }
                }

                // Create new signature section
                if (isCreatingNew) {
                    if (savedSignatures.isNotEmpty()) {
                        TextButton(
                            onClick = { isCreatingNew = false }
                        ) {
                            Text("Back to saved signatures")
                        }
                        Spacer(modifier = Modifier.height(8.dp))
                    }

                    SignatureCanvas(
                        paths = paths,
                        currentPath = currentPath,
                        strokeColor = strokeColor,
                        strokeWidth = strokeWidth,
                        onDrawStart = onDrawStart,
                        onDrawMove = onDrawMove,
                        onDrawEnd = onDrawEnd,
                        onClear = onClear,
                        onUndo = onUndo,
                        onCanvasSizeChanged = onCanvasSizeChanged
                    )

                    Spacer(modifier = Modifier.height(12.dp))

                    OutlinedTextField(
                        value = signatureName,
                        onValueChange = { signatureName = it },
                        label = { Text("Signature name") },
                        singleLine = true,
                        modifier = Modifier.fillMaxWidth()
                    )

                    Spacer(modifier = Modifier.height(16.dp))

                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.End
                    ) {
                        TextButton(onClick = onDismiss) {
                            Text("Cancel")
                        }

                        Spacer(modifier = Modifier.width(8.dp))

                        Button(
                            onClick = { onSaveSignature(signatureName) },
                            enabled = paths.isNotEmpty()
                        ) {
                            Icon(Icons.Default.Check, contentDescription = null)
                            Spacer(modifier = Modifier.width(8.dp))
                            Text("Save & Place")
                        }
                    }
                }

                if (!isCreatingNew && savedSignatures.isEmpty()) {
                    isCreatingNew = true
                }
            }
        }
    }
}

@Composable
private fun SavedSignatureCard(
    signature: SignatureData,
    onSelect: () -> Unit,
    onDelete: () -> Unit
) {
    Card(
        modifier = Modifier
            .width(160.dp)
            .clickable(onClick = onSelect),
        shape = RoundedCornerShape(8.dp),
        colors = CardDefaults.cardColors(
            containerColor = MaterialTheme.colorScheme.surfaceVariant
        ),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Column(
            modifier = Modifier.padding(8.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = signature.name,
                    style = MaterialTheme.typography.labelMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    maxLines = 1
                )

                IconButton(
                    onClick = onDelete,
                    modifier = Modifier.padding(0.dp)
                ) {
                    Icon(
                        imageVector = Icons.Default.Delete,
                        contentDescription = "Delete",
                        tint = MaterialTheme.colorScheme.error,
                        modifier = Modifier.padding(0.dp)
                    )
                }
            }

            // Mini preview of signature paths
            SignaturePreview(
                signature = signature,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(60.dp)
            )
        }
    }
}

@Composable
private fun SignaturePreview(
    signature: SignatureData,
    modifier: Modifier = Modifier
) {
    androidx.compose.foundation.Canvas(modifier = modifier) {
        val scaleX = if (signature.width > 0) size.width / signature.width else 1f
        val scaleY = if (signature.height > 0) size.height / signature.height else 1f
        val scale = minOf(scaleX, scaleY)

        for (path in signature.paths) {
            if (path.size >= 2) {
                val drawPath = androidx.compose.ui.graphics.Path()
                val first = path[0].toOffset()
                drawPath.moveTo(first.x * scale, first.y * scale)
                for (i in 1 until path.size) {
                    val point = path[i].toOffset()
                    drawPath.lineTo(point.x * scale, point.y * scale)
                }
                drawPath(
                    path = drawPath,
                    color = Color(signature.colorArgb.toULong()),
                    style = androidx.compose.ui.graphics.drawscope.Stroke(
                        width = signature.strokeWidth * scale,
                        cap = androidx.compose.ui.graphics.StrokeCap.Round,
                        join = androidx.compose.ui.graphics.StrokeJoin.Round
                    )
                )
            }
        }
    }
}
