#!/usr/bin/env python3
"""Lansman duyuru görselleri: Instagram story (1080×1920) ve LinkedIn (1200×1500).

Çalıştırma (padlink/ klasöründen):
    python3 tools/social_posts.py <render 3:2.jpg> <raw shots dir> <en|tr> <çıktı klasörü>

<render>: yeşil ekranlı açılı telefon (tools/store_mockup.py ile aynı); ekrana
<raw shots dir>/2-landscape.png yerleştirilir. Instagram story'de üst ~250 px ve alt
~340 px uygulama arayüzünün altında kalır; içerik o bölgelerin dışında tutulur.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

from store_frames import ACCENT, LAVENDER, WHITE, font
from store_mockup import place_screen

ROOT = Path(__file__).resolve().parent.parent

COPY = {
    "tr": {
        "kicker": "ŞİMDİ APP STORE'DA",  # büyük harf elle: str.upper() Türkçe i/İ bilmez
        "title": "iPhone'unuz artık\nbir Mac trackpad'i.",
        "sub": "Kablosuz trackpad ve klavye. Ücretsiz ve açık kaynak.",
        "foot": ("iPhone: App Store'da \"PadLink Trackpad\"", "Mac: github.com/enescangull/padlink"),
    },
    "en": {
        "kicker": "NOW ON THE APP STORE",
        "title": "Your iPhone is now\na Mac trackpad.",
        "sub": "Wireless trackpad and keyboard. Free and open source.",
        "foot": ("iPhone: \"PadLink Trackpad\" on the App Store", "Mac: github.com/enescangull/padlink"),
    },
}

# boyut, içeriğin dikey sınırları (üst, alt), punto ölçeği
FORMATS = {
    "instagram-story": ((1080, 1920), (270, 1560), 1.0),
    "linkedin": ((1200, 1500), (90, 1420), 0.95),
}


def icon(size: int) -> Image.Image:
    art = Image.open(ROOT / "tools/icon-1024.png").convert("RGBA").resize((size, size), Image.LANCZOS)
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size - 1, size - 1], radius=round(size * 0.2237), fill=255)
    art.putalpha(mask)
    return art


def background(render: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Render'ın kendi üst ve alt kenar renklerinden dikey degrade: mockup şeridi
    arka plana dikişsiz oturur."""
    px = np.asarray(render.convert("RGB")).astype(float)
    top, bottom = px[: len(px) // 20].mean((0, 1)), px[-len(px) // 20:].mean((0, 1))
    w, h = size
    t = np.linspace(0, 1, h)[:, None, None]
    grad = top * (1 - t) + bottom * t
    return Image.fromarray(np.broadcast_to(grad, (h, w, 3)).astype(np.uint8)).convert("RGBA")


def phone_strip(render: Image.Image, shot: Image.Image, width: int) -> Image.Image:
    """Mockup'ı genişliğe göre ölçekler, telefonun çevresini kırpar ve üst/alt kenarı
    arka plana yumuşakça karışacak şekilde saydamlaştırır."""
    scale = width * 1.25 / render.width  # telefon render genişliğinin ~%67'si → hedefin ~%84'ü
    big = render.convert("RGB").resize((round(render.width * scale), round(render.height * scale)), Image.LANCZOS)
    mock = place_screen(big, shot).convert("RGBA")
    left = (mock.width - width) // 2
    top, bottom = round(mock.height * 0.30), round(mock.height * 0.82)
    strip = mock.crop((left, top, left + width, bottom))
    fade = Image.new("L", strip.size, 255)
    d = ImageDraw.Draw(fade)
    edge = round(strip.height * 0.18)
    for i in range(edge):
        a = round(255 * i / edge)
        d.line([(0, i), (strip.width, i)], fill=a)
        d.line([(0, strip.height - 1 - i), (strip.width, strip.height - 1 - i)], fill=a)
    side = round(strip.width * 0.08)
    sides = Image.new("L", strip.size, 255)
    ds = ImageDraw.Draw(sides)
    for i in range(side):
        a = round(255 * i / side)
        ds.line([(i, 0), (i, strip.height)], fill=a)
        ds.line([(strip.width - 1 - i, 0), (strip.width - 1 - i, strip.height)], fill=a)
    strip.putalpha(Image.fromarray(np.minimum(np.asarray(fade), np.asarray(sides))))
    return strip


def centered(d: ImageDraw.ImageDraw, text: str, f, y: int, width: int, fill, spacing: float = 0.12) -> int:
    ascent, descent = f.getmetrics()
    for line in text.split("\n"):
        d.text(((width - d.textlength(line, font=f)) / 2, y), line, font=f, fill=fill)
        y += ascent + descent + round(f.size * spacing)
    return y


def compose(render: Image.Image, shot: Image.Image, lang: str, fmt: str) -> Image.Image:
    (w, h), (top, bottom), k = FORMATS[fmt]
    c = COPY[lang]
    img = background(render, (w, h))

    # Üst blok: ikon, üst başlık, başlık, alt başlık.
    ic = icon(round(150 * k))
    img.alpha_composite(ic, ((w - ic.width) // 2, top))
    d = ImageDraw.Draw(img)
    y = top + ic.height + round(44 * k)
    y = centered(d, c["kicker"], font(round(34 * k), "Semibold"), y, w, ACCENT)
    y = centered(d, c["title"], font(round(84 * k), "Bold"), y + round(14 * k), w, WHITE, 0.08)
    y = centered(d, c["sub"], font(round(36 * k), "Regular"), y + round(16 * k), w, LAVENDER)

    # Alt blok: indirme bilgisi (alttan yukarı hizalı).
    foot_f = font(round(34 * k), "Medium")
    line_h = sum(foot_f.getmetrics()) + round(10 * k)
    fy = bottom - 2 * line_h
    box_pad = round(26 * k)
    box = [round(w * 0.08), fy - box_pad, round(w * 0.92), bottom + box_pad - round(10 * k)]
    panel = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(panel).rounded_rectangle(box, radius=round(28 * k), fill=(20, 20, 34, 200),
                                            outline=ACCENT + (120,), width=2)
    # Telefon: başlık ile indirme bilgisi arasında ortalı.
    strip = phone_strip(render, shot, round(w * 1.0))
    space_top, space_bottom = y + round(10 * k), box[1] - round(10 * k)
    if strip.height > space_bottom - space_top:
        r = (space_bottom - space_top) / strip.height
        strip = strip.resize((round(strip.width * r), round(strip.height * r)), Image.LANCZOS)
    img.alpha_composite(strip, ((w - strip.width) // 2, space_top + (space_bottom - space_top - strip.height) // 2))

    img.alpha_composite(panel)
    d = ImageDraw.Draw(img)
    for i, line in enumerate(c["foot"]):
        d.text(((w - d.textlength(line, font=foot_f)) / 2, fy + i * line_h), line, font=foot_f, fill=WHITE)
    return img.convert("RGB")


def main() -> None:
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    render, shots, lang, out = Image.open(sys.argv[1]), Path(sys.argv[2]), sys.argv[3], Path(sys.argv[4])
    shot = Image.open(shots / "2-landscape.png")
    out.mkdir(parents=True, exist_ok=True)
    for fmt in FORMATS:
        path = out / f"padlink-{fmt}-{lang}.png"
        compose(render, shot, lang, fmt).save(path)
        print(path)


if __name__ == "__main__":
    main()
