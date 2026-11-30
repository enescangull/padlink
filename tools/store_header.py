#!/usr/bin/env python3
"""App Store ürün sayfası başlığı (header): 3840×1646 (21:9), alfa kanalı yok.

Çalıştırma (padlink/ klasöründen):
    python3 tools/store_header.py <trackpad ekran görüntüsü.png> <en|tr> <çıktı.png>

Ekran görüntüsü, tools/store_screenshots.sh'in 1-trackpad.png'sidir (gerçek arayüz).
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
    title_f, tag_f = font(112, "Bold"), font(56, "Medium")
    lines = title.split("\n")
    text_w = round(max(max(d.textlength(l, font=title_f) for l in lines), d.textlength(tagline, font=tag_f)))
    card = phone(shot, round(H * 0.80))
    gap = 130

    # Metin + telefon tek grup olarak yatayda ortalanır (ortadaki ~%50'ye sığar).
    group_left = (W - (text_w + gap + card.width)) // 2
    left, top = group_left + text_w + gap, (H - card.height) // 2
    cx = left + card.width // 2
    glow(img, [cx - 800, H * 0.5 - 650, cx + 800, H * 0.5 + 650], ACCENT, 70, 220)

    # İkondaki motif: telefonun arkasında dokunuş halkası, altında hareket izi.
    trail = Image.new("RGBA", img.size, (0, 0, 0, 0))
    t = ImageDraw.Draw(trail)
    rx, ry = left + card.width - 20, round(H * 0.30)
    t.ellipse([rx - 190, ry - 190, rx + 190, ry + 190], fill=LAVENDER + (30,), outline=LAVENDER + (110,), width=16)
    for x, y, r, a in [(left - 330, 1430, 26, 60), (left - 210, 1350, 36, 100), (left - 80, 1260, 48, 150)]:
        t.ellipse([x - r, y - r, x + r, y + r], fill=LAVENDER + (a,))
    img.alpha_composite(trail)

    shadow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle([left, top + 30, left + card.width, top + card.height + 30],
                                             radius=round(card.width * 0.12), fill=(0, 0, 0, 170))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(50)))
    img.alpha_composite(card, (left, top))

    d = ImageDraw.Draw(img)
    ascent, descent = title_f.getmetrics()
    block = len(lines) * (ascent + descent) + 36 + sum(tag_f.getmetrics())
    right = group_left + text_w  # metin sağa, telefona yaslı
    y = (H - block) // 2
    for line in lines:
        d.text((right - d.textlength(line, font=title_f), y), line, font=title_f, fill=WHITE)
        y += ascent + descent
    d.text((right - d.textlength(tagline, font=tag_f), y + 36), tagline, font=tag_f, fill=LAVENDER)
    print(f"içerik x: {group_left}–{left + card.width + 190} / {W} (orta yarı: {W // 4}–{3 * W // 4})")

    img.convert("RGB").save(out)
    print(out)


if __name__ == "__main__":
    main()
