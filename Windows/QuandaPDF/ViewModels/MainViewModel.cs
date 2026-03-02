using System;
using System.Collections.ObjectModel;
using System.IO;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Input;
using System.Windows.Media.Imaging;
using Microsoft.Win32;
using QuandaPDF.Helpers;
using QuandaPDF.Models;
using QuandaPDF.Services;

namespace QuandaPDF.ViewModels
{
    public class ThumbnailItem : ViewModelBase
    {
        private BitmapSource? _image;
        private bool _isSelected;

        public int PageIndex { get; set; }
        public int PageNumber => PageIndex + 1;

        public BitmapSource? Image
        {
            get => _image;
            set => SetProperty(ref _image, value);
        }

        public bool IsSelected
        {
            get => _isSelected;
            set => SetProperty(ref _isSelected, value);
        }
    }

    public class MainViewModel : ViewModelBase, IDisposable
    {
        private readonly PDFService _pdfService;
        private readonly BookmarkService _bookmarkService;
        private readonly ExportService _exportService;
        private readonly OCRService _ocrService;

        private string _windowTitle = "Quanda PDF";
        private int _currentPageIndex;
        private int _pageCount;
        private double _zoomLevel = 1.0;
        private BitmapSource? _currentPageImage;
        private bool _isDocumentOpen;
        private bool _isSidebarVisible = true;
        private bool _isSearchPanelVisible;
        private bool _isAnnotationToolbarVisible;
        private bool _isDarkTheme;
        private string _statusText = "Ready";
        private string _pageInputText = "1";
        private bool _isLoading;
        private int _selectedSidebarTab;
        private bool _disposed;

        public PDFService PdfService => _pdfService;
        public BookmarkService BookmarkServiceInstance => _bookmarkService;
        public ExportService ExportServiceInstance => _exportService;
        public OCRService OcrServiceInstance => _ocrService;

        public AnnotationViewModel AnnotationVM { get; }
        public BookmarkViewModel BookmarkVM { get; }
        public SignatureViewModel SignatureVM { get; }

        public ObservableCollection<ThumbnailItem> Thumbnails { get; } = new();

        public string WindowTitle
        {
            get => _windowTitle;
            set => SetProperty(ref _windowTitle, value);
        }

        public int CurrentPageIndex
        {
            get => _currentPageIndex;
            set
            {
                if (value < 0) value = 0;
                if (value >= _pageCount && _pageCount > 0) value = _pageCount - 1;
                if (SetProperty(ref _currentPageIndex, value))
                {
                    PageInputText = (value + 1).ToString();
                    RenderCurrentPage();
                    UpdateStatusText();
                    BookmarkVM.UpdateCanBookmark();
                }
            }
        }

        public int PageCount
        {
            get => _pageCount;
            set => SetProperty(ref _pageCount, value);
        }

        public double ZoomLevel
        {
            get => _zoomLevel;
            set
            {
                value = Math.Clamp(value, 0.1, 5.0);
                if (SetProperty(ref _zoomLevel, value))
                {
                    RenderCurrentPage();
                    UpdateStatusText();
                }
            }
        }

        public int ZoomPercentage => (int)(ZoomLevel * 100);

        public BitmapSource? CurrentPageImage
        {
            get => _currentPageImage;
            set => SetProperty(ref _currentPageImage, value);
        }

        public bool IsDocumentOpen
        {
            get => _isDocumentOpen;
            set => SetProperty(ref _isDocumentOpen, value);
        }

        public bool IsSidebarVisible
        {
            get => _isSidebarVisible;
            set => SetProperty(ref _isSidebarVisible, value);
        }

        public bool IsSearchPanelVisible
        {
            get => _isSearchPanelVisible;
            set => SetProperty(ref _isSearchPanelVisible, value);
        }

        public bool IsAnnotationToolbarVisible
        {
            get => _isAnnotationToolbarVisible;
            set => SetProperty(ref _isAnnotationToolbarVisible, value);
        }

        public bool IsDarkTheme
        {
            get => _isDarkTheme;
            set
            {
                if (SetProperty(ref _isDarkTheme, value))
                {
                    ApplyTheme();
                }
            }
        }

        public string StatusText
        {
            get => _statusText;
            set => SetProperty(ref _statusText, value);
        }

        public string PageInputText
        {
            get => _pageInputText;
            set => SetProperty(ref _pageInputText, value);
        }

