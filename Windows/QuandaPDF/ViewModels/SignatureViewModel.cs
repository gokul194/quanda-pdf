using System;
using System.Collections.ObjectModel;
using System.IO;
using System.Linq;
using System.Windows;
using System.Windows.Ink;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using Newtonsoft.Json;
using QuandaPDF.Helpers;
using QuandaPDF.Models;

namespace QuandaPDF.ViewModels
{
    public class SignatureViewModel : ViewModelBase
    {
        private readonly string _signaturesFilePath;
        private SignatureCollection _collection;
        private SignatureData? _selectedSignature;
        private bool _isPlacingSignature;
        private double _signaturePlacementScale = 1.0;
        private string _newSignatureName = "My Signature";
        private Color _signatureColor = Colors.Black;
        private double _signatureStrokeWidth = 2.0;

        public ObservableCollection<SignatureData> SavedSignatures { get; } = new();
        public ObservableCollection<SignaturePlacement> Placements { get; } = new();

        public SignatureData? SelectedSignature
        {
            get => _selectedSignature;
            set => SetProperty(ref _selectedSignature, value);
        }

        public bool IsPlacingSignature
        {
            get => _isPlacingSignature;
            set => SetProperty(ref _isPlacingSignature, value);
        }

        public double SignaturePlacementScale
        {
            get => _signaturePlacementScale;
            set => SetProperty(ref _signaturePlacementScale, value);
        }

        public string NewSignatureName
        {
            get => _newSignatureName;
            set => SetProperty(ref _newSignatureName, value);
        }

        public Color SignatureColor
        {
            get => _signatureColor;
            set => SetProperty(ref _signatureColor, value);
        }

        public double SignatureStrokeWidth
        {
            get => _signatureStrokeWidth;
            set => SetProperty(ref _signatureStrokeWidth, value);
        }

        public ICommand SaveSignatureCommand { get; }
        public ICommand DeleteSignatureCommand { get; }
        public ICommand PlaceSignatureCommand { get; }
        public ICommand CancelPlacementCommand { get; }
        public ICommand ClearCanvasCommand { get; }

        public event EventHandler? RequestClearCanvas;
        public event EventHandler<SignatureData>? SignatureSaved;

        public SignatureViewModel()
        {
            var appDataPath = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
                "QuandaPDF");
            Directory.CreateDirectory(appDataPath);
            _signaturesFilePath = Path.Combine(appDataPath, "signatures.json");

            _collection = LoadSignatures();
            foreach (var sig in _collection.Signatures)
            {
                SavedSignatures.Add(sig);
            }

            SaveSignatureCommand = new RelayCommand<object>(SaveSignature);
            DeleteSignatureCommand = new RelayCommand<string>(DeleteSignature);
            PlaceSignatureCommand = new RelayCommand(
                () => { if (SelectedSignature != null) IsPlacingSignature = true; },
                () => SelectedSignature != null);
            CancelPlacementCommand = new RelayCommand(() => IsPlacingSignature = false);
            ClearCanvasCommand = new RelayCommand(() => RequestClearCanvas?.Invoke(this, EventArgs.Empty));
        }

        public void SaveSignatureFromInkCanvas(StrokeCollection strokes, double canvasWidth, double canvasHeight)
        {
            if (strokes.Count == 0) return;

            var signature = new SignatureData
            {
                Name = string.IsNullOrWhiteSpace(NewSignatureName) ? "Signature" : NewSignatureName,
                Width = canvasWidth,
                Height = canvasHeight
            };

            // Convert strokes to serializable format
            foreach (var stroke in strokes)
            {
                var sigStroke = new SignatureStroke
                {
                    Color = SignatureColor.ToString(),
                    Thickness = SignatureStrokeWidth
                };

                foreach (var point in stroke.StylusPoints)
                {
                    sigStroke.Points.Add(new SerializablePoint(point.X, point.Y));
                }

                signature.Strokes.Add(sigStroke);
            }

            // Render strokes to image for placement
            signature.ImageBase64 = RenderStrokesToBase64(strokes, canvasWidth, canvasHeight);

            SavedSignatures.Add(signature);
            _collection.Signatures.Add(signature);
            PersistSignatures();

            SelectedSignature = signature;
            SignatureSaved?.Invoke(this, signature);
        }

