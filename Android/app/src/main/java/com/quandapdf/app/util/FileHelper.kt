package com.quandapdf.app.util

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Matrix
import android.graphics.pdf.PdfDocument
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import android.os.ParcelFileDescriptor
import androidx.core.content.FileProvider
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File
import java.io.FileOutputStream

object FileHelper {

    fun getFileNameFromUri(context: Context, uri: Uri): String {
        var name = "document.pdf"
        try {
            context.contentResolver.query(uri, null, null, null, null)?.use { cursor ->
                val nameIndex = cursor.getColumnIndex(android.provider.OpenableColumns.DISPLAY_NAME)
                if (nameIndex >= 0 && cursor.moveToFirst()) {
                    name = cursor.getString(nameIndex) ?: name
                }
            }
        } catch (_: Exception) {}
        return name
    }

    fun getFileSizeFromUri(context: Context, uri: Uri): Long {
        var size = 0L
        try {
            context.contentResolver.query(uri, null, null, null, null)?.use { cursor ->
                val sizeIndex = cursor.getColumnIndex(android.provider.OpenableColumns.SIZE)
                if (sizeIndex >= 0 && cursor.moveToFirst()) {
                    size = cursor.getLong(sizeIndex)
                }
            }
        } catch (_: Exception) {}
        return size
    }

    fun sharePdf(context: Context, uri: Uri) {
        try {
            val fileName = getFileNameFromUri(context, uri)
            val tempFile = File(context.cacheDir, "share_$fileName")

            context.contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(tempFile).use { output ->
                    input.copyTo(output)
                }
            }

            val shareUri = FileProvider.getUriForFile(
                context,
                "${context.packageName}.fileprovider",
                tempFile
            )

            val shareIntent = Intent(Intent.ACTION_SEND).apply {
                type = "application/pdf"
                putExtra(Intent.EXTRA_STREAM, shareUri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }

            context.startActivity(Intent.createChooser(shareIntent, "Share PDF"))
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    fun exportPdf(context: Context, uri: Uri) {
        try {
            val shareIntent = Intent(Intent.ACTION_SEND).apply {
                type = "application/pdf"
                putExtra(Intent.EXTRA_STREAM, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            context.startActivity(Intent.createChooser(shareIntent, "Export PDF"))
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    suspend fun rotatePage(
        context: Context,
        sourceUri: Uri,
        pageIndex: Int,
        degrees: Float
    ): Result<Uri> = withContext(Dispatchers.IO) {
        try {
            val inputFile = copyUriToFile(context, sourceUri)
            val inputFd = ParcelFileDescriptor.open(inputFile, ParcelFileDescriptor.MODE_READ_ONLY)
            val renderer = PdfRenderer(inputFd)

            val pdfDocument = PdfDocument()

            for (i in 0 until renderer.pageCount) {
                val srcPage = renderer.openPage(i)
                val srcWidth = srcPage.width
                val srcHeight = srcPage.height

                val pageWidth: Int
                val pageHeight: Int
                if (i == pageIndex && (degrees == 90f || degrees == 270f)) {
                    pageWidth = srcHeight
                    pageHeight = srcWidth
                } else {
                    pageWidth = srcWidth
                    pageHeight = srcHeight
                }

                val pageInfo = PdfDocument.PageInfo.Builder(pageWidth, pageHeight, i).create()
                val newPage = pdfDocument.startPage(pageInfo)

                val canvas = newPage.canvas
                if (i == pageIndex) {
                    val matrix = Matrix()
                    matrix.postTranslate(-srcWidth / 2f, -srcHeight / 2f)
                    matrix.postRotate(degrees)
                    matrix.postTranslate(pageWidth / 2f, pageHeight / 2f)
                    canvas.setMatrix(matrix)
                }

                val bitmap = Bitmap.createBitmap(srcWidth, srcHeight, Bitmap.Config.ARGB_8888)
                bitmap.eraseColor(android.graphics.Color.WHITE)
                srcPage.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                canvas.drawBitmap(bitmap, 0f, 0f, null)
                bitmap.recycle()

                srcPage.close()
                pdfDocument.finishPage(newPage)
            }

            renderer.close()
            inputFd.close()

            val outputFile = File(context.cacheDir, "rotated_${System.currentTimeMillis()}.pdf")
            FileOutputStream(outputFile).use { fos ->
                pdfDocument.writeTo(fos)
            }
            pdfDocument.close()

            val outputUri = FileProvider.getUriForFile(
                context,
                "${context.packageName}.fileprovider",
                outputFile
            )

            Result.success(outputUri)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun deletePage(
        context: Context,
        sourceUri: Uri,
        pageIndex: Int
    ): Result<Uri> = withContext(Dispatchers.IO) {
        try {
            val inputFile = copyUriToFile(context, sourceUri)
            val inputFd = ParcelFileDescriptor.open(inputFile, ParcelFileDescriptor.MODE_READ_ONLY)
            val renderer = PdfRenderer(inputFd)

            if (renderer.pageCount <= 1) {
                renderer.close()
                inputFd.close()
                return@withContext Result.failure(Exception("Cannot delete the only page"))
            }

            val pdfDocument = PdfDocument()

            var outputPageIndex = 0
            for (i in 0 until renderer.pageCount) {
                if (i == pageIndex) continue

                val srcPage = renderer.openPage(i)
                val pageInfo = PdfDocument.PageInfo.Builder(
                    srcPage.width, srcPage.height, outputPageIndex
                ).create()
                val newPage = pdfDocument.startPage(pageInfo)

                val bitmap = Bitmap.createBitmap(srcPage.width, srcPage.height, Bitmap.Config.ARGB_8888)
                bitmap.eraseColor(android.graphics.Color.WHITE)
                srcPage.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                newPage.canvas.drawBitmap(bitmap, 0f, 0f, null)
                bitmap.recycle()

                srcPage.close()
                pdfDocument.finishPage(newPage)
                outputPageIndex++
            }

            renderer.close()
            inputFd.close()

            val outputFile = File(context.cacheDir, "deleted_${System.currentTimeMillis()}.pdf")
            FileOutputStream(outputFile).use { fos ->
                pdfDocument.writeTo(fos)
            }
            pdfDocument.close()

            val outputUri = FileProvider.getUriForFile(
                context,
                "${context.packageName}.fileprovider",
                outputFile
            )

            Result.success(outputUri)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    private fun copyUriToFile(context: Context, uri: Uri): File {
        val file = File(context.cacheDir, "temp_input_${System.currentTimeMillis()}.pdf")
        context.contentResolver.openInputStream(uri)?.use { input ->
            FileOutputStream(file).use { output ->
                input.copyTo(output)
            }
        }
        return file
    }

    fun formatFileSize(bytes: Long): String {
        return when {
            bytes < 1024 -> "$bytes B"
            bytes < 1024 * 1024 -> String.format("%.1f KB", bytes / 1024f)
            bytes < 1024 * 1024 * 1024 -> String.format("%.1f MB", bytes / (1024f * 1024f))
            else -> String.format("%.1f GB", bytes / (1024f * 1024f * 1024f))
        }
    }
}
