using System.Collections.Generic;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using QuandaPDF.Services;
using QuandaPDF.ViewModels;

namespace QuandaPDF.Views
{
    public partial class SearchPanel : UserControl
    {
        private List<SearchResult> _searchResults = new();

        private MainViewModel? ViewModel => DataContext as MainViewModel;

        public SearchPanel()
        {
            InitializeComponent();
        }

        private void OnSearchClick(object sender, RoutedEventArgs e)
        {
            PerformSearch();
        }

        private void OnSearchKeyDown(object sender, KeyEventArgs e)
        {
            if (e.Key == Key.Enter)
            {
                PerformSearch();
                e.Handled = true;
            }
            else if (e.Key == Key.Escape)
            {
                OnCloseSearch(sender, e);
            }
        }

        private void PerformSearch()
        {
            if (ViewModel == null || !ViewModel.IsDocumentOpen) return;

            var searchTerm = SearchTextBox.Text?.Trim();
            if (string.IsNullOrEmpty(searchTerm))
            {
                _searchResults.Clear();
                SearchResultsList.ItemsSource = null;
                ResultCountText.Text = "Type to search";
                return;
            }

            bool caseSensitive = CaseSensitiveCheckBox.IsChecked == true;
            _searchResults = ViewModel.PdfService.SearchText(searchTerm, caseSensitive);

            SearchResultsList.ItemsSource = _searchResults;

            ResultCountText.Text = _searchResults.Count == 0
                ? "No results found"
                : $"{_searchResults.Count} result{(_searchResults.Count != 1 ? "s" : "")} found";
        }

        private void OnSearchResultSelected(object sender, SelectionChangedEventArgs e)
        {
            if (SearchResultsList.SelectedItem is SearchResult result && ViewModel != null)
            {
                ViewModel.CurrentPageIndex = result.PageIndex;
            }
        }

        private void OnCloseSearch(object sender, RoutedEventArgs e)
        {
            if (ViewModel != null)
            {
                ViewModel.IsSearchPanelVisible = false;
            }
        }

        public void FocusSearchBox()
        {
            SearchTextBox.Focus();
            SearchTextBox.SelectAll();
        }
    }
}
