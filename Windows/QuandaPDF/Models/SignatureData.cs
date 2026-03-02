using System;
using System.Collections.Generic;
using Newtonsoft.Json;

namespace QuandaPDF.Models
{
    public class SignatureStroke
    {
        [JsonProperty("points")]
        public List<SerializablePoint> Points { get; set; } = new();

        [JsonProperty("color")]
        public string Color { get; set; } = "#000000";

        [JsonProperty("thickness")]
        public double Thickness { get; set; } = 2.0;
    }

    public class SignatureData
    {
        [JsonProperty("id")]
        public string Id { get; set; } = Guid.NewGuid().ToString();

        [JsonProperty("name")]
        public string Name { get; set; } = string.Empty;

        [JsonProperty("strokes")]
        public List<SignatureStroke> Strokes { get; set; } = new();

        [JsonProperty("imageBase64")]
        public string? ImageBase64 { get; set; }

        [JsonProperty("createdAt")]
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        [JsonProperty("width")]
        public double Width { get; set; }

        [JsonProperty("height")]
        public double Height { get; set; }
    }

    public class SignaturePlacement
    {
        [JsonProperty("signatureId")]
        public string SignatureId { get; set; } = string.Empty;

        [JsonProperty("pageNumber")]
        public int PageNumber { get; set; }

        [JsonProperty("position")]
        public SerializablePoint Position { get; set; } = new();

        [JsonProperty("scale")]
        public double Scale { get; set; } = 1.0;

        [JsonProperty("imageBase64")]
        public string? ImageBase64 { get; set; }
    }

    public class SignatureCollection
    {
        [JsonProperty("signatures")]
        public List<SignatureData> Signatures { get; set; } = new();

        [JsonProperty("lastModified")]
        public DateTime LastModified { get; set; } = DateTime.UtcNow;
    }
}
