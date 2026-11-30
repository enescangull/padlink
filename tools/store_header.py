#!/usr/bin/env python3
"""App Store ürün sayfası başlığı (header): 3840×1646 (21:9), alfa kanalı yok.

Çalıştırma (padlink/ klasöründen):
    python3 tools/store_header.py <2-landscape.png> <en|tr> <çıktı.png>

Ekran görüntüsü, tools/store_screenshots.sh'in 2-landscape.png'sidir (gerçek arayüz,\nyan tutuş; yön oku görünür).
Apple piksel cinsinden güvenli alan yayınlamıyor ve başlık cihaza göre kenarlardan
kırpılabiliyor; bu yüzden tüm içerik ortadaki ~%50'lik bölgede tutulur.
"""
import sys

from PIL import Image, ImageDraw, ImageFilter

from store_frames import ACCENT, BG_BOTTOM, BG_TOP, LAVENDER, WHITE, font

W, H = 3840, 1646

COPY = {
    "en": ("Your iPhone,\nyour Mac's trackpad.", "Free · Open source · No account"),
    "tr": ("iPhone'unuz,\nMac'inizin trackpad'i.", "Ücretsiz · Açık kaynak · Hesap yok"),
}


def background() -> Image.Image:
    img = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(img)
    for x in range(W):
        t = x / (W - 1)
        d.line([(x, 0), (x, H)], fill=tuple(round(b + (a - b) * (1 - abs(t - 0.5) * 2)) for a, b in zip(BG_TOP, BG_BOTTOM)))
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


def main() -> None:
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    shot, lang, out = Image.open(sys.argv[1]), sys.argv[2], sys.argv[3]
    title, tagline = COPY[lang]

    img = background()
    d = ImageDraw.Draw(img)
    title = title.replace("\n", " ")
    title_f, tag_f = font(104, "Bold"), font(52, "Medium")

    # Üstte ortalı başlık; altta yan yatık telefon alanın büyük kısmını kaplar ve alt
    # kenardan taşar. iPhone'da başlığın ~ortadaki 2/3'ü görünür; üst ortaya Dynamic
    # Island, sol/sağ kenarlara geri/paylaş düğmeleri biner: metin onların arasında kalır.
    ascent, descent = title_f.getmetrics()
    y = round(H * 0.19)
    d.text(((W - d.textlength(title, font=title_f)) / 2, y), title, font=title_f, fill=WHITE)
    y += ascent + descent + 24
    d.text(((W - d.textlength(tagline, font=tag_f)) / 2, y), tagline, font=tag_f, fill=LAVENDER)
    text_bottom = y + sum(tag_f.getmetrics())

    # Telefon yan yatık (şarj girişi sağda): arayüz dikey kaldığından ekran görüntüsü
    # telefonla birlikte döner ve yön oku yukarıyı gösterir.
    card = phone(shot, 2400).rotate(90, expand=True)
    left, top = (W - card.width) // 2, text_bottom + 90
    glow(img, [left, top - 200, left + card.width, top + card.height], ACCENT, 60, 260)

    shadow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle([left, top + 30, left + card.width, top + card.height + 30],
                                             radius=round(min(card.size) * 0.12), fill=(0, 0, 0, 170))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(50)))
    img.alpha_composite(card, (left, top))
    print(f"telefon x: {left}–{left + card.width}, y: {top}–{top + card.height} / {W}×{H}")

    img.convert("RGB").save(out)
    print(out)


if __name__ == "__main__":
    main()
