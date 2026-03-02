using System;
using System.Collections.Generic;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Shapes;
using QuandaPDF.Models;
using QuandaPDF.ViewModels;

namespace QuandaPDF.Views
{
    public partial class PDFViewerControl : UserControl
    {
        private bool _isDrawing;
        private Point _drawStart;
        private readonly List<Point> _currentStrokePoints = new();
        private Polyline? _currentPolyline;
        private Rectangle? _currentShape;

        private MainViewModel? ViewModel => DataContext as MainViewModel;

        public PDFViewerControl()
        {
            InitializeComponent();
            DataContextChanged += OnDataContextChanged;
        }

        private void OnDataContextChanged(object sender, DependencyPropertyChangedEventArgs e)
        {
            if (e.OldValue is MainViewModel oldVm)
            {
                oldVm.PropertyChanged -= OnViewModelPropertyChanged;
            }

            if (e.NewValue is MainViewModel newVm)
            {
                newVm.PropertyChanged += OnViewModelPropertyChanged;
            }
        }

        private void OnViewModelPropertyChanged(object? sender, System.ComponentModel.PropertyChangedEventArgs e)
        {
            if (ViewModel == null) return;

            switch (e.PropertyName)
            {
                case nameof(MainViewModel.IsLoading):
                    LoadingOverlay.Visibility = ViewModel.IsLoading ? Visibility.Visible : Visibility.Collapsed;
                    break;

                case nameof(MainViewModel.CurrentPageIndex):
                    RedrawAnnotations();
                    UpdateSignatureOverlay();
                    break;

                case nameof(MainViewModel.CurrentPageImage):
                    RedrawAnnotations();
                    break;
            }
        }

        private void OnMouseWheel(object sender, MouseWheelEventArgs e)
        {
            if (ViewModel == null) return;

            // Ctrl + Mouse Wheel for zoom
            if (Keyboard.Modifiers == ModifierKeys.Control)
            {
                if (e.Delta > 0)
                    ViewModel.ZoomLevel += 0.1;
                else
                    ViewModel.ZoomLevel -= 0.1;

                e.Handled = true;
            }
        }

        private void OnPageNumberKeyDown(object sender, KeyEventArgs e)
        {
            if (e.Key == Key.Enter)
            {
                ViewModel?.GoToPageCommand.Execute(null);
                e.Handled = true;
            }
        }

        private void OnFileDrop(object sender, DragEventArgs e)
        {
            if (e.Data.GetDataPresent(DataFormats.FileDrop))
            {
                var files = (string[])e.Data.GetData(DataFormats.FileDrop);
                ViewModel?.HandleFileDrop(files);
            }
        }

        #region Annotation Drawing

        private void OnAnnotationCanvasMouseDown(object sender, MouseButtonEventArgs e)
        {
            if (ViewModel == null || !ViewModel.IsAnnotationToolbarVisible) return;

            var annotationVm = ViewModel.AnnotationVM;
            if (!annotationVm.IsAnnotating) return;

            _isDrawing = true;
            _drawStart = e.GetPosition(AnnotationCanvas);
            _currentStrokePoints.Clear();
            _currentStrokePoints.Add(_drawStart);

            AnnotationCanvas.CaptureMouse();

            switch (annotationVm.CurrentTool)
            {
                case AnnotationType.FreehandDraw:
                    _currentPolyline = new Polyline
                    {
                        Stroke = new SolidColorBrush(annotationVm.CurrentColor),
                        StrokeThickness = annotationVm.CurrentStrokeThickness,
                        Opacity = annotationVm.CurrentOpacity,
                        StrokeLineJoin = PenLineJoin.Round,
                        StrokeStartLineCap = PenLineCap.Round,
                        StrokeEndLineCap = PenLineCap.Round
                    };
                    _currentPolyline.Points.Add(_drawStart);
                    AnnotationCanvas.Children.Add(_currentPolyline);
                    break;

                case AnnotationType.Highlight:
                case AnnotationType.Rectangle:
                case AnnotationType.Ellipse:
                    _currentShape = new Rectangle
                    {
                        Stroke = annotationVm.CurrentTool == AnnotationType.Highlight
                            ? null
                            : new SolidColorBrush(annotationVm.CurrentColor),
                        Fill = annotationVm.CurrentTool == AnnotationType.Highlight
                            ? new SolidColorBrush(annotationVm.CurrentColor)
                            : null,
                        StrokeThickness = annotationVm.CurrentStrokeThickness,
                        Opacity = annotationVm.CurrentOpacity
                    };
                    Canvas.SetLeft(_currentShape, _drawStart.X);
                    Canvas.SetTop(_currentShape, _drawStart.Y);
                    AnnotationCanvas.Children.Add(_currentShape);
                    break;
            }
        }

