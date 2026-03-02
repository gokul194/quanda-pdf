using System;
using Newtonsoft.Json;

namespace QuandaPDF.Models
{
    public class Bookmark
    {
        [JsonProperty("id")]
        public string Id { get; set; } = Guid.NewGuid().ToString();

        [JsonProperty("name")]
        public string Name { get; set; } = string.Empty;

        [JsonProperty("pageNumber")]
        public int PageNumber { get; set; }

        [JsonProperty("filePath")]
        public string FilePath { get; set; } = string.Empty;

        [JsonProperty("createdAt")]
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        [JsonProperty("color")]
        public string Color { get; set; } = "#FFD700";

        [JsonProperty("notes")]
        public string Notes { get; set; } = string.Empty;

        public override string ToString()
        {
            return $"{Name} (Page {PageNumber})";
        }
    }

    public class BookmarkCollection
    {
        [JsonProperty("bookmarks")]
        public List<Bookmark> Bookmarks { get; set; } = new();

        [JsonProperty("lastModified")]
        public DateTime LastModified { get; set; } = DateTime.UtcNow;
    }
}
