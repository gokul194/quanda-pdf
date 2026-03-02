package com.quandapdf.app.ui.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.navigation.NavHostController
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import com.quandapdf.app.ui.screens.MainScreen
import com.quandapdf.app.ui.screens.PageManagementScreen
import com.quandapdf.app.viewmodel.AnnotationViewModel
import com.quandapdf.app.viewmodel.BookmarkViewModel
import com.quandapdf.app.viewmodel.PDFViewModel
import com.quandapdf.app.viewmodel.SignatureViewModel

object Routes {
    const val MAIN = "main"
    const val PAGE_MANAGEMENT = "page_management"
}

@Composable
fun AppNavigation(
    navController: NavHostController,
    pdfViewModel: PDFViewModel,
    annotationViewModel: AnnotationViewModel,
    bookmarkViewModel: BookmarkViewModel,
    signatureViewModel: SignatureViewModel,
    isDarkTheme: Boolean,
    onToggleDarkTheme: () -> Unit,
    onOpenPdf: () -> Unit,
    modifier: Modifier = Modifier
) {
    NavHost(
        navController = navController,
        startDestination = Routes.MAIN,
        modifier = modifier
    ) {
        composable(Routes.MAIN) {
            MainScreen(
                pdfViewModel = pdfViewModel,
                annotationViewModel = annotationViewModel,
                bookmarkViewModel = bookmarkViewModel,
                signatureViewModel = signatureViewModel,
                isDarkTheme = isDarkTheme,
                onToggleDarkTheme = onToggleDarkTheme,
                onOpenPdf = onOpenPdf,
                onNavigateToPageManagement = {
                    navController.navigate(Routes.PAGE_MANAGEMENT)
                }
            )
        }

        composable(Routes.PAGE_MANAGEMENT) {
            val pdfState by pdfViewModel.state.collectAsState()

            PageManagementScreen(
                pageCount = pdfState.pageCount,
                currentPage = pdfState.currentPage,
                rendererHelper = pdfViewModel.rendererHelper,
                onRotatePage = { pageIndex, degrees ->
                    pdfViewModel.rotatePage(pageIndex, degrees)
                },
                onDeletePage = { pageIndex ->
                    pdfViewModel.deletePage(pageIndex)
                },
                onPageSelected = { pageIndex ->
                    pdfViewModel.goToPage(pageIndex)
                },
                onBack = {
                    navController.popBackStack()
                }
            )
        }
    }
}
