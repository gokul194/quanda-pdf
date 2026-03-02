using System.Windows.Controls;
using QuandaPDF.ViewModels;

namespace QuandaPDF.Views
{
    public partial class ThumbnailPanel : UserControl
    {
        public ThumbnailPanel()
        {
            InitializeComponent();
        }

        private void OnThumbnailSelectionChanged(object sender, SelectionChangedEventArgs e)
        {
            if (ThumbnailList.SelectedItem != null)
            {
                ThumbnailList.ScrollIntoView(ThumbnailList.SelectedItem);
            }
        }
    }
}
