require 'zlib'

# Pure Ruby PNG generator - no external dependencies
# Creates professional Quanda brand logo

class PNGWriter
  def initialize(width, height)
    @width = width
    @height = height
    @pixels = Array.new(height) { Array.new(width) { [0, 0, 0, 255] } }
  end

  def set_pixel(x, y, r, g, b, a = 255)
    return unless x >= 0 && x < @width && y >= 0 && y < @height
    @pixels[y][x] = [r.clamp(0, 255).to_i, g.clamp(0, 255).to_i, b.clamp(0, 255).to_i, a.clamp(0, 255).to_i]
  end

  def get_pixel(x, y)
    return [0, 0, 0, 0] unless x >= 0 && x < @width && y >= 0 && y < @height
    @pixels[y][x]
  end

  def blend_pixel(x, y, r, g, b, a)
    return unless x >= 0 && x < @width && y >= 0 && y < @height
    existing = @pixels[y][x]
    alpha = a / 255.0
    inv = 1.0 - alpha
    @pixels[y][x] = [
      (existing[0] * inv + r * alpha).to_i.clamp(0, 255),
      (existing[1] * inv + g * alpha).to_i.clamp(0, 255),
      (existing[2] * inv + b * alpha).to_i.clamp(0, 255),
      255
    ]
  end

  def fill_rect(x1, y1, x2, y2, r, g, b, a = 255)
    (y1.to_i..y2.to_i).each do |y|
      (x1.to_i..x2.to_i).each do |x|
        if a == 255
          set_pixel(x, y, r, g, b, a)
        else
          blend_pixel(x, y, r, g, b, a)
        end
      end
    end
  end

  def fill_circle(cx, cy, radius, r, g, b, a = 255)
    r2 = radius * radius
    ((cy - radius - 1).to_i..(cy + radius + 1).to_i).each do |y|
      ((cx - radius - 1).to_i..(cx + radius + 1).to_i).each do |x|
        dx = x - cx
        dy = y - cy
        dist2 = dx * dx + dy * dy
        if dist2 <= r2
          # Anti-aliasing at edges
          edge_dist = Math.sqrt(dist2) - radius
          if edge_dist > -1.5 && edge_dist < 0
            aa = (-edge_dist / 1.5 * a).to_i
            blend_pixel(x, y, r, g, b, aa)
          else
            blend_pixel(x, y, r, g, b, a)
          end
        elsif dist2 <= (radius + 1.5) ** 2
          edge_dist = Math.sqrt(dist2) - radius
          aa = ((1.5 - edge_dist) / 1.5 * a).to_i
          blend_pixel(x, y, r, g, b, aa) if aa > 0
        end
      end
    end
  end

  def fill_ring(cx, cy, outer_r, inner_r, r, g, b, a = 255)
    outer_r2 = outer_r * outer_r
    inner_r2 = inner_r * inner_r
    ((cy - outer_r - 2).to_i..(cy + outer_r + 2).to_i).each do |y|
      ((cx - outer_r - 2).to_i..(cx + outer_r + 2).to_i).each do |x|
        dx = x - cx
        dy = y - cy
        dist = Math.sqrt(dx * dx + dy * dy)

        if dist >= inner_r && dist <= outer_r
          # Inside ring
          # Anti-alias outer edge
          outer_aa = [(outer_r - dist + 1.0).clamp(0.0, 1.0), 1.0].min
          # Anti-alias inner edge
          inner_aa = [(dist - inner_r + 1.0).clamp(0.0, 1.0), 1.0].min
          final_a = (a * outer_aa * inner_aa).to_i
          blend_pixel(x, y, r, g, b, final_a)
        elsif dist < inner_r && dist > inner_r - 1.5
          aa = ((inner_r - dist) / 1.5 * a).to_i
          blend_pixel(x, y, r, g, b, aa) if aa > 0
        elsif dist > outer_r && dist < outer_r + 1.5
          aa = ((outer_r + 1.5 - dist) / 1.5 * a).to_i
          blend_pixel(x, y, r, g, b, aa) if aa > 0
        end
      end
    end
  end

  def fill_rounded_rect(x1, y1, x2, y2, radius, r, g, b, a = 255)
    (y1.to_i..y2.to_i).each do |y|
      (x1.to_i..x2.to_i).each do |x|
        # Check if in corner regions
        in_shape = true
        corner_cx = corner_cy = 0

        if x < x1 + radius && y < y1 + radius
          corner_cx = x1 + radius; corner_cy = y1 + radius
        elsif x > x2 - radius && y < y1 + radius
          corner_cx = x2 - radius; corner_cy = y1 + radius
        elsif x < x1 + radius && y > y2 - radius
          corner_cx = x1 + radius; corner_cy = y2 - radius
        elsif x > x2 - radius && y > y2 - radius
          corner_cx = x2 - radius; corner_cy = y2 - radius
        else
          corner_cx = -1
        end

        if corner_cx >= 0
          dist = Math.sqrt((x - corner_cx) ** 2 + (y - corner_cy) ** 2)
          if dist > radius + 1
            in_shape = false
          elsif dist > radius - 1
            aa = ((radius + 1 - dist) / 2.0 * a).to_i
            blend_pixel(x, y, r, g, b, aa)
            next
          end
        end

        if in_shape
          blend_pixel(x, y, r, g, b, a)
        end
      end
    end
  end

  def fill_rotated_rect(cx, cy, w, h, angle_deg, r, g, b, a = 255)
    angle = angle_deg * Math::PI / 180.0
    cos_a = Math.cos(angle)
    sin_a = Math.sin(angle)
    half_diag = Math.sqrt(w * w + h * h) / 2.0

    ((cy - half_diag - 1).to_i..(cy + half_diag + 1).to_i).each do |y|
      ((cx - half_diag - 1).to_i..(cx + half_diag + 1).to_i).each do |x|
        # Transform to local coords
        dx = x - cx
        dy = y - cy
        local_x = dx * cos_a + dy * sin_a
        local_y = -dx * sin_a + dy * cos_a

        if local_x.abs <= w / 2.0 && local_y.abs <= h / 2.0
          blend_pixel(x, y, r, g, b, a)
        end
      end
    end
  end

  def gradient_fill_rounded_rect(x1, y1, x2, y2, radius, colors)
    # colors = [[r,g,b,a, position], ...] where position is 0.0-1.0
    (y1.to_i..y2.to_i).each do |y|
      (x1.to_i..x2.to_i).each do |x|
        # Check corners
        in_shape = true
        corner_cx = corner_cy = 0

        if x < x1 + radius && y < y1 + radius
          corner_cx = x1 + radius; corner_cy = y1 + radius
        elsif x > x2 - radius && y < y1 + radius
          corner_cx = x2 - radius; corner_cy = y1 + radius
        elsif x < x1 + radius && y > y2 - radius
          corner_cx = x1 + radius; corner_cy = y2 - radius
        elsif x > x2 - radius && y > y2 - radius
          corner_cx = x2 - radius; corner_cy = y2 - radius
        else
          corner_cx = -1
        end

        if corner_cx >= 0
          dist = Math.sqrt((x - corner_cx) ** 2 + (y - corner_cy) ** 2)
          next if dist > radius + 1
        end

        # Diagonal gradient (top-left to bottom-right)
        t = ((x - x1) / (x2 - x1).to_f * 0.5 + (1.0 - (y - y1) / (y2 - y1).to_f) * 0.5).clamp(0.0, 1.0)

        # Interpolate colors
        c1 = colors[0]
        c2 = colors[-1]
        colors.each_cons(2) do |a_c, b_c|
          if t >= a_c[4] && t <= b_c[4]
            c1 = a_c
            c2 = b_c
            break
          end
        end

        local_t = if c2[4] == c1[4] then 0.0 else ((t - c1[4]) / (c2[4] - c1[4])).clamp(0.0, 1.0) end
        cr = (c1[0] + (c2[0] - c1[0]) * local_t).to_i
        cg = (c1[1] + (c2[1] - c1[1]) * local_t).to_i
        cb = (c1[2] + (c2[2] - c1[2]) * local_t).to_i
        ca = (c1[3] + (c2[3] - c1[3]) * local_t).to_i

        set_pixel(x, y, cr, cg, cb, ca)
      end
    end
  end

  def save(path)
    raw = ""
    @height.times do |y|
      raw << "\0" # Filter: None
      @width.times do |x|
        p = @pixels[y][x]
        raw << [p[0], p[1], p[2], p[3]].pack("CCCC")
      end
    end

    compressed = Zlib::Deflate.deflate(raw)

    File.open(path, "wb") do |f|
      f.write("\x89PNG\r\n\x1A\n")
      write_chunk(f, "IHDR", [@width, @height, 8, 6, 0, 0, 0].pack("NNCCCCC"))
      write_chunk(f, "IDAT", compressed)
      write_chunk(f, "IEND", "")
    end
  end

  private

  def write_chunk(f, type, data)
    f.write([data.length].pack("N"))
    chunk = type + data
    f.write(chunk)
    f.write([Zlib.crc32(chunk)].pack("N"))
  end
