using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Windows.Media.Imaging;
using PdfiumViewer;

namespace QuandaPDF.Services
{
    public class PDFService : IDisposable
    {
        private PdfDocument? _document;
        private string? _currentFilePath;
        private bool _disposed;

        public PdfDocument? Document => _document;
        public string? CurrentFilePath => _currentFilePath;
        public int PageCount => _document?.PageCount ?? 0;
        public bool IsDocumentOpen => _document != null;

        public event EventHandler? DocumentOpened;
        public event EventHandler? DocumentClosed;

        public bool OpenDocument(string filePath)
        {
            try
            {
                CloseDocument();
                _document = PdfDocument.Load(filePath);
                _currentFilePath = filePath;
                DocumentOpened?.Invoke(this, EventArgs.Empty);
                return true;
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error opening PDF: {ex.Message}");
                return false;
            }
        }

        public void CloseDocument()
        {
            if (_document != null)
            {
                _document.Dispose();
                _document = null;
                _currentFilePath = null;
                DocumentClosed?.Invoke(this, EventArgs.Empty);
            }
        }

        public BitmapSource? RenderPage(int pageIndex, float dpiX = 96, float dpiY = 96, float scaleFactor = 1.0f)
        {
            if (_document == null || pageIndex < 0 || pageIndex >= _document.PageCount)
                return null;

            try
            {
                var pageSize = _document.PageSizes[pageIndex];
                int width = (int)(pageSize.Width * scaleFactor * dpiX / 72f);
                int height = (int)(pageSize.Height * scaleFactor * dpiY / 72f);

                width = Math.Max(1, width);
                height = Math.Max(1, height);

                using var image = _document.Render(pageIndex, width, height, dpiX, dpiY, PdfRenderFlags.Annotations);
                return ConvertToBitmapSource(image);
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error rendering page {pageIndex}: {ex.Message}");
                return null;
            }
        }

        public BitmapSource? RenderPageThumbnail(int pageIndex, int maxWidth = 150, int maxHeight = 200)
        {
            if (_document == null || pageIndex < 0 || pageIndex >= _document.PageCount)
                return null;

            try
            {
                var pageSize = _document.PageSizes[pageIndex];
                float aspectRatio = pageSize.Width / pageSize.Height;

                int width, height;
                if (aspectRatio > (float)maxWidth / maxHeight)
                {
                    width = maxWidth;
                    height = (int)(maxWidth / aspectRatio);
                }
                else
                {
                    height = maxHeight;
                    width = (int)(maxHeight * aspectRatio);
                }

                width = Math.Max(1, width);
                height = Math.Max(1, height);

                using var image = _document.Render(pageIndex, width, height, 72, 72, PdfRenderFlags.Annotations);
                return ConvertToBitmapSource(image);
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error rendering thumbnail for page {pageIndex}: {ex.Message}");
                return null;
            }
        }

        public SizeF GetPageSize(int pageIndex)
        {
            if (_document == null || pageIndex < 0 || pageIndex >= _document.PageCount)
                return SizeF.Empty;

            return _document.PageSizes[pageIndex];
        }

        public string? ExtractText(int pageIndex)
        {
            if (_document == null || pageIndex < 0 || pageIndex >= _document.PageCount)
                return null;

            try
            {
                return _document.GetPdfText(pageIndex);
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error extracting text from page {pageIndex}: {ex.Message}");
                return null;
            }
        }

        public string ExtractAllText()
        {
            if (_document == null)
                return string.Empty;

            var texts = new List<string>();
            for (int i = 0; i < _document.PageCount; i++)
            {
                var text = ExtractText(i);
                if (!string.IsNullOrEmpty(text))
                    texts.Add(text);
            }
            return string.Join(Environment.NewLine, texts);
        }

        public List<SearchResult> SearchText(string searchTerm, bool caseSensitive = false)
        {
            var results = new List<SearchResult>();
            if (_document == null || string.IsNullOrEmpty(searchTerm))
                return results;

            for (int i = 0; i < _document.PageCount; i++)
            {
                var pageText = ExtractText(i);
                if (string.IsNullOrEmpty(pageText))
                    continue;

                var comparison = caseSensitive
                    ? StringComparison.Ordinal
                    : StringComparison.OrdinalIgnoreCase;

                int index = 0;
                while ((index = pageText.IndexOf(searchTerm, index, comparison)) != -1)
                {
                    int lineStart = pageText.LastIndexOf('\n', Math.Max(0, index - 1)) + 1;
                    int lineEnd = pageText.IndexOf('\n', index);
                    if (lineEnd == -1) lineEnd = pageText.Length;

                    string contextLine = pageText.Substring(lineStart, Math.Min(lineEnd - lineStart, 200));

                    results.Add(new SearchResult
                    {
                        PageIndex = i,
                        PageNumber = i + 1,
                        Position = index,
                        ContextText = contextLine.Trim(),
                        SearchTerm = searchTerm
                    });

                    index += searchTerm.Length;
                }
            }

            return results;
        }

        public IList<PdfBookmark> GetPdfBookmarks()
        {
            if (_document == null)
                return new List<PdfBookmark>();

            try
            {
                return _document.Bookmarks ?? new PdfBookmarkCollection();
            }
            catch
            {
                return new List<PdfBookmark>();
            }
        }

        public Image? RenderPageToImage(int pageIndex, int dpi = 300)
        {
            if (_document == null || pageIndex < 0 || pageIndex >= _document.PageCount)
                return null;

            try
            {
                var pageSize = _document.PageSizes[pageIndex];
                int width = (int)(pageSize.Width * dpi / 72f);
                int height = (int)(pageSize.Height * dpi / 72f);

                width = Math.Max(1, width);
                height = Math.Max(1, height);

                return _document.Render(pageIndex, width, height, dpi, dpi, PdfRenderFlags.ForPrinting);
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error rendering page to image: {ex.Message}");
                return null;
            }
        }

        public bool SavePageAsImage(int pageIndex, string outputPath, ImageFormat format, int dpi = 300)
        {
            try
            {
                using var image = RenderPageToImage(pageIndex, dpi);
                if (image == null) return false;

                image.Save(outputPath, format);
                return true;
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error saving page as image: {ex.Message}");
                return false;
            }
        }

        private static BitmapSource ConvertToBitmapSource(Image image)
        {
            using var bitmap = new Bitmap(image);
            var bitmapData = bitmap.LockBits(
                new Rectangle(0, 0, bitmap.Width, bitmap.Height),
                ImageLockMode.ReadOnly,
                System.Drawing.Imaging.PixelFormat.Format32bppArgb);

            var bitmapSource = BitmapSource.Create(
                bitmap.Width, bitmap.Height,
                96, 96,
                System.Windows.Media.PixelFormats.Bgra32,
                null,
                bitmapData.Scan0,
                bitmapData.Stride * bitmap.Height,
                bitmapData.Stride);

            bitmap.UnlockBits(bitmapData);
            bitmapSource.Freeze();
            return bitmapSource;
        }

        public void Dispose()
        {
            Dispose(true);
            GC.SuppressFinalize(this);
        }

        protected virtual void Dispose(bool disposing)
        {
            if (!_disposed)
            {
                if (disposing)
                {
                    CloseDocument();
                }
                _disposed = true;
            }
        }
    }

    public class SearchResult
    {
        public int PageIndex { get; set; }
        public int PageNumber { get; set; }
        public int Position { get; set; }
        public string ContextText { get; set; } = string.Empty;
        public string SearchTerm { get; set; } = string.Empty;

        public override string ToString()
        {
            return $"Page {PageNumber}: {ContextText}";
        }
    }
}
