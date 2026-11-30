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
    title_f, tag_f = font(96, "Bold"), font(50, "Medium")
    lines = title.split("\n")
    text_w = round(max(max(d.textlength(l, font=title_f) for l in lines), d.textlength(tagline, font=tag_f)))
    # Telefon yan yatık (şarj girişi sağda): arayüz dikey kaldığından ekran görüntüsü
    # telefonla birlikte döner ve yön oku yukarıyı gösterir.
    card = phone(shot, 1400).rotate(90, expand=True)
    gap = 110

    # Metin + telefon tek grup olarak ortalanır; iPhone'da başlığın ~ortadaki 2/3'ü
    # görünür ve üst kısmına geri/paylaş düğmeleri biner, bu yüzden grup biraz aşağıda.
    group_left = (W - (text_w + gap + card.width)) // 2
    cy = round(H * 0.56)
    left, top = group_left + text_w + gap, cy - card.height // 2
    cx = left + card.width // 2
    glow(img, [cx - 950, cy - 600, cx + 950, cy + 600], ACCENT, 70, 220)

    # İkondaki motif: telefonun arkasında dokunuş halkası, solunda hareket izi.
    trail = Image.new("RGBA", img.size, (0, 0, 0, 0))
    t = ImageDraw.Draw(trail)
    rx, ry = left + card.width - 80, top - 40
    t.ellipse([rx - 170, ry - 170, rx + 170, ry + 170], fill=LAVENDER + (30,), outline=LAVENDER + (110,), width=14)
    by = top + card.height + 20
    for x, y, r, a in [(left - 300, by + 120, 24, 60), (left - 190, by + 70, 32, 100), (left - 70, by + 20, 42, 150)]:
        t.ellipse([x - r, y - r, x + r, y + r], fill=LAVENDER + (a,))
    img.alpha_composite(trail)

    shadow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle([left, top + 30, left + card.width, top + card.height + 30],
                                             radius=round(min(card.size) * 0.12), fill=(0, 0, 0, 170))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(50)))
    img.alpha_composite(card, (left, top))

    d = ImageDraw.Draw(img)
    ascent, descent = title_f.getmetrics()
    block = len(lines) * (ascent + descent) + 32 + sum(tag_f.getmetrics())
    right = group_left + text_w  # metin sağa, telefona yaslı
    y = cy - block // 2
    for line in lines:
        d.text((right - d.textlength(line, font=title_f), y), line, font=title_f, fill=WHITE)
        y += ascent + descent
    d.text((right - d.textlength(tagline, font=tag_f), y + 32), tagline, font=tag_f, fill=LAVENDER)
    print(f"içerik x: {group_left}–{left + card.width} / {W}; iPhone'da görünen ≈ {W // 6}–{5 * W // 6}")

    img.convert("RGB").save(out)
    print(out)


if __name__ == "__main__":
    main()
