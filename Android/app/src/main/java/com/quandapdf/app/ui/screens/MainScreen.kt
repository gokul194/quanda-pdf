package com.quandapdf.app.ui.screens

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Bookmark
import androidx.compose.material.icons.filled.BookmarkBorder
import androidx.compose.material.icons.filled.ChevronLeft
import androidx.compose.material.icons.filled.ChevronRight
import androidx.compose.material.icons.filled.DarkMode
import androidx.compose.material.icons.filled.Draw
import androidx.compose.material.icons.filled.FolderOpen
import androidx.compose.material.icons.filled.LightMode
import androidx.compose.material.icons.filled.Menu
import androidx.compose.material.icons.filled.MoreVert
import androidx.compose.material.icons.filled.Pages
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.Share
import androidx.compose.material.icons.filled.TextFields
import androidx.compose.material.icons.filled.ViewSidebar
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.BottomAppBar
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.quandapdf.app.model.AnnotationType
import com.quandapdf.app.ui.components.AnnotationToolbar
import com.quandapdf.app.ui.components.BookmarkList
import com.quandapdf.app.ui.components.PDFViewerComposable
import com.quandapdf.app.ui.components.SearchBar
import com.quandapdf.app.ui.components.SignatureDialog
import com.quandapdf.app.ui.components.ThumbnailSidebar
import com.quandapdf.app.viewmodel.AnnotationViewModel
import com.quandapdf.app.viewmodel.BookmarkViewModel
import com.quandapdf.app.viewmodel.PDFViewModel
import com.quandapdf.app.viewmodel.SignatureViewModel
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun MainScreen(
    pdfViewModel: PDFViewModel,
    annotationViewModel: AnnotationViewModel,
    bookmarkViewModel: BookmarkViewModel,
    signatureViewModel: SignatureViewModel,
    isDarkTheme: Boolean,
    onToggleDarkTheme: () -> Unit,
    onOpenPdf: () -> Unit,
    onNavigateToPageManagement: () -> Unit,
    modifier: Modifier = Modifier
) {
    val pdfState by pdfViewModel.state.collectAsState()
    val annotationState by annotationViewModel.state.collectAsState()
    val bookmarkState by bookmarkViewModel.state.collectAsState()
    val signatureState by signatureViewModel.state.collectAsState()

    val snackbarHostState = remember { SnackbarHostState() }
    val scope = rememberCoroutineScope()

    var showSearch by remember { mutableStateOf(false) }
    var showThumbnails by remember { mutableStateOf(false) }
    var showBookmarks by remember { mutableStateOf(false) }
    var showAnnotationToolbar by remember { mutableStateOf(false) }
    var showGoToPageDialog by remember { mutableStateOf(false) }
    var showOcrResult by remember { mutableStateOf(false) }
    var showOverflowMenu by remember { mutableStateOf(false) }
    var showNoteInputDialog by remember { mutableStateOf(false) }
    var noteText by remember { mutableStateOf("") }

    val pdfUri = pdfState.pdfUri?.toString() ?: ""
    val currentPage = pdfState.currentPage
    val isBookmarked = bookmarkViewModel.isPageBookmarked(pdfUri, currentPage)

    val pageAnnotations = annotationViewModel.getAnnotationsForPage(pdfUri, currentPage)

    // Show errors as snackbar
    LaunchedEffect(pdfState.error) {
        pdfState.error?.let { error ->
            snackbarHostState.showSnackbar(error)
            pdfViewModel.clearError()
        }
    }

    // Show OCR results
    LaunchedEffect(pdfState.ocrText) {
        if (pdfState.ocrText != null && !pdfState.isOcrProcessing) {
            showOcrResult = true
        }
    }

    // Handle note dialog from annotation
    LaunchedEffect(annotationState.showNoteDialog) {
        if (annotationState.showNoteDialog) {
            noteText = ""
            showNoteInputDialog = true
        }
    }

    // Handle signature dialog
    if (signatureState.showSignatureDialog) {
        SignatureDialog(
            savedSignatures = signatureState.savedSignatures,
            paths = signatureState.currentPaths,
            currentPath = signatureState.currentPath,
            strokeColor = signatureState.strokeColor,
            strokeWidth = signatureState.strokeWidth,
            onDrawStart = signatureViewModel::onDrawStart,
            onDrawMove = signatureViewModel::onDrawMove,
            onDrawEnd = signatureViewModel::onDrawEnd,
            onClear = signatureViewModel::clearCanvas,
            onUndo = signatureViewModel::undoLastStroke,
            onCanvasSizeChanged = signatureViewModel::setCanvasSize,
            onSaveSignature = { name ->
                signatureViewModel.saveCurrentSignature(name)
                // After saving, auto-select for placement
                val latestSignatures = signatureViewModel.state.value.savedSignatures
                if (latestSignatures.isNotEmpty()) {
                    signatureViewModel.selectSignatureForPlacement(latestSignatures.last())
                }
            },
            onSelectSignature = signatureViewModel::selectSignatureForPlacement,
            onDeleteSignature = signatureViewModel::deleteSignature,
            onDismiss = signatureViewModel::dismissSignatureDialog
        )
    }

    // Bookmarks bottom sheet
    if (showBookmarks) {
        val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
        ModalBottomSheet(
            onDismissRequest = { showBookmarks = false },
            sheetState = sheetState
        ) {
            val pdfBookmarks = bookmarkViewModel.getBookmarksForPdf(pdfUri)
            BookmarkList(
                bookmarks = pdfBookmarks,
                currentPage = currentPage,
                pdfUri = pdfUri,
                showAddDialog = bookmarkState.showAddDialog,
                onBookmarkClick = { bookmark ->
                    pdfViewModel.goToPage(bookmark.pageIndex)
                    showBookmarks = false
                },
                onDeleteBookmark = bookmarkViewModel::removeBookmark,
                onAddBookmark = { name ->
                    bookmarkViewModel.addBookmark(pdfUri, currentPage, name)
                },
                onShowAddDialog = bookmarkViewModel::showAddBookmarkDialog,
                onDismissAddDialog = bookmarkViewModel::dismissAddBookmarkDialog,
                onClose = { showBookmarks = false },
                modifier = Modifier.height(500.dp)
            )
        }
    }

    Scaffold(
        modifier = modifier,
        snackbarHost = { SnackbarHost(snackbarHostState) },
        topBar = {
            if (pdfState.isLoaded) {
                TopAppBar(
                    title = {
                        Column {
                            Text(
                                text = pdfState.fileName,
                                style = MaterialTheme.typography.titleSmall,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                            Text(
                                text = "Page ${currentPage + 1} of ${pdfState.pageCount}  |  ${pdfState.fileSize}",
                                style = MaterialTheme.typography.labelSmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    },
                    navigationIcon = {
                        IconButton(onClick = onOpenPdf) {
                            Icon(Icons.Default.FolderOpen, contentDescription = "Open PDF")
                        }
                    },
                    actions = {
                        IconButton(onClick = { showSearch = !showSearch }) {
                            Icon(Icons.Default.Search, contentDescription = "Search")
                        }

                        IconButton(onClick = {
                            bookmarkViewModel.toggleBookmark(
                                pdfUri, currentPage,
                                "Page ${currentPage + 1}"
                            )
                        }) {
                            Icon(
                                imageVector = if (isBookmarked) Icons.Default.Bookmark
                                else Icons.Default.BookmarkBorder,
                                contentDescription = if (isBookmarked) "Remove bookmark"
                                else "Add bookmark",
                                tint = if (isBookmarked) MaterialTheme.colorScheme.primary
                                else MaterialTheme.colorScheme.onSurface
                            )
                        }

                        // Overflow menu
                        Box {
                            IconButton(onClick = { showOverflowMenu = true }) {
                                Icon(Icons.Default.MoreVert, contentDescription = "More options")
                            }

                            DropdownMenu(
                                expanded = showOverflowMenu,
                                onDismissRequest = { showOverflowMenu = false }
                            ) {
                                DropdownMenuItem(
                                    text = { Text("Bookmarks") },
                                    onClick = {
                                        showOverflowMenu = false
                                        showBookmarks = true
                                    },
                                    leadingIcon = {
                                        Icon(Icons.Default.Bookmark, contentDescription = null)
                                    }
                                )
                                DropdownMenuItem(
                                    text = { Text("OCR This Page") },
                                    onClick = {
                                        showOverflowMenu = false
                                        pdfViewModel.performOcr()
                                    },
                                    leadingIcon = {
                                        Icon(Icons.Default.TextFields, contentDescription = null)
                                    }
                                )
                                DropdownMenuItem(
                                    text = { Text("Page Management") },
                                    onClick = {
                                        showOverflowMenu = false
                                        onNavigateToPageManagement()
                                    },
                                    leadingIcon = {
                                        Icon(Icons.Default.Pages, contentDescription = null)
                                    }
                                )
                                DropdownMenuItem(
                                    text = { Text("Go to Page") },
                                    onClick = {
                                        showOverflowMenu = false
                                        showGoToPageDialog = true
                                    },
                                    leadingIcon = {
                                        Icon(Icons.Default.Menu, contentDescription = null)
                                    }
                                )
                                DropdownMenuItem(
                                    text = { Text("Share PDF") },
                                    onClick = {
                                        showOverflowMenu = false
                                        pdfViewModel.sharePdf()
                                    },
                                    leadingIcon = {
                                        Icon(Icons.Default.Share, contentDescription = null)
                                    }
                                )
                                DropdownMenuItem(
                                    text = {
                                        Text(if (isDarkTheme) "Light Mode" else "Dark Mode")
                                    },
                                    onClick = {
                                        showOverflowMenu = false
                                        onToggleDarkTheme()
                                    },
                                    leadingIcon = {
                                        Icon(
                                            if (isDarkTheme) Icons.Default.LightMode
                                            else Icons.Default.DarkMode,
                                            contentDescription = null
                                        )
                                    }
                                )
                            }
                        }
                    },
                    colors = TopAppBarDefaults.topAppBarColors(
                        containerColor = MaterialTheme.colorScheme.surface
                    )
                )
            }
        },
        bottomBar = {
            if (pdfState.isLoaded) {
                if (showAnnotationToolbar) {
                    AnnotationToolbar(
                        currentTool = annotationState.currentTool,
                        currentColor = annotationState.currentColor,
                        currentStrokeWidth = annotationState.currentStrokeWidth,
                        onToolSelected = { tool ->
                            if (tool == null) {
                                showAnnotationToolbar = false
                            }
                            annotationViewModel.selectTool(tool)
                        },
                        onColorSelected = annotationViewModel::setColor,
                        onStrokeWidthChanged = annotationViewModel::setStrokeWidth,
                        onUndo = annotationViewModel::undoLastAnnotation
                    )
                } else {
                    BottomAppBar(
                        containerColor = MaterialTheme.colorScheme.surface
                    ) {
                        // Previous page
                        IconButton(
                            onClick = { pdfViewModel.previousPage() },
                            enabled = currentPage > 0
                        ) {
                            Icon(Icons.Default.ChevronLeft, contentDescription = "Previous page")
                        }

                        // Page indicator
                        TextButton(
                            onClick = { showGoToPageDialog = true }
                        ) {
                            Text(
                                "${currentPage + 1} / ${pdfState.pageCount}",
                                style = MaterialTheme.typography.titleMedium
                            )
                        }

                        // Next page
                        IconButton(
                            onClick = { pdfViewModel.nextPage() },
                            enabled = currentPage < pdfState.pageCount - 1
                        ) {
                            Icon(Icons.Default.ChevronRight, contentDescription = "Next page")
                        }

                        Spacer(modifier = Modifier.weight(1f))

                        // Thumbnails toggle
                        IconButton(onClick = { showThumbnails = !showThumbnails }) {
                            Icon(
                                Icons.Default.ViewSidebar,
                                contentDescription = "Thumbnails",
                                tint = if (showThumbnails) MaterialTheme.colorScheme.primary
                                else MaterialTheme.colorScheme.onSurface
                            )
                        }

                        // Annotation toolbar toggle
                        IconButton(onClick = {
                            showAnnotationToolbar = true
                            annotationViewModel.selectTool(AnnotationType.FREEHAND)
                        }) {
                            Icon(Icons.Default.Draw, contentDescription = "Annotate")
                        }

                        // Signature
                        IconButton(onClick = {
                            signatureViewModel.showSignatureDialog()
                        }) {
                            Icon(
                                Icons.Default.Draw,
                                contentDescription = "Signature"
                            )
                        }
                    }
                }
            }
        }
    ) { paddingValues ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues)
        ) {
            if (!pdfState.isLoaded) {
                WelcomeScreen(onOpenPdf = onOpenPdf)
            } else {
                Row(modifier = Modifier.fillMaxSize()) {
                    // Thumbnail sidebar
                    AnimatedVisibility(visible = showThumbnails) {
                        ThumbnailSidebar(
                            pageCount = pdfState.pageCount,
                            currentPage = currentPage,
                            rendererHelper = pdfViewModel.rendererHelper,
                            onPageSelected = { pageIndex ->
                                pdfViewModel.goToPage(pageIndex)
                            }
                        )
                    }

                    // Main PDF viewer
                    Box(modifier = Modifier.weight(1f)) {
                        PDFViewerComposable(
                            bitmap = pdfState.currentPageBitmap,
                            isLoading = pdfState.isLoading,
                            zoom = pdfState.zoom,
                            offsetX = pdfState.offsetX,
                            offsetY = pdfState.offsetY,
                            annotations = pageAnnotations,
                            currentDrawingPoints = annotationState.currentDrawingPoints,
                            isDrawing = annotationState.isDrawing,
                            currentToolColor = annotationState.currentColor,
                            currentStrokeWidth = annotationState.currentStrokeWidth,
                            currentTool = annotationState.currentTool,
                            onZoomChange = { zoom, offX, offY ->
                                pdfViewModel.updateZoom(zoom, offX, offY)
                            },
                            onTap = { offset ->
                                if (annotationState.currentTool == AnnotationType.TEXT_NOTE) {
                                    annotationViewModel.onDrawStart(offset)
                                } else if (signatureState.isPlacingSignature) {
                                    signatureState.selectedSignature?.let { sig ->
                                        annotationViewModel.addSignatureAnnotation(
                                            pdfUri, currentPage, sig,
                                            offset.x, offset.y
                                        )
                                        signatureViewModel.cancelPlacement()
                                        scope.launch {
                                            snackbarHostState.showSnackbar("Signature placed")
                                        }
                                    }
                                }
                            },
                            onDragStart = { offset ->
                                if (annotationState.currentTool == AnnotationType.FREEHAND ||
                                    annotationState.currentTool == AnnotationType.HIGHLIGHT
                                ) {
                                    annotationViewModel.onDrawStart(offset)
                                }
                            },
                            onDrag = { offset ->
                                annotationViewModel.onDrawMove(offset)
                            },
                            onDragEnd = {
                                annotationViewModel.onDrawEnd(pdfUri, currentPage)
                            }
                        )

                        // Signature placement indicator
                        if (signatureState.isPlacingSignature) {
                            Text(
                                text = "Tap where you want to place the signature",
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onPrimary,
                                modifier = Modifier
                                    .align(Alignment.TopCenter)
                                    .padding(top = 8.dp)
                                    .padding(horizontal = 16.dp, vertical = 8.dp)
                            )
                        }

                        // Search bar overlay
                        androidx.compose.animation.AnimatedVisibility(
                            visible = showSearch,
                            enter = slideInVertically(),
                            exit = slideOutVertically()
                        ) {
                            SearchBar(
                                searchQuery = pdfState.searchQuery,
                                searchResults = pdfState.searchResults,
                                currentSearchResultIndex = pdfState.currentSearchResultIndex,
                                onSearchQueryChanged = { },
                                onSearch = { query -> pdfViewModel.searchText(query) },
                                onNextResult = { pdfViewModel.nextSearchResult() },
                                onPreviousResult = { pdfViewModel.previousSearchResult() },
                                onClose = {
                                    showSearch = false
                                    pdfViewModel.searchText("")
                                }
                            )
                        }

                        // OCR processing indicator
                        if (pdfState.isOcrProcessing) {
                            Box(
                                modifier = Modifier.fillMaxSize(),
                                contentAlignment = Alignment.Center
                            ) {
                                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                    androidx.compose.material3.CircularProgressIndicator()
                                    Spacer(modifier = Modifier.height(8.dp))
                                    Text(
                                        "Processing OCR...",
                                        style = MaterialTheme.typography.bodyMedium
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Go to page dialog
    if (showGoToPageDialog) {
        var pageInput by remember { mutableStateOf("") }
        var inputError by remember { mutableStateOf(false) }

        AlertDialog(
            onDismissRequest = { showGoToPageDialog = false },
            title = { Text("Go to Page") },
            text = {
                Column {
                    Text(
                        text = "Enter page number (1 - ${pdfState.pageCount})",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(modifier = Modifier.height(8.dp))
                    OutlinedTextField(
                        value = pageInput,
                        onValueChange = {
                            pageInput = it
                            inputError = false
                        },
                        label = { Text("Page number") },
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                        singleLine = true,
                        isError = inputError,
                        modifier = Modifier.fillMaxWidth()
                    )
                    if (inputError) {
                        Text(
                            text = "Invalid page number",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.error
                        )
                    }
                }
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        val page = pageInput.toIntOrNull()
                        if (page != null && page in 1..pdfState.pageCount) {
                            pdfViewModel.goToPage(page - 1)
                            showGoToPageDialog = false
                        } else {
                            inputError = true
                        }
                    }
                ) {
                    Text("Go")
                }
            },
            dismissButton = {
                TextButton(onClick = { showGoToPageDialog = false }) {
                    Text("Cancel")
                }
            }
        )
    }

    // Note input dialog
    if (showNoteInputDialog) {
        AlertDialog(
            onDismissRequest = {
                showNoteInputDialog = false
                annotationViewModel.dismissNoteDialog()
            },
            title = { Text("Add Note") },
            text = {
                OutlinedTextField(
                    value = noteText,
                    onValueChange = { noteText = it },
                    label = { Text("Enter your note") },
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(120.dp),
                    maxLines = 5
                )
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        if (noteText.isNotBlank()) {
                            annotationViewModel.addTextNote(pdfUri, currentPage, noteText)
                            showNoteInputDialog = false
                            noteText = ""
                        }
                    }
                ) {
                    Text("Add")
                }
            },
            dismissButton = {
                TextButton(
                    onClick = {
                        showNoteInputDialog = false
                        annotationViewModel.dismissNoteDialog()
                        noteText = ""
                    }
                ) {
                    Text("Cancel")
                }
            }
        )
    }

    // OCR result dialog
    if (showOcrResult && pdfState.ocrText != null) {
        AlertDialog(
            onDismissRequest = {
                showOcrResult = false
                pdfViewModel.clearOcrText()
            },
            title = { Text("OCR Result - Page ${currentPage + 1}") },
            text = {
                Column {
                    Text(
                        text = pdfState.ocrText ?: "",
                        style = MaterialTheme.typography.bodyMedium,
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(300.dp)
                            .padding(8.dp)
                    )
                }
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        showOcrResult = false
                        pdfViewModel.clearOcrText()
                    }
                ) {
                    Text("Close")
                }
            }
        )
    }
}