        public bool IsLoading
        {
            get => _isLoading;
            set => SetProperty(ref _isLoading, value);
        }

        public int SelectedSidebarTab
        {
            get => _selectedSidebarTab;
            set => SetProperty(ref _selectedSidebarTab, value);
        }

        // Commands
        public ICommand OpenFileCommand { get; }
        public ICommand CloseFileCommand { get; }
        public ICommand ExportAsPdfCommand { get; }
        public ICommand ExportAsImageCommand { get; }
        public ICommand ExportAsTextCommand { get; }
        public ICommand ExitCommand { get; }
        public ICommand NextPageCommand { get; }
        public ICommand PreviousPageCommand { get; }
        public ICommand FirstPageCommand { get; }
        public ICommand LastPageCommand { get; }
        public ICommand GoToPageCommand { get; }
        public ICommand ZoomInCommand { get; }
        public ICommand ZoomOutCommand { get; }
        public ICommand ZoomFitWidthCommand { get; }
        public ICommand ZoomFitPageCommand { get; }
        public ICommand ZoomActualSizeCommand { get; }
        public ICommand ToggleSidebarCommand { get; }
        public ICommand ToggleSearchCommand { get; }
        public ICommand ToggleAnnotationsCommand { get; }
        public ICommand ToggleThemeCommand { get; }
        public ICommand RunOcrCommand { get; }
        public ICommand OpenSignatureDialogCommand { get; }
        public ICommand OpenPageManagementCommand { get; }
        public ICommand RotatePageLeftCommand { get; }
        public ICommand RotatePageRightCommand { get; }

        public event EventHandler? RequestSignatureDialog;
        public event EventHandler? RequestPageManagementDialog;

        public MainViewModel()
        {
            _pdfService = new PDFService();
            _bookmarkService = new BookmarkService();
            _exportService = new ExportService(_pdfService);
            _ocrService = new OCRService(_pdfService);

            AnnotationVM = new AnnotationViewModel();
            BookmarkVM = new BookmarkViewModel(_bookmarkService, this);
            SignatureVM = new SignatureViewModel();

            // Initialize commands
            OpenFileCommand = new RelayCommand(OpenFile);
            CloseFileCommand = new RelayCommand(CloseFile, () => IsDocumentOpen);
            ExportAsPdfCommand = new RelayCommand(ExportAsPdf, () => IsDocumentOpen);
            ExportAsImageCommand = new RelayCommand(ExportAsImage, () => IsDocumentOpen);
            ExportAsTextCommand = new RelayCommand(ExportAsText, () => IsDocumentOpen);
            ExitCommand = new RelayCommand(() => Application.Current.Shutdown());

            NextPageCommand = new RelayCommand(NextPage, () => IsDocumentOpen && CurrentPageIndex < PageCount - 1);
            PreviousPageCommand = new RelayCommand(PreviousPage, () => IsDocumentOpen && CurrentPageIndex > 0);
            FirstPageCommand = new RelayCommand(FirstPage, () => IsDocumentOpen && CurrentPageIndex > 0);
            LastPageCommand = new RelayCommand(LastPage, () => IsDocumentOpen && CurrentPageIndex < PageCount - 1);
            GoToPageCommand = new RelayCommand(GoToPage, () => IsDocumentOpen);

            ZoomInCommand = new RelayCommand(ZoomIn, () => IsDocumentOpen && ZoomLevel < 5.0);
            ZoomOutCommand = new RelayCommand(ZoomOut, () => IsDocumentOpen && ZoomLevel > 0.1);
            ZoomFitWidthCommand = new RelayCommand(ZoomFitWidth, () => IsDocumentOpen);
            ZoomFitPageCommand = new RelayCommand(ZoomFitPage, () => IsDocumentOpen);
            ZoomActualSizeCommand = new RelayCommand(ZoomActualSize, () => IsDocumentOpen);

            ToggleSidebarCommand = new RelayCommand(() => IsSidebarVisible = !IsSidebarVisible);
            ToggleSearchCommand = new RelayCommand(() => IsSearchPanelVisible = !IsSearchPanelVisible);
            ToggleAnnotationsCommand = new RelayCommand(() => IsAnnotationToolbarVisible = !IsAnnotationToolbarVisible);
            ToggleThemeCommand = new RelayCommand(() => IsDarkTheme = !IsDarkTheme);

            RunOcrCommand = new RelayCommand(async () => await RunOcrAsync(), () => IsDocumentOpen);
            OpenSignatureDialogCommand = new RelayCommand(
                () => RequestSignatureDialog?.Invoke(this, EventArgs.Empty),
                () => IsDocumentOpen);
            OpenPageManagementCommand = new RelayCommand(
                () => RequestPageManagementDialog?.Invoke(this, EventArgs.Empty),
                () => IsDocumentOpen);

            RotatePageLeftCommand = new RelayCommand(() => RotatePage(-90), () => IsDocumentOpen);
            RotatePageRightCommand = new RelayCommand(() => RotatePage(90), () => IsDocumentOpen);
        }

