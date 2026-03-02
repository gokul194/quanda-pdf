package com.quandapdf.app

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.navigation.compose.rememberNavController
import com.quandapdf.app.ui.navigation.AppNavigation
import com.quandapdf.app.ui.theme.QuandaPDFTheme
import com.quandapdf.app.viewmodel.AnnotationViewModel
import com.quandapdf.app.viewmodel.BookmarkViewModel
import com.quandapdf.app.viewmodel.PDFViewModel
import com.quandapdf.app.viewmodel.SignatureViewModel

class MainActivity : ComponentActivity() {

    private var pendingPdfUri: Uri? = null
    private var onPdfSelected: ((Uri) -> Unit)? = null

    private val pdfPickerLauncher = registerForActivityResult(
        ActivityResultContracts.OpenDocument()
    ) { uri: Uri? ->
        uri?.let { selectedUri ->
            // Take persistable read permission
            try {
                contentResolver.takePersistableUriPermission(
                    selectedUri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION
                )
            } catch (_: SecurityException) {
                // Permission may not be persistable; continue anyway
            }
            onPdfSelected?.invoke(selectedUri)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()

        // Check if opened via intent (e.g., opening a PDF file)
        handleIntent(intent)

        setContent {
            var isDarkThemeOverride by rememberSaveable { mutableStateOf<Boolean?>(null) }
            val systemDarkTheme = isSystemInDarkTheme()
            val effectiveDarkTheme = isDarkThemeOverride ?: systemDarkTheme

            QuandaPDFTheme(darkTheme = effectiveDarkTheme) {
                val navController = rememberNavController()
                val pdfViewModel: PDFViewModel = viewModel()
                val annotationViewModel: AnnotationViewModel = viewModel()
                val bookmarkViewModel: BookmarkViewModel = viewModel()
                val signatureViewModel: SignatureViewModel = viewModel()

                // Handle pending PDF URI from intent
                pendingPdfUri?.let { uri ->
                    pdfViewModel.openPdf(uri)
                    pendingPdfUri = null
                }

                // Set up the callback for PDF picker
                onPdfSelected = { uri ->
                    pdfViewModel.openPdf(uri)
                }

                AppNavigation(
                    navController = navController,
                    pdfViewModel = pdfViewModel,
                    annotationViewModel = annotationViewModel,
                    bookmarkViewModel = bookmarkViewModel,
                    signatureViewModel = signatureViewModel,
                    isDarkTheme = effectiveDarkTheme,
                    onToggleDarkTheme = {
                        isDarkThemeOverride = !effectiveDarkTheme
                    },
                    onOpenPdf = {
                        pdfPickerLauncher.launch(arrayOf("application/pdf"))
                    },
                    modifier = Modifier.fillMaxSize()
                )
            }
        }
    }

    override fun onNewIntent(intent: Intent?) {
        super.onNewIntent(intent)
        intent?.let { handleIntent(it) }
    }

    private fun handleIntent(intent: Intent) {
        when (intent.action) {
            Intent.ACTION_VIEW -> {
                intent.data?.let { uri ->
                    pendingPdfUri = uri
                }
            }
        }
    }
}