end

def create_quanda_logo(size)
  img = PNGWriter.new(size, size)
  s = size.to_f

  # Colors
  navy      = [20, 43, 140]       # Deep navy
  blue      = [26, 82, 217]       # Vibrant blue
  bright    = [38, 115, 242]      # Bright blue
  white     = [255, 255, 255]

  # ================================
  # BACKGROUND - Gradient rounded square
  # ================================
  corner_r = s * 0.22
  gradient_colors = [
    [navy[0], navy[1], navy[2], 255, 0.0],
    [blue[0], blue[1], blue[2], 255, 0.55],
    [bright[0], bright[1], bright[2], 255, 1.0],
  ]
  img.gradient_fill_rounded_rect(0, 0, s - 1, s - 1, corner_r, gradient_colors)

  # Subtle light glow (top-left quadrant)
  glow_cx = s * 0.3
  glow_cy = s * 0.3
  glow_r = s * 0.45
  ((glow_cy - glow_r).to_i..(glow_cy + glow_r).to_i).each do |y|
    ((glow_cx - glow_r).to_i..(glow_cx + glow_r).to_i).each do |x|
      dist = Math.sqrt((x - glow_cx) ** 2 + (y - glow_cy) ** 2)
      if dist < glow_r
        alpha = ((1.0 - dist / glow_r) ** 2 * 30).to_i
        img.blend_pixel(x, y, 255, 255, 255, alpha) if alpha > 0
      end
    end
  end

  # ================================
  # "Q" LETTERFORM - Bold, modern
  # ================================
  center_x = s * 0.44
  center_y = s * 0.50
  outer_r = s * 0.27
  inner_r = s * 0.165

  # White ring (the Q circle)
  img.fill_ring(center_x, center_y, outer_r, inner_r, *white)

  # Q tail - diagonal bar extending from lower-right
  tail_w = (outer_r - inner_r) * 1.15
  tail_h = outer_r * 1.05
  tail_cx = center_x + outer_r * 0.62
  tail_cy = center_y + outer_r * 0.62
  img.fill_rotated_rect(tail_cx, tail_cy, tail_w, tail_h, 45, *white)

  # ================================
  # DOCUMENT ICON - top-right area
  # ================================
  doc_x = (center_x + outer_r * 0.85).to_i
  doc_y = (center_y - outer_r * 1.1).to_i
  doc_w = (s * 0.16).to_i
  doc_h = (s * 0.20).to_i
  fold = (s * 0.045).to_i

  # Document body (white, slight transparency)
  (doc_y...(doc_y + doc_h)).each do |y|
    (doc_x...(doc_x + doc_w)).each do |x|
      # Cut corner for fold
      if y < doc_y + fold && x > doc_x + doc_w - fold
        dx = x - (doc_x + doc_w - fold)
        dy = (doc_y + fold) - y
        next if dx + dy > fold
      end
      img.blend_pixel(x, y, 255, 255, 255, 230)
    end
  end

  # Fold triangle
  (doc_y..(doc_y + fold)).each do |y|
    ((doc_x + doc_w - fold)..(doc_x + doc_w)).each do |x|
      dx = x - (doc_x + doc_w - fold)
      dy = y - doc_y
      if dx + dy <= fold && dx >= 0 && dy >= 0
        img.blend_pixel(x, y, blue[0], blue[1], blue[2], 140)
      end
    end
  end

  # Document lines
  line_h = [2, (s * 0.008).to_i].max
  3.times do |i|
    line_y = doc_y + (doc_h * (0.35 + i * 0.2)).to_i
    line_w = doc_w * (0.65 - i * 0.1)
    line_x = doc_x + (doc_w * 0.15).to_i
    img.fill_rect(line_x, line_y, line_x + line_w, line_y + line_h, blue[0], blue[1], blue[2], 90)
  end

  # ================================
  # ACCENT DOT - small bright dot for polish
  # ================================
  dot_r = s * 0.025
  dot_x = center_x + outer_r * 1.35
  dot_y = center_y + outer_r * 1.15
  img.fill_circle(dot_x, dot_y, dot_r, 100, 200, 255, 180)

  img
