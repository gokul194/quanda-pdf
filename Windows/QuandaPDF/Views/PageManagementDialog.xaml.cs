using System.Windows;
using Microsoft.Win32;
using QuandaPDF.ViewModels;

namespace QuandaPDF.Views
{
    public partial class PageManagementDialog : Window
    {
        private MainViewModel? ViewModel => DataContext as MainViewModel;

        public PageManagementDialog()
        {
            InitializeComponent();
            Loaded += OnLoaded;
        }

        private void OnLoaded(object sender, RoutedEventArgs e)
        {
            UpdatePageInfo();
        }

        private void UpdatePageInfo()
        {
            if (ViewModel == null) return;

            CurrentPageText.Text = (ViewModel.CurrentPageIndex + 1).ToString();
            TotalPagesText.Text = ViewModel.PageCount.ToString();

            var pageSize = ViewModel.PdfService.GetPageSize(ViewModel.CurrentPageIndex);
            PageSizeText.Text = $"Size: {pageSize.Width:F1} x {pageSize.Height:F1} points";
        }

        private void OnPreviousPage(object sender, RoutedEventArgs e)
        {
            if (ViewModel != null && ViewModel.CurrentPageIndex > 0)
            {
                ViewModel.CurrentPageIndex--;
                UpdatePageInfo();
            }
        }

        private void OnNextPage(object sender, RoutedEventArgs e)
        {
            if (ViewModel != null && ViewModel.CurrentPageIndex < ViewModel.PageCount - 1)
            {
                ViewModel.CurrentPageIndex++;
                UpdatePageInfo();
            }
        }

        private void OnRotateLeft(object sender, RoutedEventArgs e)
        {
            ViewModel?.RotatePageLeftCommand.Execute(null);
            MessageBox.Show("Page rotated left 90 degrees.", "Rotation Applied",
                MessageBoxButton.OK, MessageBoxImage.Information);
        }

        private void OnRotateRight(object sender, RoutedEventArgs e)
        {
            ViewModel?.RotatePageRightCommand.Execute(null);
            MessageBox.Show("Page rotated right 90 degrees.", "Rotation Applied",
                MessageBoxButton.OK, MessageBoxImage.Information);
        }

        private void OnRotate180(object sender, RoutedEventArgs e)
        {
            ViewModel?.RotatePageRightCommand.Execute(null);
            ViewModel?.RotatePageRightCommand.Execute(null);
            MessageBox.Show("Page rotated 180 degrees.", "Rotation Applied",
                MessageBoxButton.OK, MessageBoxImage.Information);
        }

        private void OnExportAsPng(object sender, RoutedEventArgs e)
        {
            if (ViewModel == null) return;

            var dialog = new SaveFileDialog
            {
                Filter = "PNG Image (*.png)|*.png",
                FileName = $"page_{ViewModel.CurrentPageIndex + 1}.png"
            };

            if (dialog.ShowDialog() == true)
            {
                if (ViewModel.ExportServiceInstance.ExportPageAsPng(ViewModel.CurrentPageIndex, dialog.FileName))
                {
                    MessageBox.Show("Page exported as PNG successfully.", "Export Complete",
                        MessageBoxButton.OK, MessageBoxImage.Information);
                }
                else
                {
                    MessageBox.Show("Failed to export page.", "Export Error",
                        MessageBoxButton.OK, MessageBoxImage.Error);
                }
            }
        }

        private void OnExportAsJpeg(object sender, RoutedEventArgs e)
        {
            if (ViewModel == null) return;

            var dialog = new SaveFileDialog
            {
                Filter = "JPEG Image (*.jpg)|*.jpg",
                FileName = $"page_{ViewModel.CurrentPageIndex + 1}.jpg"
            };

            if (dialog.ShowDialog() == true)
            {
                if (ViewModel.ExportServiceInstance.ExportPageAsJpeg(ViewModel.CurrentPageIndex, dialog.FileName))
                {
                    MessageBox.Show("Page exported as JPEG successfully.", "Export Complete",
                        MessageBoxButton.OK, MessageBoxImage.Information);
                }
                else
                {
                    MessageBox.Show("Failed to export page.", "Export Error",
                        MessageBoxButton.OK, MessageBoxImage.Error);
                }
            }
        }

        private void OnDeletePage(object sender, RoutedEventArgs e)
        {
            if (ViewModel == null) return;

            var result = MessageBox.Show(
                $"Are you sure you want to delete page {ViewModel.CurrentPageIndex + 1}?\n\nThis action cannot be undone.",
                "Confirm Delete",
                MessageBoxButton.YesNo,
                MessageBoxImage.Warning);

            if (result == MessageBoxResult.Yes)
            {
                // Note: PdfiumViewer doesn't support in-place page deletion.
                // In a production app, this would use a library like iText7 or PdfSharp
                // to create a new PDF without the deleted page.
                MessageBox.Show(
                    "Page deletion requires saving a modified copy of the PDF.\n" +
                    "This feature will create a new PDF without the selected page.",
                    "Page Deletion",
                    MessageBoxButton.OK, MessageBoxImage.Information);
            }
        }

        private void OnClose(object sender, RoutedEventArgs e)
        {
            Close();
        }
    }
}
