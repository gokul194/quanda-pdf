using System;
using System.Globalization;
using System.Windows;
using System.Windows.Data;
using System.Windows.Input;
using QuandaPDF.ViewModels;
using QuandaPDF.Views;

namespace QuandaPDF
{
    public partial class MainWindow : Window
    {
        private readonly MainViewModel _viewModel;

        public MainWindow()
        {
            // Register the page index converter before InitializeComponent
            Resources.Add("PageIndexConverter", new PageIndexConverter());

            InitializeComponent();

            _viewModel = new MainViewModel();
            DataContext = _viewModel;

            _viewModel.RequestSignatureDialog += OnRequestSignatureDialog;
            _viewModel.RequestPageManagementDialog += OnRequestPageManagementDialog;

            // Focus search box when search panel becomes visible
            _viewModel.PropertyChanged += (s, e) =>
            {
                if (e.PropertyName == nameof(MainViewModel.IsSearchPanelVisible) && _viewModel.IsSearchPanelVisible)
                {
                    Dispatcher.BeginInvoke(new Action(() => SearchPanelControl.FocusSearchBox()));
                }
            };
        }

        private void OnWindowLoaded(object sender, RoutedEventArgs e)
        {
            // Check for command line arguments (file path)
            var args = Environment.GetCommandLineArgs();
            if (args.Length > 1 && args[1].EndsWith(".pdf", StringComparison.OrdinalIgnoreCase))
            {
                _viewModel.OpenDocument(args[1]);
            }
        }

        private void OnWindowClosing(object? sender, System.ComponentModel.CancelEventArgs e)
        {
            _viewModel.Dispose();
        }

        private void OnMainWindowDrop(object sender, DragEventArgs e)
        {
            if (e.Data.GetDataPresent(DataFormats.FileDrop))
            {
                var files = (string[])e.Data.GetData(DataFormats.FileDrop);
                _viewModel.HandleFileDrop(files);
            }
        }

        private void OnToolbarPageKeyDown(object sender, KeyEventArgs e)
        {
            if (e.Key == Key.Enter)
            {
                _viewModel.GoToPageCommand.Execute(null);
                e.Handled = true;
            }
        }

        private void OnRequestSignatureDialog(object? sender, EventArgs e)
        {
            var dialog = new SignatureDialog
            {
                Owner = this,
                DataContext = _viewModel
            };
            dialog.ShowDialog();
        }

        private void OnRequestPageManagementDialog(object? sender, EventArgs e)
        {
            var dialog = new PageManagementDialog
            {
                Owner = this,
                DataContext = _viewModel
            };
            dialog.ShowDialog();
        }

        private void OnAbout(object sender, RoutedEventArgs e)
        {
            MessageBox.Show(
                "Quanda PDF for Windows\n\n" +
                "Version 1.0.0\n\n" +
                "A full-featured PDF reader application.\n\n" +
                "Features:\n" +
                "  - PDF viewing and navigation\n" +
                "  - Text search\n" +
                "  - Bookmarks\n" +
                "  - Annotations (highlight, freehand, shapes)\n" +
                "  - Signatures\n" +
                "  - OCR text recognition\n" +
                "  - Page management\n" +
                "  - Export (PDF, Image, Text)\n" +
                "  - Dark/Light theme\n\n" +
                "Built with WPF and PDFium.",
                "About Quanda PDF",
                MessageBoxButton.OK,
                MessageBoxImage.Information);
        }
    }

    /// <summary>
    /// Converts a zero-based page index to a one-based page number for display.
    /// </summary>
    public class PageIndexConverter : IValueConverter
    {
        public object Convert(object value, Type targetType, object parameter, CultureInfo culture)
        {
            if (value is int index)
            {
                return (index + 1).ToString();
            }
            return "1";
        }

        public object ConvertBack(object value, Type targetType, object parameter, CultureInfo culture)
        {
            if (value is string str && int.TryParse(str, out int pageNum))
            {
                return pageNum - 1;
            }
            return 0;
        }
    }
}
