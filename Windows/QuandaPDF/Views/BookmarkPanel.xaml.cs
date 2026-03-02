using System.Windows.Controls;
using System.Windows.Input;

namespace QuandaPDF.Views
{
    public partial class BookmarkPanel : UserControl
    {
        public BookmarkPanel()
        {
            InitializeComponent();
        }

        private void OnBookmarkNameKeyDown(object sender, KeyEventArgs e)
        {
            if (e.Key == Key.Enter)
            {
                var vm = DataContext as ViewModels.MainViewModel;
                vm?.BookmarkVM.AddBookmarkCommand.Execute(null);
                e.Handled = true;
            }
        }
    }
}