        private void OnAnnotationCanvasMouseMove(object sender, MouseEventArgs e)
        {
            if (!_isDrawing || ViewModel == null) return;

            var currentPoint = e.GetPosition(AnnotationCanvas);
            var annotationVm = ViewModel.AnnotationVM;

            switch (annotationVm.CurrentTool)
            {
                case AnnotationType.FreehandDraw:
                    if (_currentPolyline != null)
                    {
                        _currentPolyline.Points.Add(currentPoint);
                        _currentStrokePoints.Add(currentPoint);
                    }
                    break;

                case AnnotationType.Highlight:
                case AnnotationType.Rectangle:
                case AnnotationType.Ellipse:
                    if (_currentShape != null)
                    {
                        double x = Math.Min(_drawStart.X, currentPoint.X);
                        double y = Math.Min(_drawStart.Y, currentPoint.Y);
                        double w = Math.Abs(currentPoint.X - _drawStart.X);
                        double h = Math.Abs(currentPoint.Y - _drawStart.Y);

                        Canvas.SetLeft(_currentShape, x);
                        Canvas.SetTop(_currentShape, y);
                        _currentShape.Width = w;
                        _currentShape.Height = h;
                    }
                    break;
            }
        }

        private void OnAnnotationCanvasMouseUp(object sender, MouseButtonEventArgs e)
        {
            if (!_isDrawing || ViewModel == null) return;

            _isDrawing = false;
            AnnotationCanvas.ReleaseMouseCapture();

            var annotationVm = ViewModel.AnnotationVM;
            var endPoint = e.GetPosition(AnnotationCanvas);

            switch (annotationVm.CurrentTool)
            {
                case AnnotationType.FreehandDraw:
                    if (_currentStrokePoints.Count > 1)
                    {
                        annotationVm.AddFreehandAnnotation(new List<Point>(_currentStrokePoints));
                    }
                    break;

                case AnnotationType.Highlight:
                    var highlightBounds = new Rect(
                        Math.Min(_drawStart.X, endPoint.X),
                        Math.Min(_drawStart.Y, endPoint.Y),
                        Math.Abs(endPoint.X - _drawStart.X),
                        Math.Abs(endPoint.Y - _drawStart.Y));

                    if (highlightBounds.Width > 2 && highlightBounds.Height > 2)
                    {
                        annotationVm.AddHighlightAnnotation(highlightBounds);
                    }
                    break;

                case AnnotationType.Rectangle:
                case AnnotationType.Ellipse:
                    var shapeBounds = new Rect(
                        Math.Min(_drawStart.X, endPoint.X),
                        Math.Min(_drawStart.Y, endPoint.Y),
                        Math.Abs(endPoint.X - _drawStart.X),
                        Math.Abs(endPoint.Y - _drawStart.Y));

                    if (shapeBounds.Width > 2 && shapeBounds.Height > 2)
                    {
                        annotationVm.AddShapeAnnotation(annotationVm.CurrentTool, shapeBounds);
                    }
                    break;

                case AnnotationType.TextNote:
                    annotationVm.AddTextNote(endPoint, "Note");
                    break;
            }

            _currentPolyline = null;
            _currentShape = null;
        }

        #endregion

        #region Signature Placement

        private void OnSignatureCanvasClick(object sender, MouseButtonEventArgs e)
        {
            if (ViewModel == null) return;

            var signatureVm = ViewModel.SignatureVM;
            if (!signatureVm.IsPlacingSignature) return;

            var position = e.GetPosition(SignatureOverlay);
            signatureVm.PlaceSignatureOnPage(ViewModel.CurrentPageIndex, position);
            UpdateSignatureOverlay();
        }

        private void UpdateSignatureOverlay()
        {
            if (ViewModel == null) return;

            var signatureVm = ViewModel.SignatureVM;
            SignatureOverlay.Visibility = signatureVm.IsPlacingSignature
                ? Visibility.Visible
                : Visibility.Collapsed;

            // Render placed signatures
            SignatureOverlay.Children.Clear();
            foreach (var placement in signatureVm.Placements)
            {
                if (placement.PageNumber != ViewModel.CurrentPageIndex) continue;

                var image = signatureVm.GetSignatureImage(
                    signatureVm.SavedSignatures.FirstOrDefault(s => s.Id == placement.SignatureId)
                    ?? new SignatureData());

                if (image != null)
                {
                    var imgControl = new System.Windows.Controls.Image
                    {
                        Source = image,
                        Width = image.Width * placement.Scale,
                        Height = image.Height * placement.Scale,
                        Opacity = 0.9
                    };
                    Canvas.SetLeft(imgControl, placement.Position.X);
                    Canvas.SetTop(imgControl, placement.Position.Y);
                    SignatureOverlay.Children.Add(imgControl);
                }
            }
        }

