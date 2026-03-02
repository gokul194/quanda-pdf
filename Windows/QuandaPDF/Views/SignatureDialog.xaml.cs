using System.Windows;
using QuandaPDF.Models;
using QuandaPDF.ViewModels;

namespace QuandaPDF.Views
{
    public partial class SignatureDialog : Window
    {
        private MainViewModel? ViewModel => DataContext as MainViewModel;

        public SignatureDialog()
        {
            InitializeComponent();
        }

        private void OnSaveSignature(object sender, RoutedEventArgs e)
        {
            if (ViewModel == null) return;

            var strokes = SignatureCanvasControl.GetStrokes();
            if (strokes.Count == 0)
            {
                MessageBox.Show("Please draw a signature first.", "No Signature",
                    MessageBoxButton.OK, MessageBoxImage.Information);
                return;
            }

            ViewModel.SignatureVM.SaveSignatureFromInkCanvas(
                strokes,
                SignatureCanvasControl.CanvasWidth,
                SignatureCanvasControl.CanvasHeight);

            SignatureCanvasControl.ClearCanvas();
            MessageBox.Show("Signature saved successfully!", "Saved",
                MessageBoxButton.OK, MessageBoxImage.Information);
        }

        private void OnPlaceSignature(object sender, RoutedEventArgs e)
        {
            if (ViewModel == null) return;

            var button = sender as FrameworkElement;
            var signature = button?.DataContext as SignatureData;

            if (signature != null)
            {
                ViewModel.SignatureVM.SelectedSignature = signature;
                ViewModel.SignatureVM.IsPlacingSignature = true;
                DialogResult = true;
                Close();
            }
        }

        private void OnDeleteSignature(object sender, RoutedEventArgs e)
        {
            var button = sender as FrameworkElement;
            var signature = button?.DataContext as SignatureData;

            if (signature != null)
            {
                var result = MessageBox.Show(
                    $"Delete signature '{signature.Name}'?",
                    "Confirm Delete",
                    MessageBoxButton.YesNo,
                    MessageBoxImage.Question);

                if (result == MessageBoxResult.Yes)
                {
                    ViewModel?.SignatureVM.DeleteSignatureCommand.Execute(signature.Id);
                }
            }
        }

        private void OnClose(object sender, RoutedEventArgs e)
        {
            DialogResult = false;
            Close();
        }
    }
}