        public void PlaceSignatureOnPage(int pageNumber, Point position)
        {
            if (SelectedSignature == null) return;

            var placement = new SignaturePlacement
            {
                SignatureId = SelectedSignature.Id,
                PageNumber = pageNumber,
                Position = new SerializablePoint(position),
                Scale = SignaturePlacementScale,
                ImageBase64 = SelectedSignature.ImageBase64
            };

            Placements.Add(placement);
            IsPlacingSignature = false;
        }

        public BitmapSource? GetSignatureImage(SignatureData signature)
        {
            if (string.IsNullOrEmpty(signature.ImageBase64))
                return null;

            try
            {
                var bytes = Convert.FromBase64String(signature.ImageBase64);
                using var ms = new MemoryStream(bytes);
                var image = new BitmapImage();
                image.BeginInit();
                image.CacheOption = BitmapCacheOption.OnLoad;
                image.StreamSource = ms;
                image.EndInit();
                image.Freeze();
                return image;
            }
            catch
            {
                return null;
            }
        }

        private void SaveSignature(object? parameter)
        {
            // This is called from the dialog with the InkCanvas strokes as parameter
            if (parameter is StrokeCollection strokes)
            {
                SaveSignatureFromInkCanvas(strokes, 400, 150);
            }
        }

        private void DeleteSignature(string? id)
        {
            if (string.IsNullOrEmpty(id)) return;

            var signature = SavedSignatures.FirstOrDefault(s => s.Id == id);
            if (signature != null)
            {
                SavedSignatures.Remove(signature);
                _collection.Signatures.Remove(signature);
                PersistSignatures();

                if (SelectedSignature?.Id == id)
                    SelectedSignature = null;
            }
        }

        private string RenderStrokesToBase64(StrokeCollection strokes, double width, double height)
        {
            try
            {
                var renderWidth = Math.Max(1, (int)width);
                var renderHeight = Math.Max(1, (int)height);

                var visual = new DrawingVisual();
                using (var context = visual.RenderOpen())
                {
                    // White background
                    context.DrawRectangle(Brushes.White, null, new Rect(0, 0, renderWidth, renderHeight));

                    // Draw each stroke
                    foreach (var stroke in strokes)
                    {
                        var pen = new Pen(new SolidColorBrush(SignatureColor), SignatureStrokeWidth)
                        {
                            StartLineCap = PenLineCap.Round,
                            EndLineCap = PenLineCap.Round,
                            LineJoin = PenLineJoin.Round
                        };

                        var points = stroke.StylusPoints;
                        if (points.Count < 2) continue;

                        var geometry = new StreamGeometry();
                        using (var gc = geometry.Open())
                        {
                            gc.BeginFigure(new Point(points[0].X, points[0].Y), false, false);
                            for (int i = 1; i < points.Count; i++)
                            {
                                gc.LineTo(new Point(points[i].X, points[i].Y), true, true);
                            }
                        }
                        geometry.Freeze();

                        context.DrawGeometry(null, pen, geometry);
                    }
                }

                var renderBitmap = new RenderTargetBitmap(renderWidth, renderHeight, 96, 96, PixelFormats.Pbgra32);
                renderBitmap.Render(visual);

                var encoder = new PngBitmapEncoder();
                encoder.Frames.Add(BitmapFrame.Create(renderBitmap));

                using var ms = new MemoryStream();
                encoder.Save(ms);
                return Convert.ToBase64String(ms.ToArray());
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error rendering signature: {ex.Message}");
                return string.Empty;
            }
        }

        private SignatureCollection LoadSignatures()
        {
            try
            {
                if (File.Exists(_signaturesFilePath))
                {
                    var json = File.ReadAllText(_signaturesFilePath);
                    return JsonConvert.DeserializeObject<SignatureCollection>(json) ?? new SignatureCollection();
                }
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error loading signatures: {ex.Message}");
            }
            return new SignatureCollection();
        }

        private void PersistSignatures()
        {
            try
            {
                _collection.LastModified = DateTime.UtcNow;
                var json = JsonConvert.SerializeObject(_collection, Formatting.Indented);
                File.WriteAllText(_signaturesFilePath, json);
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error saving signatures: {ex.Message}");
            }
        }
    }
}