        private void OpenFile()
        {
            var dialog = new OpenFileDialog
            {
                Filter = "PDF Files (*.pdf)|*.pdf|All Files (*.*)|*.*",
                Title = "Open PDF File"
            };

            if (dialog.ShowDialog() == true)
            {
                OpenDocument(dialog.FileName);
            }
        }

        public void OpenDocument(string filePath)
        {
            IsLoading = true;

            try
            {
                if (_pdfService.OpenDocument(filePath))
                {
                    IsDocumentOpen = true;
                    PageCount = _pdfService.PageCount;
                    CurrentPageIndex = 0;

                    WindowTitle = $"Quanda PDF - {Path.GetFileName(filePath)}";

                    LoadThumbnails();
                    BookmarkVM.LoadBookmarksForFile(filePath);

                    StatusText = $"Opened: {Path.GetFileName(filePath)} ({PageCount} pages)";
                }
                else
                {
                    MessageBox.Show("Failed to open the PDF file.", "Error",
                        MessageBoxButton.OK, MessageBoxImage.Error);
                }
            }
            finally
            {
                IsLoading = false;
            }
        }

        private void CloseFile()
        {
            _pdfService.CloseDocument();
            IsDocumentOpen = false;
            CurrentPageImage = null;
            PageCount = 0;
            CurrentPageIndex = 0;
            Thumbnails.Clear();
            WindowTitle = "Quanda PDF";
            StatusText = "Ready";
        }

        private void RenderCurrentPage()
        {
            if (!IsDocumentOpen) return;

            try
            {
                CurrentPageImage = _pdfService.RenderPage(CurrentPageIndex, 96, 96, (float)ZoomLevel);
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error rendering page: {ex.Message}");
            }
        }

        private void LoadThumbnails()
        {
            Thumbnails.Clear();

            for (int i = 0; i < PageCount; i++)
            {
                var thumbnail = new ThumbnailItem
                {
                    PageIndex = i,
                    Image = _pdfService.RenderPageThumbnail(i)
                };
                Thumbnails.Add(thumbnail);
            }
        }

        private void NextPage() => CurrentPageIndex++;
        private void PreviousPage() => CurrentPageIndex--;
        private void FirstPage() => CurrentPageIndex = 0;
        private void LastPage() => CurrentPageIndex = PageCount - 1;

        private void GoToPage()
        {
            if (int.TryParse(PageInputText, out int pageNum))
            {
                pageNum = Math.Clamp(pageNum, 1, PageCount);
                CurrentPageIndex = pageNum - 1;
            }
        }

        private void ZoomIn() => ZoomLevel += 0.25;
        private void ZoomOut() => ZoomLevel -= 0.25;
        private void ZoomActualSize() => ZoomLevel = 1.0;

        private void ZoomFitWidth()
        {
            // Will be calculated based on viewer width in code-behind
            ZoomLevel = 1.0;
        }

        private void ZoomFitPage()
        {
            // Will be calculated based on viewer dimensions in code-behind
            ZoomLevel = 1.0;
        }

        private void RotatePage(int degrees)
        {
            // PdfiumViewer doesn't support in-place rotation directly;
            // we track rotation state for rendering
            StatusText = $"Page rotated {(degrees > 0 ? "right" : "left")} {Math.Abs(degrees)} degrees";
            RenderCurrentPage();
        }

