using System.Windows;
using System.Windows.Controls;
using System.Windows.Ink;
using System.Windows.Media;

namespace QuandaPDF.Views
{
    public partial class SignatureCanvas : UserControl
    {
        public SignatureCanvas()
        {
            InitializeComponent();
        }

        public StrokeCollection GetStrokes()
        {
            return SignatureInkCanvas.Strokes;
        }

        public void ClearCanvas()
        {
            SignatureInkCanvas.Strokes.Clear();
            PlaceholderText.Visibility = Visibility.Visible;
        }

        public double CanvasWidth => SignatureInkCanvas.ActualWidth > 0 ? SignatureInkCanvas.ActualWidth : 400;
        public double CanvasHeight => SignatureInkCanvas.ActualHeight > 0 ? SignatureInkCanvas.ActualHeight : 150;

        private void OnStrokeCollected(object sender, InkCanvasStrokeCollectedEventArgs e)
        {
            PlaceholderText.Visibility = Visibility.Collapsed;
        }

        private void SetBlackInk(object sender, RoutedEventArgs e)
        {
            SignatureInkCanvas.DefaultDrawingAttributes.Color = Colors.Black;
        }

        private void SetBlueInk(object sender, RoutedEventArgs e)
        {
            SignatureInkCanvas.DefaultDrawingAttributes.Color = Color.FromRgb(30, 58, 138);
        }

        private void SetRedInk(object sender, RoutedEventArgs e)
        {
            SignatureInkCanvas.DefaultDrawingAttributes.Color = Color.FromRgb(220, 38, 38);
        }

        private void OnStrokeWidthChanged(object sender, RoutedPropertyChangedEventArgs<double> e)
        {
            if (SignatureInkCanvas != null)
            {
                SignatureInkCanvas.DefaultDrawingAttributes.Width = e.NewValue;
                SignatureInkCanvas.DefaultDrawingAttributes.Height = e.NewValue;
            }
        }

        private void OnClearCanvas(object sender, RoutedEventArgs e)
        {
            ClearCanvas();
        }
    }
}
