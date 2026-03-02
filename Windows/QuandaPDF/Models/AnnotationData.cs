using System;
using System.Collections.Generic;
using System.Windows;
using Newtonsoft.Json;

namespace QuandaPDF.Models
{
    public enum AnnotationType
    {
        Highlight,
        Underline,
        Strikethrough,
        FreehandDraw,
        TextNote,
        Rectangle,
        Ellipse,
        Arrow
    }

    public class SerializablePoint
    {
        [JsonProperty("x")]
        public double X { get; set; }

        [JsonProperty("y")]
        public double Y { get; set; }

        public SerializablePoint() { }

        public SerializablePoint(double x, double y)
        {
            X = x;
            Y = y;
        }

        public SerializablePoint(Point point)
        {
            X = point.X;
            Y = point.Y;
        }

        public Point ToPoint() => new Point(X, Y);
    }

    public class SerializableRect
    {
        [JsonProperty("x")]
        public double X { get; set; }

        [JsonProperty("y")]
        public double Y { get; set; }

        [JsonProperty("width")]
        public double Width { get; set; }

        [JsonProperty("height")]
        public double Height { get; set; }

        public SerializableRect() { }

        public SerializableRect(Rect rect)
        {
            X = rect.X;
            Y = rect.Y;
            Width = rect.Width;
            Height = rect.Height;
        }

        public Rect ToRect() => new Rect(X, Y, Width, Height);
    }

    public class AnnotationData
    {
        [JsonProperty("id")]
        public string Id { get; set; } = Guid.NewGuid().ToString();

        [JsonProperty("type")]
        public AnnotationType Type { get; set; }

        [JsonProperty("pageNumber")]
        public int PageNumber { get; set; }

        [JsonProperty("color")]
        public string Color { get; set; } = "#FFFF00";

        [JsonProperty("opacity")]
        public double Opacity { get; set; } = 0.5;

        [JsonProperty("strokeThickness")]
        public double StrokeThickness { get; set; } = 2.0;

        [JsonProperty("bounds")]
        public SerializableRect? Bounds { get; set; }

        [JsonProperty("points")]
        public List<SerializablePoint> Points { get; set; } = new();

        [JsonProperty("text")]
        public string Text { get; set; } = string.Empty;

        [JsonProperty("createdAt")]
        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        [JsonProperty("modifiedAt")]
        public DateTime ModifiedAt { get; set; } = DateTime.UtcNow;
    }

    public class AnnotationCollection
    {
        [JsonProperty("filePath")]
        public string FilePath { get; set; } = string.Empty;

        [JsonProperty("annotations")]
        public List<AnnotationData> Annotations { get; set; } = new();

        [JsonProperty("lastModified")]
        public DateTime LastModified { get; set; } = DateTime.UtcNow;
    }
}
