using System;
using System.Collections.ObjectModel;
using System.Linq;
using System.Windows.Input;
using QuandaPDF.Helpers;
using QuandaPDF.Models;
using QuandaPDF.Services;

namespace QuandaPDF.ViewModels
{
    public class BookmarkViewModel : ViewModelBase
    {
        private readonly BookmarkService _bookmarkService;
        private readonly MainViewModel _mainViewModel;
        private Bookmark? _selectedBookmark;
        private string _newBookmarkName = string.Empty;
        private bool _canBookmarkCurrentPage;

        public ObservableCollection<Bookmark> Bookmarks { get; } = new();

        public Bookmark? SelectedBookmark
        {
            get => _selectedBookmark;
            set
            {
                if (SetProperty(ref _selectedBookmark, value) && value != null)
                {
                    NavigateToBookmark(value);
                }
            }
        }

        public string NewBookmarkName
        {
            get => _newBookmarkName;
            set => SetProperty(ref _newBookmarkName, value);
        }

        public bool CanBookmarkCurrentPage
        {
            get => _canBookmarkCurrentPage;
            set => SetProperty(ref _canBookmarkCurrentPage, value);
        }

        public ICommand AddBookmarkCommand { get; }
        public ICommand RemoveBookmarkCommand { get; }
        public ICommand EditBookmarkCommand { get; }
        public ICommand ToggleBookmarkCommand { get; }
        public ICommand ClearBookmarksCommand { get; }

        public BookmarkViewModel(BookmarkService bookmarkService, MainViewModel mainViewModel)
        {
            _bookmarkService = bookmarkService;
            _mainViewModel = mainViewModel;

            AddBookmarkCommand = new RelayCommand(AddBookmark, () => _mainViewModel.IsDocumentOpen);
            RemoveBookmarkCommand = new RelayCommand<string>(RemoveBookmark);
            EditBookmarkCommand = new RelayCommand<string>(EditBookmark);
            ToggleBookmarkCommand = new RelayCommand(ToggleBookmark, () => _mainViewModel.IsDocumentOpen);
            ClearBookmarksCommand = new RelayCommand(ClearBookmarks, () => Bookmarks.Count > 0);
        }

        public void LoadBookmarksForFile(string filePath)
        {
            Bookmarks.Clear();
            var bookmarks = _bookmarkService.GetBookmarksForFile(filePath);
            foreach (var bookmark in bookmarks)
            {
                Bookmarks.Add(bookmark);
            }
            UpdateCanBookmark();
        }

        public void UpdateCanBookmark()
        {
            if (!_mainViewModel.IsDocumentOpen || string.IsNullOrEmpty(_mainViewModel.PdfService.CurrentFilePath))
            {
                CanBookmarkCurrentPage = false;
                return;
            }

            CanBookmarkCurrentPage = !_bookmarkService.HasBookmark(
                _mainViewModel.PdfService.CurrentFilePath,
                _mainViewModel.CurrentPageIndex + 1);
        }

        private void AddBookmark()
        {
            if (!_mainViewModel.IsDocumentOpen || string.IsNullOrEmpty(_mainViewModel.PdfService.CurrentFilePath))
                return;

            var name = string.IsNullOrWhiteSpace(NewBookmarkName)
                ? $"Page {_mainViewModel.CurrentPageIndex + 1}"
                : NewBookmarkName;

            var bookmark = _bookmarkService.AddBookmark(
                name,
                _mainViewModel.CurrentPageIndex + 1,
                _mainViewModel.PdfService.CurrentFilePath);

            Bookmarks.Add(bookmark);
            NewBookmarkName = string.Empty;
            UpdateCanBookmark();
        }

        private void ToggleBookmark()
        {
            if (!_mainViewModel.IsDocumentOpen || string.IsNullOrEmpty(_mainViewModel.PdfService.CurrentFilePath))
                return;

            int currentPage = _mainViewModel.CurrentPageIndex + 1;
            var existing = Bookmarks.FirstOrDefault(b => b.PageNumber == currentPage);

            if (existing != null)
            {
                _bookmarkService.RemoveBookmark(existing.Id);
                Bookmarks.Remove(existing);
            }
            else
            {
                var bookmark = _bookmarkService.AddBookmark(
                    $"Page {currentPage}",
                    currentPage,
                    _mainViewModel.PdfService.CurrentFilePath);
                Bookmarks.Add(bookmark);
            }

            UpdateCanBookmark();
        }

        private void RemoveBookmark(string? id)
        {
            if (string.IsNullOrEmpty(id)) return;

            var bookmark = Bookmarks.FirstOrDefault(b => b.Id == id);
            if (bookmark != null)
            {
                _bookmarkService.RemoveBookmark(id);
                Bookmarks.Remove(bookmark);
                UpdateCanBookmark();
            }
        }

        private void EditBookmark(string? id)
        {
            if (string.IsNullOrEmpty(id)) return;

            var bookmark = Bookmarks.FirstOrDefault(b => b.Id == id);
            if (bookmark != null && !string.IsNullOrWhiteSpace(NewBookmarkName))
            {
                _bookmarkService.UpdateBookmark(id, name: NewBookmarkName);
                bookmark.Name = NewBookmarkName;
                NewBookmarkName = string.Empty;

                // Refresh the collection to update UI
                var index = Bookmarks.IndexOf(bookmark);
                if (index >= 0)
                {
                    Bookmarks.RemoveAt(index);
                    Bookmarks.Insert(index, bookmark);
                }
            }
        }

        private void ClearBookmarks()
        {
            if (string.IsNullOrEmpty(_mainViewModel.PdfService.CurrentFilePath))
                return;

            _bookmarkService.RemoveBookmarksForFile(_mainViewModel.PdfService.CurrentFilePath);
            Bookmarks.Clear();
            UpdateCanBookmark();
        }

        private void NavigateToBookmark(Bookmark bookmark)
        {
            if (bookmark.PageNumber > 0 && bookmark.PageNumber <= _mainViewModel.PageCount)
            {
                _mainViewModel.CurrentPageIndex = bookmark.PageNumber - 1;
            }
        }
    }
}
