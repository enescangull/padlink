#!/usr/bin/env python3
"""App Store ürün sayfası başlığı (header) ve arama sonucu görseli. Alfa kanalı yok.

Çalıştırma (padlink/ klasöründen):
    python3 tools/store_header.py <2-landscape.png> <en|tr> <header|search> <çıktı.png>

    header: 3840×1646 (21:9), ürün sayfasının üstü
    search: 3840×2560 (3:2), arama sonuçları

Ekran görüntüsü, tools/store_screenshots.sh'in 2-landscape.png'sidir (gerçek arayüz,
yan tutuş; yön oku görünür). Üstte ortalı başlık, altında yan yatık telefon.
"""
import sys

from PIL import Image, ImageDraw, ImageFilter

from store_frames import ACCENT, BG_BOTTOM, BG_TOP, LAVENDER, WHITE, font

COPY = {
    "en": ("Your iPhone, your Mac's trackpad.", "Free · Open source · No account"),
    "tr": ("iPhone'unuz, Mac'inizin trackpad'i.", "Ücretsiz · Açık kaynak · Hesap yok"),
}

# size, başlık/alt başlık punto, telefonun uzun kenarı
LAYOUTS = {
    "header": ((3840, 1646), 104, 52, 2400),
    "search": ((3840, 2560), 168, 84, 3000),
}


def background(size: tuple[int, int]) -> Image.Image:
    w, h = size
    img = Image.new("RGB", size)
    d = ImageDraw.Draw(img)
    for x in range(w):
        t = 1 - abs(x / (w - 1) - 0.5) * 2  # ortada açık, kenarlarda koyu
        d.line([(x, 0), (x, h)], fill=tuple(round(b + (a - b) * t) for a, b in zip(BG_TOP, BG_BOTTOM)))
    return img.convert("RGBA")


def glow(img: Image.Image, box, color, alpha: int, blur: int) -> None:
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).ellipse(box, fill=color + (alpha,))
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(blur)))


def phone(shot: Image.Image, height: int) -> Image.Image:
    """Ekran görüntüsünü yuvarlatılmış, ince çerçeveli bir kart olarak döndürür (RGBA)."""
    sh = height
    sw = round(shot.width * sh / shot.height)
    radius, bezel = round(sw * 0.115), round(sw * 0.014)
    card = Image.new("RGBA", (sw + 2 * bezel, sh + 2 * bezel), (0, 0, 0, 0))
    ImageDraw.Draw(card).rounded_rectangle([0, 0, card.width - 1, card.height - 1], radius=radius + bezel,
                                           fill=(28, 28, 40, 255), outline=ACCENT + (160,), width=max(3, bezel // 3))
    mask = Image.new("L", (sw, sh), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, sw - 1, sh - 1], radius=radius, fill=255)
    card.paste(shot.convert("RGBA").resize((sw, sh), Image.LANCZOS), (bezel, bezel), mask)
    return card


def render(shot: Image.Image, lang: str, kind: str) -> Image.Image:
    (w, h), title_pt, tag_pt, phone_long = LAYOUTS[kind]
    title, tagline = COPY[lang]
    img = background((w, h))
    d = ImageDraw.Draw(img)
    title_f, tag_f = font(title_pt, "Bold"), font(tag_pt, "Medium")
    title_h = sum(title_f.getmetrics())
    text_h = title_h + round(tag_pt * 0.45) + sum(tag_f.getmetrics())

    # Telefon yan yatık (şarj girişi sağda): arayüz dikey kaldığından ekran görüntüsü
    # telefonla birlikte döner ve yön oku yukarıyı gösterir.
    card = phone(shot, phone_long).rotate(90, expand=True)
    gap = round(title_pt * 0.85)

    if kind == "header":
        # iPhone'da başlığın ~ortadaki 2/3'ü görünür; üst ortaya Dynamic Island, sol/sağ
        # kenarlara geri/paylaş düğmeleri biner. Telefon alt kenardan taşar.
        y = round(h * 0.19)
    else:
        # Arama sonucunda kırpma yok: metin + telefon dikeyde ortalanır.
        y = (h - (text_h + gap + card.height)) // 2

    d.text(((w - d.textlength(title, font=title_f)) / 2, y), title, font=title_f, fill=WHITE)
    ty = y + title_h + round(tag_pt * 0.45)
    d.text(((w - d.textlength(tagline, font=tag_f)) / 2, ty), tagline, font=tag_f, fill=LAVENDER)

    left, top = (w - card.width) // 2, y + text_h + gap
    glow(img, [left, top - 200, left + card.width, top + card.height], ACCENT, 60, 260)
    shadow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle([left, top + 30, left + card.width, top + card.height + 30],
                                             radius=round(min(card.size) * 0.12), fill=(0, 0, 0, 170))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(50)))
    img.alpha_composite(card, (left, top))
    print(f"{kind}: telefon x {left}–{left + card.width}, y {top}–{top + card.height} / {w}×{h}")
    return img.convert("RGB")


def main() -> None:
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    shot, lang, kind, out = Image.open(sys.argv[1]), sys.argv[2], sys.argv[3], sys.argv[4]
    render(shot, lang, kind).save(out)
    print(out)


if __name__ == "__main__":
    main()
