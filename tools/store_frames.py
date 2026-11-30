#!/usr/bin/env python3
"""App Store görselleri: gerçek ekran görüntüsü + başlık + arka plan.

Çalıştırma (padlink/ klasöründen):
    python3 tools/store_frames.py <shots dir> <en|tr> <iphone|iphone63|ipad> <out dir> [arka plan.png]

<shots dir>, tools/store_screenshots.sh çıktısıdır (1-trackpad.png ...). Arka plan
verilmezse ikon renklerinde bir degrade çizilir. Arka plan görseli yazı ya da
arayüz içermemeli: başlıklar burada, ekranlar uygulamanın gerçek görüntüleridir.
Gereksinim: Pillow.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

SIZES = {"iphone": (1320, 2868), "iphone63": (1206, 2622), "ipad": (2064, 2752)}  # 6.9" / 6.3" iPhone, 13" iPad
FONT = "/System/Library/Fonts/SFNS.ttf"

BG_TOP, BG_BOTTOM = (50, 48, 108), (16, 16, 30)  # tools/make_icons.py ile aynı
LAVENDER, ACCENT = (195, 192, 255), (143, 140, 255)
WHITE = (245, 245, 255)

COPY = {
    "1-trackpad": {
        "en": ("Your iPhone is a\nMac trackpad", "Move, click, scroll and drag — wirelessly."),
        "tr": ("iPhone'unuz artık\nbir Mac trackpad'i", "Kablosuz taşıyın, tıklayın, kaydırın, sürükleyin."),
    },
    "2-landscape": {
        "en": ("Hold it any way\nyou like", "Pick the orientation — the arrow marks which way is up."),
        "tr": ("Dilediğiniz gibi\ntutun", "Yönü seçin — ok, yukarıyı gösterir."),
    },
    "3-keyboard": {
        "en": ("Type on your Mac\nfrom your phone", "Full keyboard, with Tab and Esc."),
        "tr": ("Mac'inize\ntelefondan yazın", "Tab ve Esc dahil tam klavye."),
    },
    "4-settings": {
        "en": ("Tuned to\nyour fingers", "Cursor speed, scroll speed, natural scrolling."),
        "tr": ("Parmaklarınıza\ngöre ayarlayın", "İmleç hızı, kaydırma hızı, doğal kaydırma."),
    },
    "5-gestures": {
        "en": ("The gestures\nyou already know", "Mission Control, desktops, right-click, drag and drop."),
        "tr": ("Zaten bildiğiniz\nhareketler", "Mission Control, masaüstleri, sağ tık, sürükle-bırak."),
    },
}

# iPad görsellerinde cihaz adı geçen başlıklar.
IPAD_TITLES = {
    "1-trackpad": {"en": "Your iPad is a\nMac trackpad", "tr": "iPad'iniz artık\nbir Mac trackpad'i"},
    "3-keyboard": {"en": "Type on your Mac\nfrom your iPad", "tr": "Mac'inize\niPad'den yazın"},
}


def font(size: int, weight: str) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(FONT, size)
    f.set_variation_by_name(weight)
    return f


def gradient_background(size: tuple[int, int]) -> Image.Image:
    w, h = size
    img = Image.new("RGB", size)
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / (h - 1)
        d.line([(0, y), (w, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip(BG_TOP, BG_BOTTOM)))
    glow = Image.new("RGBA", size, (0, 0, 0, 0))
    g = ImageDraw.Draw(glow)
    g.ellipse([w * 0.45, h * 0.30, w * 1.25, h * 0.75], fill=ACCENT + (70,))
    g.ellipse([-w * 0.35, h * 0.62, w * 0.45, h * 1.10], fill=LAVENDER + (40,))
    img = img.convert("RGBA")
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(w * 0.12)))
    return img


def cover(img: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Görseli oranını bozmadan hedefi tamamen kaplayacak şekilde ölçekleyip ortalar."""
    w, h = size
    scale = max(w / img.width, h / img.height)
    img = img.resize((round(img.width * scale), round(img.height * scale)), Image.LANCZOS)
    left, top = (img.width - w) // 2, (img.height - h) // 2
    return img.crop((left, top, left + w, top + h)).convert("RGBA")


