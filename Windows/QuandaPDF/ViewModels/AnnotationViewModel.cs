using System;
using System.Collections.Generic;
using System.Collections.ObjectModel;
using System.IO;
using System.Linq;
using System.Windows;
using System.Windows.Input;
using System.Windows.Media;
using Newtonsoft.Json;
using QuandaPDF.Helpers;
using QuandaPDF.Models;

namespace QuandaPDF.ViewModels
{
    public class AnnotationViewModel : ViewModelBase
    {
        private AnnotationType _currentTool = AnnotationType.Highlight;
        private Color _currentColor = Colors.Yellow;
        private double _currentOpacity = 0.5;
        private double _currentStrokeThickness = 2.0;
        private bool _isAnnotating;
        private int _currentPageIndex;
        private string? _currentFilePath;

        private readonly Dictionary<string, AnnotationCollection> _annotationsCache = new();

        public ObservableCollection<AnnotationData> CurrentPageAnnotations { get; } = new();

        public AnnotationType CurrentTool
        {
            get => _currentTool;
            set => SetProperty(ref _currentTool, value);
        }

        public Color CurrentColor
        {
            get => _currentColor;
            set => SetProperty(ref _currentColor, value);
        }

        public double CurrentOpacity
        {
            get => _currentOpacity;
            set => SetProperty(ref _currentOpacity, value);
        }

        public double CurrentStrokeThickness
        {
            get => _currentStrokeThickness;
            set => SetProperty(ref _currentStrokeThickness, value);
        }

        public bool IsAnnotating
        {
            get => _isAnnotating;
            set => SetProperty(ref _isAnnotating, value);
        }

        // Tool selection commands
        public ICommand SelectHighlightCommand { get; }
        public ICommand SelectUnderlineCommand { get; }
        public ICommand SelectStrikethroughCommand { get; }
        public ICommand SelectFreehandCommand { get; }
        public ICommand SelectTextNoteCommand { get; }
        public ICommand SelectRectangleCommand { get; }
        public ICommand SelectEllipseCommand { get; }
        public ICommand SelectArrowCommand { get; }

        // Color commands
        public ICommand SetYellowCommand { get; }
        public ICommand SetRedCommand { get; }
        public ICommand SetGreenCommand { get; }
        public ICommand SetBlueCommand { get; }
        public ICommand SetPurpleCommand { get; }

        public ICommand ClearAnnotationsCommand { get; }
        public ICommand UndoAnnotationCommand { get; }
        public ICommand DeleteAnnotationCommand { get; }
        public ICommand ToggleAnnotatingCommand { get; }

        public AnnotationViewModel()
        {
            SelectHighlightCommand = new RelayCommand(() => CurrentTool = AnnotationType.Highlight);
            SelectUnderlineCommand = new RelayCommand(() => CurrentTool = AnnotationType.Underline);
            SelectStrikethroughCommand = new RelayCommand(() => CurrentTool = AnnotationType.Strikethrough);
            SelectFreehandCommand = new RelayCommand(() => CurrentTool = AnnotationType.FreehandDraw);
            SelectTextNoteCommand = new RelayCommand(() => CurrentTool = AnnotationType.TextNote);
            SelectRectangleCommand = new RelayCommand(() => CurrentTool = AnnotationType.Rectangle);
            SelectEllipseCommand = new RelayCommand(() => CurrentTool = AnnotationType.Ellipse);
            SelectArrowCommand = new RelayCommand(() => CurrentTool = AnnotationType.Arrow);

            SetYellowCommand = new RelayCommand(() => CurrentColor = Colors.Yellow);
            SetRedCommand = new RelayCommand(() => CurrentColor = Colors.Red);
            SetGreenCommand = new RelayCommand(() => CurrentColor = Color.FromRgb(0, 200, 0));
            SetBlueCommand = new RelayCommand(() => CurrentColor = Colors.DodgerBlue);
            SetPurpleCommand = new RelayCommand(() => CurrentColor = Colors.MediumPurple);

            ClearAnnotationsCommand = new RelayCommand(ClearCurrentPageAnnotations);
            UndoAnnotationCommand = new RelayCommand(UndoLastAnnotation, () => CurrentPageAnnotations.Count > 0);
            DeleteAnnotationCommand = new RelayCommand<string>(DeleteAnnotation);
            ToggleAnnotatingCommand = new RelayCommand(() => IsAnnotating = !IsAnnotating);
        }

        public void SetCurrentPage(int pageIndex, string? filePath)
        {
            _currentPageIndex = pageIndex;
            _currentFilePath = filePath;
            LoadAnnotationsForCurrentPage();
        }

        public void AddAnnotation(AnnotationData annotation)
        {
            annotation.PageNumber = _currentPageIndex;
            annotation.Type = CurrentTool;
            annotation.Color = CurrentColor.ToString();
            annotation.Opacity = CurrentOpacity;
            annotation.StrokeThickness = CurrentStrokeThickness;

            CurrentPageAnnotations.Add(annotation);
            SaveAnnotations();
        }