        #endregion

        private void RedrawAnnotations()
        {
            AnnotationCanvas.Children.Clear();

            if (ViewModel == null) return;

            var annotationVm = ViewModel.AnnotationVM;
            annotationVm.SetCurrentPage(ViewModel.CurrentPageIndex, ViewModel.PdfService.CurrentFilePath);

            foreach (var annotation in annotationVm.CurrentPageAnnotations)
            {
                DrawAnnotation(annotation);
            }
        }

        private void DrawAnnotation(AnnotationData annotation)
        {
            var color = ColorFromString(annotation.Color);
            var brush = new SolidColorBrush(color);

            switch (annotation.Type)
            {
                case AnnotationType.FreehandDraw:
                    var polyline = new Polyline
                    {
                        Stroke = brush,
                        StrokeThickness = annotation.StrokeThickness,
                        Opacity = annotation.Opacity,
                        StrokeLineJoin = PenLineJoin.Round,
                        StrokeStartLineCap = PenLineCap.Round,
                        StrokeEndLineCap = PenLineCap.Round
                    };
                    foreach (var point in annotation.Points)
                    {
                        polyline.Points.Add(point.ToPoint());
                    }
                    AnnotationCanvas.Children.Add(polyline);
                    break;

                case AnnotationType.Highlight:
                    if (annotation.Bounds != null)
                    {
                        var highlight = new Rectangle
                        {
                            Fill = brush,
                            Opacity = annotation.Opacity,
                            Width = annotation.Bounds.Width,
                            Height = annotation.Bounds.Height
                        };
                        Canvas.SetLeft(highlight, annotation.Bounds.X);
                        Canvas.SetTop(highlight, annotation.Bounds.Y);
                        AnnotationCanvas.Children.Add(highlight);
                    }
                    break;

                case AnnotationType.Rectangle:
                    if (annotation.Bounds != null)
                    {
                        var rect = new Rectangle
                        {
                            Stroke = brush,
                            StrokeThickness = annotation.StrokeThickness,
                            Opacity = annotation.Opacity,
                            Width = annotation.Bounds.Width,
                            Height = annotation.Bounds.Height
                        };
                        Canvas.SetLeft(rect, annotation.Bounds.X);
                        Canvas.SetTop(rect, annotation.Bounds.Y);
                        AnnotationCanvas.Children.Add(rect);
                    }
                    break;

                case AnnotationType.Ellipse:
                    if (annotation.Bounds != null)
                    {
                        var ellipse = new Ellipse
                        {
                            Stroke = brush,
                            StrokeThickness = annotation.StrokeThickness,
                            Opacity = annotation.Opacity,
                            Width = annotation.Bounds.Width,
                            Height = annotation.Bounds.Height
                        };
                        Canvas.SetLeft(ellipse, annotation.Bounds.X);
                        Canvas.SetTop(ellipse, annotation.Bounds.Y);
                        AnnotationCanvas.Children.Add(ellipse);
                    }
                    break;

                case AnnotationType.TextNote:
                    if (annotation.Points.Count > 0)
                    {
                        var noteIcon = new Border
                        {
                            Width = 24,
                            Height = 24,
                            CornerRadius = new CornerRadius(4),
                            Background = brush,
                            ToolTip = annotation.Text,
                            Child = new TextBlock
                            {
                                Text = "\uE70B",
                                FontFamily = new FontFamily("Segoe MDL2 Assets"),
                                FontSize = 14,
                                Foreground = Brushes.White,
                                HorizontalAlignment = HorizontalAlignment.Center,
                                VerticalAlignment = VerticalAlignment.Center
                            }
                        };
                        Canvas.SetLeft(noteIcon, annotation.Points[0].X);
                        Canvas.SetTop(noteIcon, annotation.Points[0].Y);
                        AnnotationCanvas.Children.Add(noteIcon);
                    }
                    break;
            }
        }

        private static Color ColorFromString(string colorString)
        {
            try
            {
                var converter = new ColorConverter();
                var result = converter.ConvertFromString(colorString);
                if (result is Color color)
                    return color;
            }
            catch { }

            return Colors.Yellow;
        }

    }
}
