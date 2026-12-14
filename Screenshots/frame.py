"""Frame the raw 1320x2868 Simulator screenshots for the App Store.

1. Run the "App Store screenshots" workflow and download its `screenshots` artifact.
2. python3 Screenshots/frame.py shots "shots/bezels/iPhone 17 Pro Max - Silver - Portrait.png" out
   (pass - instead of a bezel for a drawn frame)

Output: 1320 x 2868 PNGs (iPhone 6.9-inch), headline on top, phone below.
Needs Pillow and the Inter Display and JetBrains Mono fonts (paths below).
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H = 1320, 2868
BLACK = (0, 0, 0)
BONE = (245, 245, 245)
RED = (255, 42, 42)
DIM = (150, 150, 150)

FONT = "/usr/share/fonts/opentype/inter/InterDisplay-Black.otf"
MONO = "/usr/share/fonts/truetype/jetbrains-mono/JetBrainsMono-ExtraBold.ttf"

# (file, white line, red line), in App Store order.
SHOTS = [
    ("reveal", "You guessed 2h 30m.", "It was 7h 18m."),
    ("shield", "An app blocker", "with an attitude."),
    ("home", "Your screen time,", "impossible to ignore."),
    ("dashboard", "It names the app", "that ate your day."),
    ("lock", "A roast every time", "you pick it up."),
    ("personas", "Pick who", "roasts you."),
    ("share", "Post your shame.", "Dare your friends."),
]


def fit_font(draw, lines, path, max_width, start):
    size = start
    while size > 40:
        font = ImageFont.truetype(path, size)
        if all(draw.textlength(line, font=font) <= max_width for line in lines):
            return font
        size -= 4
    return ImageFont.truetype(path, size)


def screen_hole(bezel):
    """Bounding box of the transparent screen area in the middle of the bezel."""
    alpha = bezel.getchannel("A")
    w, h = bezel.size
    cx, cy = w // 2, h // 2
    # Walk out from the centre until we hit the opaque bezel.
    left = cx
    while left > 0 and alpha.getpixel((left - 1, cy)) < 128:
        left -= 1
    right = cx
    while right < w - 1 and alpha.getpixel((right + 1, cy)) < 128:
        right += 1
    # Scan a column off-centre: the Dynamic Island is opaque and sits in the middle.
    x = left + (right - left) // 4
    top = cy
    while top > 0 and alpha.getpixel((x, top - 1)) < 128:
        top -= 1
    bottom = cy
    while bottom < h - 1 and alpha.getpixel((x, bottom + 1)) < 128:
        bottom += 1
    return left, top, right + 1, bottom + 1


def rounded(img, radius):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, img.size[0] - 1, img.size[1] - 1], radius, fill=255)
    out = img.copy()
    out.putalpha(mask)
    return out


def phone(shot, bezel):
    """The screenshot inside the device frame, as an RGBA image."""
    if bezel is not None:
        l, t, r, b = screen_hole(bezel)
        screen = shot.resize((r - l, b - t), Image.LANCZOS)
        screen = rounded(screen.convert("RGBA"), int((r - l) * 0.12))
        device = Image.new("RGBA", bezel.size, (0, 0, 0, 0))
        device.paste(screen, (l, t), screen)
        device.alpha_composite(bezel)
        return device
    # Fallback: a drawn titanium frame.
    pad = 46
    device = Image.new("RGBA", (shot.width + pad * 2, shot.height + pad * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(device)
    d.rounded_rectangle([0, 0, device.width - 1, device.height - 1], 230, fill=(58, 58, 62, 255))
    d.rounded_rectangle([10, 10, device.width - 11, device.height - 11], 222, fill=(10, 10, 10, 255))
    screen = rounded(shot.convert("RGBA"), 190)
    device.paste(screen, (pad, pad), screen)
    return device


def compose(shot_path, white, red, bezel, out_path):
    canvas = Image.new("RGB", (W, H), BLACK)

    # Red glow behind the phone.
    glow = Image.new("RGB", (W, H), BLACK)
    ImageDraw.Draw(glow).ellipse([W * 0.08, H * 0.42, W * 0.92, H * 1.05], fill=(120, 10, 10))
    glow = glow.filter(ImageFilter.GaussianBlur(220))
    canvas = Image.blend(canvas, glow, 0.85)

    draw = ImageDraw.Draw(canvas)
    font = fit_font(draw, [white, red], FONT, W - 160, 112)  # same size on every image
    y = 190
    for text, color in ((white, BONE), (red, RED)):
        width = draw.textlength(text, font=font)
        draw.text(((W - width) / 2, y), text, font=font, fill=color)
        y += int(font.size * 1.12)

    device = phone(Image.open(shot_path).convert("RGB"), bezel)
    target_w = 1060
    scale = target_w / device.width
    device = device.resize((target_w, int(device.height * scale)), Image.LANCZOS)
    top = y + 90
    canvas.paste(device, ((W - target_w) // 2, top), device)
    canvas.save(out_path, "PNG")


def main():
    shots_dir, bezel_path, out_dir = Path(sys.argv[1]), sys.argv[2], Path(sys.argv[3])
    out_dir.mkdir(parents=True, exist_ok=True)
    bezel = None if bezel_path == "-" else Image.open(bezel_path).convert("RGBA")
    for index, (name, white, red) in enumerate(SHOTS, start=1):
        src = shots_dir / f"{name}.png"
        if not src.exists():
            print("missing", src)
            continue
        out = out_dir / f"{index:02d}-{name}.png"
        compose(src, white, red, bezel, out)
        print(out, Image.open(out).size)


if __name__ == "__main__":
    main()
