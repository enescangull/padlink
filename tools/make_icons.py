#!/usr/bin/env python3
"""PadLink uygulama ikonlarını üretir (iOS + macOS).

Çalıştırma (padlink/ klasöründen):  python3 tools/make_icons.py
Gereksinim: Pillow (pip install pillow)

Motif: koyu indigo zemin üzerinde bir trackpad yüzeyi ve parmak dokunuşu.
Dokunuş halkası, uygulamadaki parmak izinin aynısıdır; arkasındaki solan
noktalar hareketi anlatır.
"""
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SS = 4  # süper örnekleme: 4096'da çiz, küçülterek yumuşat
S = 1024 * SS

BG_TOP = (50, 48, 108)
BG_BOTTOM = (16, 16, 30)
PAD_FILL = (30, 30, 52)
LAVENDER = (195, 192, 255)
ACCENT = (143, 140, 255)


# Çizim 1024'lük ızgarada tasarlandı; küçük boyutlarda okunsun diye motif
# merkez etrafında büyütülür.
ZOOM = 1.16


def px(v: float) -> int:
    return round(v * SS)


def g(v: float) -> int:
    """Izgara koordinatını merkezden ZOOM ile ölçekleyip piksele çevirir."""
    return px(512 + (v - 512) * ZOOM)


def gr(v: float) -> int:
    """Yarıçap / kalınlık ölçeği."""
    return px(v * ZOOM)


def gradient(size: int) -> Image.Image:
    img = Image.new("RGB", (size, size))
    draw = ImageDraw.Draw(img)
    for y in range(size):
        t = y / (size - 1)
        color = tuple(round(a + (b - a) * t) for a, b in zip(BG_TOP, BG_BOTTOM))
        draw.line([(0, y), (size, y)], fill=color)
    return img


def artwork() -> Image.Image:
    """1024'lük tam kare çizim (iOS maskeyi kendisi uygular)."""
    img = gradient(S).convert("RGBA")

    # Trackpad yüzeyinin yumuşak gölgesi
    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        [g(192), g(292), g(832), g(792)], radius=gr(80), fill=(0, 0, 0, 150))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(px(28))))

    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    # Trackpad yüzeyi
    d.rounded_rectangle([g(192), g(262), g(832), g(762)], radius=gr(80),
                        fill=PAD_FILL + (255,), outline=ACCENT + (175,), width=gr(14))

    def circle(cx, cy, r, **kw):
        d.ellipse([g(cx) - gr(r), g(cy) - gr(r), g(cx) + gr(r), g(cy) + gr(r)], **kw)

    # Hareket izi: dokunuşa doğru büyüyüp belirginleşen noktalar
    for (x, y, r, a) in [(318, 646, 17, 70), (384, 604, 23, 115), (452, 558, 30, 170)]:
        circle(x, y, r, fill=LAVENDER + (a,))

    # Dokunuş: dış halka + dolu nokta
    circle(572, 476, 118, fill=LAVENDER + (40,), outline=LAVENDER + (125,), width=gr(11))
    circle(572, 476, 68, fill=LAVENDER + (255,))
    img.alpha_composite(layer)
    return img


def write_ios(master: Image.Image) -> None:
    iconset = ROOT / "mobile/ios/Runner/Assets.xcassets/AppIcon.appiconset"
    contents = json.loads((iconset / "Contents.json").read_text())
    for entry in contents["images"]:
        points = float(entry["size"].split("x")[0])
        scale = int(entry["scale"].rstrip("x"))
        size = round(points * scale)
        # App Store ikonu alfa kanalı içermemeli.
        master.resize((size, size), Image.LANCZOS).convert("RGB").save(iconset / entry["filename"])
    print(f"iOS: {len(contents['images'])} boyut -> {iconset.relative_to(ROOT)}")


def write_launch(art: Image.Image) -> None:
    """iOS açılış ekranı: koyu zeminde (LaunchScreen.storyboard) ortalanan,
    iOS ikonu gibi yuvarlatılmış 120pt'lik karo."""
    points = 120
    side = px(points * 3)
    mask = Image.new("L", (side, side), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, side - 1, side - 1], radius=round(side * 0.2237), fill=255)
    tile = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    tile.paste(art.resize((side, side), Image.LANCZOS), (0, 0), mask)

    imageset = ROOT / "mobile/ios/Runner/Assets.xcassets/LaunchImage.imageset"
    for scale, suffix in ((1, ""), (2, "@2x"), (3, "@3x")):
        size = points * scale
        tile.resize((size, size), Image.LANCZOS).save(imageset / f"LaunchImage{suffix}.png")
    print(f"Açılış: {points}pt -> {imageset.relative_to(ROOT)}")


def write_macos(art: Image.Image) -> None:
    """macOS ikonları maskelenmez: Apple ızgarasına göre 824'lük yuvarlatılmış
    kare, 1024'lük şeffaf tuvalde, altında yumuşak gölgeyle."""
    canvas = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    inset, side, radius = px(100), px(824), px(185)

    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        [inset, inset + px(12), inset + side, inset + side + px(12)], radius=radius, fill=(0, 0, 0, 110))
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(px(18))))

    mask = Image.new("L", (side, side), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, side - 1, side - 1], radius=radius, fill=255)
    tile = art.resize((side, side), Image.LANCZOS)
    canvas.paste(tile, (inset, inset), mask)
    master = canvas.resize((1024, 1024), Image.LANCZOS)

    iconset = ROOT / "mac/PadLink/Assets.xcassets/AppIcon.appiconset"
    iconset.mkdir(parents=True, exist_ok=True)
    images = []
    for points in (16, 32, 128, 256, 512):
        for scale in (1, 2):
            name = f"icon_{points}x{points}@{scale}x.png"
            size = points * scale
            master.resize((size, size), Image.LANCZOS).save(iconset / name)
            images.append({"idiom": "mac", "size": f"{points}x{points}",
                           "scale": f"{scale}x", "filename": name})
    (iconset / "Contents.json").write_text(json.dumps(
        {"images": images, "info": {"author": "xcode", "version": 1}}, indent=2) + "\n")
    (iconset.parent / "Contents.json").write_text(json.dumps(
        {"info": {"author": "xcode", "version": 1}}, indent=2) + "\n")
    print(f"macOS: {len(images)} boyut -> {iconset.relative_to(ROOT)}")


if __name__ == "__main__":
    art = artwork()
    master = art.resize((1024, 1024), Image.LANCZOS)
    master.convert("RGB").save(ROOT / "tools/icon-1024.png")
    write_ios(master)
    write_launch(art)
    write_macos(art)