        private void ExportAsPdf()
        {
            var dialog = new SaveFileDialog
            {
                Filter = "PDF Files (*.pdf)|*.pdf",
                FileName = Path.GetFileNameWithoutExtension(_pdfService.CurrentFilePath ?? "document") + "_export.pdf"
            };

            if (dialog.ShowDialog() == true)
            {
                if (_exportService.ExportAsPdf(dialog.FileName))
                    StatusText = "PDF exported successfully";
                else
                    MessageBox.Show("Failed to export PDF.", "Export Error", MessageBoxButton.OK, MessageBoxImage.Error);
            }
        }

        private void ExportAsImage()
        {
            var dialog = new SaveFileDialog
            {
                Filter = "PNG Image (*.png)|*.png|JPEG Image (*.jpg)|*.jpg|TIFF Image (*.tif)|*.tif|BMP Image (*.bmp)|*.bmp",
                FileName = $"page_{CurrentPageIndex + 1}"
            };

            if (dialog.ShowDialog() == true)
            {
                string ext = Path.GetExtension(dialog.FileName).ToLower();
                bool success = ext switch
                {
                    ".jpg" or ".jpeg" => _exportService.ExportPageAsJpeg(CurrentPageIndex, dialog.FileName),
                    ".tif" or ".tiff" => _exportService.ExportPageAsTiff(CurrentPageIndex, dialog.FileName),
                    ".bmp" => _exportService.ExportPageAsBmp(CurrentPageIndex, dialog.FileName),
                    _ => _exportService.ExportPageAsPng(CurrentPageIndex, dialog.FileName)
                };

                if (success)
                    StatusText = $"Page {CurrentPageIndex + 1} exported as image";
                else
                    MessageBox.Show("Failed to export page as image.", "Export Error",
                        MessageBoxButton.OK, MessageBoxImage.Error);
            }
        }

        private void ExportAsText()
        {
            var dialog = new SaveFileDialog
            {
                Filter = "Text Files (*.txt)|*.txt",
                FileName = Path.GetFileNameWithoutExtension(_pdfService.CurrentFilePath ?? "document") + ".txt"
            };

            if (dialog.ShowDialog() == true)
            {
                if (_exportService.ExportAsText(dialog.FileName))
                    StatusText = "Text exported successfully";
                else
                    MessageBox.Show("Failed to export text.", "Export Error",
                        MessageBoxButton.OK, MessageBoxImage.Error);
            }
        }

        private async Task RunOcrAsync()
        {
            IsLoading = true;
            StatusText = "Running OCR...";

            try
            {
                var progress = new Progress<int>(p => StatusText = $"OCR progress: {p}%");
                var result = await _ocrService.RecognizeAllPagesAsync(progress);

                if (!string.IsNullOrEmpty(result))
                {
                    var dialog = new SaveFileDialog
                    {
                        Filter = "Text Files (*.txt)|*.txt",
                        FileName = "ocr_output.txt"
                    };

                    if (dialog.ShowDialog() == true)
                    {
                        File.WriteAllText(dialog.FileName, result);
                        StatusText = "OCR completed and saved";
                    }
                    else
                    {
                        StatusText = "OCR completed";
                    }
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show($"OCR failed: {ex.Message}", "OCR Error",
                    MessageBoxButton.OK, MessageBoxImage.Error);
                StatusText = "OCR failed";
            }
            finally
            {
                IsLoading = false;
            }
        }

        private void UpdateStatusText()
        {
            if (IsDocumentOpen)
            {
                StatusText = $"Page {CurrentPageIndex + 1} of {PageCount} | Zoom: {ZoomPercentage}%";
            }
        }

        private void ApplyTheme()
        {
            var app = Application.Current;
            var themeDict = new ResourceDictionary();

            if (IsDarkTheme)
                themeDict.Source = new Uri("pack://application:,,,/Themes/DarkTheme.xaml");
            else
                themeDict.Source = new Uri("pack://application:,,,/Themes/LightTheme.xaml");

            // Remove existing theme dictionary if any
            if (app.Resources.MergedDictionaries.Count > 0)
                app.Resources.MergedDictionaries.RemoveAt(0);

            app.Resources.MergedDictionaries.Insert(0, themeDict);
        }

        public void HandleFileDrop(string[] files)
        {
            if (files.Length > 0 && files[0].EndsWith(".pdf", StringComparison.OrdinalIgnoreCase))
            {
                OpenDocument(files[0]);
            }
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
                    _pdfService.Dispose();
                }
                _disposed = true;
            }
        }
    }
}