def draw_centered(d: ImageDraw.ImageDraw, text: str, f, y: int, width: int, fill, spacing: int) -> int:
    # Satır yüksekliği fontun sabit ölçüsünden: harflere göre değişmesin.
    ascent, descent = f.getmetrics()
    for line in text.split("\n"):
        d.text(((width - d.textlength(line, font=f)) / 2, y), line, font=f, fill=fill)
        y += ascent + descent + spacing
    return y


def wrap(d: ImageDraw.ImageDraw, text: str, f, max_width: int) -> str:
    lines, line = [], ""
    for word in text.split():
        trial = f"{line} {word}".strip()
        if line and d.textlength(trial, font=f) > max_width:
            lines.append(line)
            line = word
        else:
            line = trial
    return "\n".join(lines + [line])


def compose(shot: Image.Image, background: Image.Image, title: str, subtitle: str, kind: str) -> Image.Image:
    w, h = SIZES[kind]
    kind = "iphone" if kind.startswith("iphone") else kind  # 6.3" aynı yerleşimi kullanır
    canvas = background.copy()
    d = ImageDraw.Draw(canvas)

    title_f = font(round(w * (0.072 if kind == "iphone" else 0.058)), "Bold")
    sub_f = font(round(w * (0.036 if kind == "iphone" else 0.028)), "Regular")
    y = draw_centered(d, title, title_f, round(h * 0.055), w, WHITE, round(title_f.size * 0.18))
    y = draw_centered(d, wrap(d, subtitle, sub_f, round(w * 0.82)), sub_f, y + round(sub_f.size * 0.7), w,
                      LAVENDER, round(sub_f.size * 0.35))

    # Ekran görüntüsü: yuvarlatılmış kart, ince kenar ve yumuşak gölge; alt kenar tuvalden taşar.
    # Tüm görsellerde aynı yükseklikte başlar (başlık 2, alt başlık en fazla 2 satır).
    top = round(h * (0.215 if kind == "iphone" else 0.245))
    assert y < top, f"metin telefonla çakışıyor: {title!r}"
    sw = round(w * (0.80 if kind == "iphone" else 0.78))
    sh = round(shot.height * sw / shot.width)
    radius = round(sw * (0.115 if kind == "iphone" else 0.045))
    left = (w - sw) // 2
    screen = shot.convert("RGBA").resize((sw, sh), Image.LANCZOS)
    mask = Image.new("L", (sw, sh), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, sw - 1, sh - 1], radius=radius, fill=255)

    shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle([left, top + 30, left + sw, top + sh + 30], radius=radius,
                                             fill=(0, 0, 0, 150))
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(40)))
    bezel = round(sw * 0.012)
    ImageDraw.Draw(canvas).rounded_rectangle([left - bezel, top - bezel, left + sw + bezel, top + sh + bezel],
                                             radius=radius + bezel, fill=(28, 28, 40, 255),
                                             outline=ACCENT + (150,), width=max(2, bezel // 3))
    canvas.paste(screen, (left, top), mask)
    return canvas.convert("RGB")  # App Store: alfa kanalı olmadan


def main() -> None:
    if len(sys.argv) not in (5, 6):
        sys.exit(__doc__)
    shots, lang, kind, out = Path(sys.argv[1]), sys.argv[2], sys.argv[3], Path(sys.argv[4])
    size = SIZES[kind]
    background = cover(Image.open(sys.argv[5]), size) if len(sys.argv) == 6 else gradient_background(size)
    out.mkdir(parents=True, exist_ok=True)
    for name, copy in COPY.items():
        title, subtitle = copy[lang]
        if kind == "ipad":
            title = IPAD_TITLES.get(name, {}).get(lang, title)
        image = compose(Image.open(shots / f"{name}.png"), background, title, subtitle, kind)
        assert image.size == size
        image.save(out / f"{name}.png")
        print(out / f"{name}.png")


if __name__ == "__main__":
    main()