end

# ================================
# GENERATE ALL SIZES
# ================================
base = "/Users/gokul/Claude/Quanda PDF"

# Master logos
[1024, 512, 256, 128].each do |size|
  logo = create_quanda_logo(size)
  path = "#{base}/QuandaLogo-#{size}.png"
  logo.save(path)
  puts "Created #{size}x#{size} master logo"
end

# Android icons
android_res = "#{base}/Android/app/src/main/res"
{ "mipmap-mdpi" => 48, "mipmap-hdpi" => 72, "mipmap-xhdpi" => 96, "mipmap-xxhdpi" => 144, "mipmap-xxxhdpi" => 192 }.each do |folder, size|
  logo = create_quanda_logo(size)
  ["ic_launcher.png", "ic_launcher_round.png"].each do |name|
    path = "#{android_res}/#{folder}/#{name}"
    logo.save(path)
  end
  puts "Created #{size}x#{size} Android icons in #{folder}"
end

# macOS
logo = create_quanda_logo(512)
logo.save("#{base}/macOS/Quanda PDF.app/Contents/Resources/AppIcon.png")
puts "Created macOS app icon"

# iOS
{ 1024 => "AppIcon-1024", 180 => "AppIcon-180", 167 => "AppIcon-167", 152 => "AppIcon-152", 120 => "AppIcon-120" }.each do |size, name|
  logo = create_quanda_logo(size)
  logo.save("#{base}/iOS/#{name}.png")
  puts "Created iOS #{name}"
end

# Windows
logo = create_quanda_logo(256)
logo.save("#{base}/Windows/QuandaPDF/icon.png")
puts "Created Windows icon"

puts "\n✓ All Quanda logos generated!"
