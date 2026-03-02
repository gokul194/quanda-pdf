using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Windows.Media.Imaging;

namespace QuandaPDF.Services
{
    public class ExportService
    {
        private readonly PDFService _pdfService;

        public ExportService(PDFService pdfService)
        {
            _pdfService = pdfService;
        }

        /// <summary>
        /// Exports a single page as a PNG image.
        /// </summary>
        public bool ExportPageAsPng(int pageIndex, string outputPath, int dpi = 300)
        {
            return _pdfService.SavePageAsImage(pageIndex, outputPath, ImageFormat.Png, dpi);
        }

        /// <summary>
        /// Exports a single page as a JPEG image.
        /// </summary>
        public bool ExportPageAsJpeg(int pageIndex, string outputPath, int dpi = 300, long quality = 95)
        {
            try
            {
                using var image = _pdfService.RenderPageToImage(pageIndex, dpi);
                if (image == null) return false;

                var encoder = GetEncoderInfo("image/jpeg");
                if (encoder == null)
                {
                    image.Save(outputPath, ImageFormat.Jpeg);
                    return true;
                }

                var encoderParams = new EncoderParameters(1);
                encoderParams.Param[0] = new EncoderParameter(Encoder.Quality, quality);
                image.Save(outputPath, encoder, encoderParams);
                return true;
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error exporting page as JPEG: {ex.Message}");
                return false;
            }
        }

        /// <summary>
        /// Exports a single page as a TIFF image.
        /// </summary>
        public bool ExportPageAsTiff(int pageIndex, string outputPath, int dpi = 300)
        {
            return _pdfService.SavePageAsImage(pageIndex, outputPath, ImageFormat.Tiff, dpi);
        }

        /// <summary>
        /// Exports a single page as a BMP image.
        /// </summary>
        public bool ExportPageAsBmp(int pageIndex, string outputPath, int dpi = 300)
        {
            return _pdfService.SavePageAsImage(pageIndex, outputPath, ImageFormat.Bmp, dpi);
        }

        /// <summary>
        /// Exports all pages as individual PNG images into a directory.
        /// </summary>
        public int ExportAllPagesAsImages(string outputDirectory, string format = "png", int dpi = 300,
            IProgress<int>? progress = null)
        {
            if (!_pdfService.IsDocumentOpen)
                return 0;

            Directory.CreateDirectory(outputDirectory);
            int exported = 0;
            int totalPages = _pdfService.PageCount;

            ImageFormat imageFormat = format.ToLower() switch
            {
                "jpg" or "jpeg" => ImageFormat.Jpeg,
                "tiff" or "tif" => ImageFormat.Tiff,
                "bmp" => ImageFormat.Bmp,
                _ => ImageFormat.Png
            };

            string extension = format.ToLower() switch
            {
                "jpg" or "jpeg" => ".jpg",
                "tiff" or "tif" => ".tif",
                "bmp" => ".bmp",
                _ => ".png"
            };

            for (int i = 0; i < totalPages; i++)
            {
                string fileName = $"page_{i + 1:D4}{extension}";
                string outputPath = Path.Combine(outputDirectory, fileName);

                if (_pdfService.SavePageAsImage(i, outputPath, imageFormat, dpi))
                    exported++;

                progress?.Report((int)((i + 1.0) / totalPages * 100));
            }

            return exported;
        }

        /// <summary>
        /// Copies the current PDF to a new location (basic PDF export).
        /// </summary>
        public bool ExportAsPdf(string outputPath)
        {
            if (!_pdfService.IsDocumentOpen || string.IsNullOrEmpty(_pdfService.CurrentFilePath))
                return false;

            try
            {
                File.Copy(_pdfService.CurrentFilePath, outputPath, true);
                return true;
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error exporting PDF: {ex.Message}");
                return false;
            }
        }

        /// <summary>
        /// Exports the extracted text from all pages to a text file.
        /// </summary>
        public bool ExportAsText(string outputPath)
        {
            if (!_pdfService.IsDocumentOpen)
                return false;

            try
            {
                var allText = _pdfService.ExtractAllText();
                File.WriteAllText(outputPath, allText);
                return true;
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error exporting text: {ex.Message}");
                return false;
            }
        }

        /// <summary>
        /// Renders a page to a WPF BitmapSource suitable for display or further processing.
        /// </summary>
        public BitmapSource? RenderPageForDisplay(int pageIndex, double zoom = 1.0)
        {
            return _pdfService.RenderPage(pageIndex, 96, 96, (float)zoom);
        }

        private static ImageCodecInfo? GetEncoderInfo(string mimeType)
        {
            var codecs = ImageCodecInfo.GetImageEncoders();
            foreach (var codec in codecs)
            {
                if (codec.MimeType == mimeType)
                    return codec;
            }
            return null;
        }
    }
}