        public void AddFreehandAnnotation(List<Point> points)
        {
            var annotation = new AnnotationData
            {
                Type = AnnotationType.FreehandDraw,
                PageNumber = _currentPageIndex,
                Color = CurrentColor.ToString(),
                Opacity = CurrentOpacity,
                StrokeThickness = CurrentStrokeThickness,
                Points = points.Select(p => new SerializablePoint(p)).ToList()
            };

            CurrentPageAnnotations.Add(annotation);
            SaveAnnotations();
        }

        public void AddHighlightAnnotation(Rect bounds)
        {
            var annotation = new AnnotationData
            {
                Type = AnnotationType.Highlight,
                PageNumber = _currentPageIndex,
                Color = CurrentColor.ToString(),
                Opacity = CurrentOpacity,
                Bounds = new SerializableRect(bounds)
            };

            CurrentPageAnnotations.Add(annotation);
            SaveAnnotations();
        }

        public void AddShapeAnnotation(AnnotationType type, Rect bounds)
        {
            var annotation = new AnnotationData
            {
                Type = type,
                PageNumber = _currentPageIndex,
                Color = CurrentColor.ToString(),
                Opacity = CurrentOpacity,
                StrokeThickness = CurrentStrokeThickness,
                Bounds = new SerializableRect(bounds)
            };

            CurrentPageAnnotations.Add(annotation);
            SaveAnnotations();
        }

        public void AddTextNote(Point position, string text)
        {
            var annotation = new AnnotationData
            {
                Type = AnnotationType.TextNote,
                PageNumber = _currentPageIndex,
                Color = CurrentColor.ToString(),
                Text = text,
                Points = new List<SerializablePoint> { new SerializablePoint(position) }
            };

            CurrentPageAnnotations.Add(annotation);
            SaveAnnotations();
        }

        private void ClearCurrentPageAnnotations()
        {
            CurrentPageAnnotations.Clear();
            SaveAnnotations();
        }

        private void UndoLastAnnotation()
        {
            if (CurrentPageAnnotations.Count > 0)
            {
                CurrentPageAnnotations.RemoveAt(CurrentPageAnnotations.Count - 1);
                SaveAnnotations();
            }
        }

        private void DeleteAnnotation(string? id)
        {
            if (string.IsNullOrEmpty(id)) return;

            var annotation = CurrentPageAnnotations.FirstOrDefault(a => a.Id == id);
            if (annotation != null)
            {
                CurrentPageAnnotations.Remove(annotation);
                SaveAnnotations();
            }
        }

        private void LoadAnnotationsForCurrentPage()
        {
            CurrentPageAnnotations.Clear();

            if (string.IsNullOrEmpty(_currentFilePath)) return;

            var collection = GetOrLoadAnnotationCollection(_currentFilePath);
            var pageAnnotations = collection.Annotations
                .Where(a => a.PageNumber == _currentPageIndex)
                .ToList();

            foreach (var annotation in pageAnnotations)
            {
                CurrentPageAnnotations.Add(annotation);
            }
        }

        private void SaveAnnotations()
        {
            if (string.IsNullOrEmpty(_currentFilePath)) return;

            var collection = GetOrLoadAnnotationCollection(_currentFilePath);

            // Remove existing annotations for this page
            collection.Annotations.RemoveAll(a => a.PageNumber == _currentPageIndex);

            // Add current page annotations
            collection.Annotations.AddRange(CurrentPageAnnotations);
            collection.LastModified = DateTime.UtcNow;

            // Save to disk
            try
            {
                var appDataPath = Path.Combine(
                    Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
                    "QuandaPDF", "annotations");
                Directory.CreateDirectory(appDataPath);

                var fileName = GetAnnotationFileName(_currentFilePath);
                var filePath = Path.Combine(appDataPath, fileName);

                var json = JsonConvert.SerializeObject(collection, Formatting.Indented);
                File.WriteAllText(filePath, json);
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error saving annotations: {ex.Message}");
            }
        }

        private AnnotationCollection GetOrLoadAnnotationCollection(string pdfFilePath)
        {
            if (_annotationsCache.TryGetValue(pdfFilePath, out var cached))
                return cached;

            var collection = LoadAnnotationsFromDisk(pdfFilePath);
            _annotationsCache[pdfFilePath] = collection;
            return collection;
        }

        private AnnotationCollection LoadAnnotationsFromDisk(string pdfFilePath)
        {
            try
            {
                var appDataPath = Path.Combine(
                    Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
                    "QuandaPDF", "annotations");

                var fileName = GetAnnotationFileName(pdfFilePath);
                var filePath = Path.Combine(appDataPath, fileName);

                if (File.Exists(filePath))
                {
                    var json = File.ReadAllText(filePath);
                    return JsonConvert.DeserializeObject<AnnotationCollection>(json) ?? new AnnotationCollection { FilePath = pdfFilePath };
                }
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error loading annotations: {ex.Message}");
            }

            return new AnnotationCollection { FilePath = pdfFilePath };
        }

        private static string GetAnnotationFileName(string pdfFilePath)
        {
            var hash = pdfFilePath.GetHashCode().ToString("X8");
            var name = Path.GetFileNameWithoutExtension(pdfFilePath);
            return $"{name}_{hash}_annotations.json";
        }
    }
}
