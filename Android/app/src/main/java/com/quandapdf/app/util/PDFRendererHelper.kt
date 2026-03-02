package com.quandapdf.app.util

import android.content.Context
import android.graphics.Bitmap
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import android.os.ParcelFileDescriptor
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import java.io.File
import java.io.FileOutputStream

class PDFRendererHelper(
    private val context: Context
) {
    private var pdfRenderer: PdfRenderer? = null
    private var fileDescriptor: ParcelFileDescriptor? = null
    private var currentUri: Uri? = null
    private val mutex = Mutex()

    private val pageCache = object : LinkedHashMap<Int, Bitmap>(16, 0.75f, true) {
        override fun removeEldestEntry(eldest: MutableMap.MutableEntry<Int, Bitmap>?): Boolean {
            if (size > MAX_CACHE_SIZE) {
                eldest?.value?.recycle()
                return true
            }
            return false
        }
    }

    private val thumbnailCache = mutableMapOf<Int, Bitmap>()

    val pageCount: Int
        get() = pdfRenderer?.pageCount ?: 0

    suspend fun openPdf(uri: Uri): Result<Int> = withContext(Dispatchers.IO) {
        mutex.withLock {
            try {
                close()
                val tempFile = copyUriToTempFile(uri)
                fileDescriptor = ParcelFileDescriptor.open(tempFile, ParcelFileDescriptor.MODE_READ_ONLY)
                pdfRenderer = PdfRenderer(fileDescriptor!!)
                currentUri = uri
                Result.success(pdfRenderer!!.pageCount)
            } catch (e: Exception) {
                Result.failure(e)
            }
        }
    }

    private fun copyUriToTempFile(uri: Uri): File {
        val tempFile = File(context.cacheDir, "temp_pdf_${System.currentTimeMillis()}.pdf")
        context.contentResolver.openInputStream(uri)?.use { input ->
            FileOutputStream(tempFile).use { output ->
                input.copyTo(output)
            }
        }
        return tempFile
    }

    suspend fun renderPage(pageIndex: Int, scale: Float = 2.0f): Bitmap? = withContext(Dispatchers.IO) {
        mutex.withLock {
            try {
                val cacheKey = pageIndex
                if (scale == 2.0f) {
                    pageCache[cacheKey]?.let { return@withContext it }
                }

                val renderer = pdfRenderer ?: return@withContext null
                if (pageIndex < 0 || pageIndex >= renderer.pageCount) return@withContext null

                val page = renderer.openPage(pageIndex)
                val width = (page.width * scale).toInt()
                val height = (page.height * scale).toInt()

                val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                bitmap.eraseColor(android.graphics.Color.WHITE)

                page.render(
                    bitmap,
                    null,
                    null,
                    PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY
                )
                page.close()

                if (scale == 2.0f) {
                    pageCache[cacheKey] = bitmap
                }

                bitmap
            } catch (e: Exception) {
                null
            }
        }
    }

    suspend fun renderThumbnail(pageIndex: Int): Bitmap? = withContext(Dispatchers.IO) {
        mutex.withLock {
            try {
                thumbnailCache[pageIndex]?.let { return@withContext it }

                val renderer = pdfRenderer ?: return@withContext null
                if (pageIndex < 0 || pageIndex >= renderer.pageCount) return@withContext null

                val page = renderer.openPage(pageIndex)
                val scale = 0.5f
                val width = (page.width * scale).toInt().coerceAtLeast(1)
                val height = (page.height * scale).toInt().coerceAtLeast(1)

                val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                bitmap.eraseColor(android.graphics.Color.WHITE)

                page.render(
                    bitmap,
                    null,
                    null,
                    PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY
                )
                page.close()

                thumbnailCache[pageIndex] = bitmap
                bitmap
            } catch (e: Exception) {
                null
            }
        }
    }

    suspend fun getPageBitmapForOcr(pageIndex: Int): Bitmap? {
        return renderPage(pageIndex, scale = 3.0f)
    }

    fun invalidateCache() {
        pageCache.values.forEach { it.recycle() }
        pageCache.clear()
        thumbnailCache.values.forEach { it.recycle() }
        thumbnailCache.clear()
    }

    fun invalidatePage(pageIndex: Int) {
        pageCache.remove(pageIndex)?.recycle()
        thumbnailCache.remove(pageIndex)?.recycle()
    }

    fun close() {
        invalidateCache()
        try {
            pdfRenderer?.close()
        } catch (_: Exception) {}
        try {
            fileDescriptor?.close()
        } catch (_: Exception) {}
        pdfRenderer = null
        fileDescriptor = null
        currentUri = null
    }

    fun getCurrentUri(): Uri? = currentUri

    companion object {
        private const val MAX_CACHE_SIZE = 10
    }
}
