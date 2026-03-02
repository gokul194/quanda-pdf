using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using Newtonsoft.Json;
using QuandaPDF.Models;

namespace QuandaPDF.Services
{
    public class BookmarkService
    {
        private readonly string _bookmarkFilePath;
        private BookmarkCollection _collection;

        public BookmarkService()
        {
            var appDataPath = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
                "QuandaPDF");

            Directory.CreateDirectory(appDataPath);
            _bookmarkFilePath = Path.Combine(appDataPath, "bookmarks.json");
            _collection = LoadBookmarks();
        }

        public List<Bookmark> GetAllBookmarks()
        {
            return _collection.Bookmarks.OrderBy(b => b.CreatedAt).ToList();
        }

        public List<Bookmark> GetBookmarksForFile(string filePath)
        {
            return _collection.Bookmarks
                .Where(b => string.Equals(b.FilePath, filePath, StringComparison.OrdinalIgnoreCase))
                .OrderBy(b => b.PageNumber)
                .ToList();
        }

        public Bookmark AddBookmark(string name, int pageNumber, string filePath, string color = "#FFD700", string notes = "")
        {
            var bookmark = new Bookmark
            {
                Name = name,
                PageNumber = pageNumber,
                FilePath = filePath,
                Color = color,
                Notes = notes,
                CreatedAt = DateTime.UtcNow
            };

            _collection.Bookmarks.Add(bookmark);
            SaveBookmarks();
            return bookmark;
        }

        public bool UpdateBookmark(string id, string? name = null, string? color = null, string? notes = null)
        {
            var bookmark = _collection.Bookmarks.FirstOrDefault(b => b.Id == id);
            if (bookmark == null)
                return false;

            if (name != null) bookmark.Name = name;
            if (color != null) bookmark.Color = color;
            if (notes != null) bookmark.Notes = notes;

            SaveBookmarks();
            return true;
        }

        public bool RemoveBookmark(string id)
        {
            var bookmark = _collection.Bookmarks.FirstOrDefault(b => b.Id == id);
            if (bookmark == null)
                return false;

            _collection.Bookmarks.Remove(bookmark);
            SaveBookmarks();
            return true;
        }

        public bool HasBookmark(string filePath, int pageNumber)
        {
            return _collection.Bookmarks.Any(b =>
                string.Equals(b.FilePath, filePath, StringComparison.OrdinalIgnoreCase) &&
                b.PageNumber == pageNumber);
        }

        public void RemoveBookmarksForFile(string filePath)
        {
            _collection.Bookmarks.RemoveAll(b =>
                string.Equals(b.FilePath, filePath, StringComparison.OrdinalIgnoreCase));
            SaveBookmarks();
        }

        private BookmarkCollection LoadBookmarks()
        {
            try
            {
                if (File.Exists(_bookmarkFilePath))
                {
                    var json = File.ReadAllText(_bookmarkFilePath);
                    return JsonConvert.DeserializeObject<BookmarkCollection>(json) ?? new BookmarkCollection();
                }
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error loading bookmarks: {ex.Message}");
            }
            return new BookmarkCollection();
        }

        private void SaveBookmarks()
        {
            try
            {
                _collection.LastModified = DateTime.UtcNow;
                var json = JsonConvert.SerializeObject(_collection, Formatting.Indented);
                File.WriteAllText(_bookmarkFilePath, json);
            }
            catch (Exception ex)
            {
                System.Diagnostics.Debug.WriteLine($"Error saving bookmarks: {ex.Message}");
            }
        }
    }
}
