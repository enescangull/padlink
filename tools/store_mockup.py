#!/usr/bin/env python3
"""Açılı telefon mockup'ı: yeşil ekranlı bir render'a gerçek ekran görüntüsünü yerleştirir.

Çalıştırma (padlink/ klasöründen):
    python3 tools/store_mockup.py <render.jpg|png> <2-landscape.png> <en|tr> <header|search> <çıktı.png>

<render>: yatay tutulan, Dynamic Island'ı solda, ekranı düz #00FF00 olan telefon
(ör. Gemini ile üretilmiş). Ekran görüntüsü tools/store_screenshots.sh'in
2-landscape.png'sidir; yeşil alanın dört kenarına oturtulup perspektifle yerleştirilir,
yuvarlatılmış köşeler ekranın kendi şekliyle maskelenir. Başlık üste yazılır.
Gereksinim: Pillow, numpy, opencv-python.
"""
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw

from store_frames import LAVENDER, WHITE, cover, font
from store_header import COPY, LAYOUTS


def greenness(rgb: np.ndarray) -> np.ndarray:
    rgb = rgb.astype(np.int16)
    return rgb[..., 1] - np.maximum(rgb[..., 0], rgb[..., 2])


def screen_quad(mask: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Yeşil alanın dış hattı ve köşeleri (TL, TR, BR, BL).

    Perspektifte köşeler çok yuvarlak ve farklı boyutlarda; bu yüzden dış hat çokgene
    indirgenir, farklı doğrular üzerindeki en uzun dört düz kenar seçilir ve komşu
    kenarların kesişimleri gerçek (keskin) köşeler olarak alınır."""
    contours, _ = cv2.findContours(mask.astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    contour = max(contours, key=cv2.contourArea)
    hull = cv2.convexHull(contour)
    poly = cv2.approxPolyDP(hull, 0.004 * cv2.arcLength(hull, True), True).reshape(-1, 2).astype(np.float64)

    edges = [(poly[i], poly[(i + 1) % len(poly)]) for i in range(len(poly))]
    edges.sort(key=lambda e: -np.linalg.norm(e[1] - e[0]))
    def on_line(p: np.ndarray, a: np.ndarray, b: np.ndarray) -> bool:
        d = b - a
        return abs(d[0] * (p[1] - a[1]) - d[1] * (p[0] - a[0])) / np.linalg.norm(d) < 0.02 * np.linalg.norm(d)

    # Aynı doğru üzerindeki parçalar tek kenar sayılır; paralel kenarlar (üst/alt) ayrıdır.
    sides: list[tuple[float, np.ndarray, np.ndarray]] = []
    for a, b in edges:
        if not any(on_line((a + b) / 2, sa, sb) for _, sa, sb in sides):
            sides.append((0.0, a, b))
        if len(sides) == 4:
            break
    if len(sides) != 4:
        sys.exit("yeşil ekranın 4 kenarı bulunamadı")

    # Kenarları merkez etrafında sırala; komşu kenarların kesişimi köşedir.
    center = contour.reshape(-1, 2).mean(0)
    sides.sort(key=lambda s_: np.arctan2(*((s_[1] + s_[2]) / 2 - center)[::-1]))
    corners = []
    for i in range(4):
        _, a1, b1 = sides[i - 1]
        _, a2, b2 = sides[i]
        d1, d2 = b1 - a1, b2 - a2
        t = np.linalg.solve(np.column_stack([d1, -d2]), a2 - a1)
        corners.append(a1 + t[0] * d1)
    corners = np.array(corners)

    # Sırala: sol iki nokta (Dynamic Island tarafı) ve sağ iki nokta; her çiftte üstteki önce.
    order = np.argsort(corners[:, 0])
    tl, bl = corners[order[:2]][np.argsort(corners[order[:2], 1])]
    tr, br = corners[order[2:]][np.argsort(corners[order[2:], 1])]
    return contour, np.array([tl, tr, br, bl], dtype=np.float32)


def place_screen(render: Image.Image, shot: Image.Image) -> Image.Image:
    base = np.asarray(render.convert("RGB")).copy()
    h, w = base.shape[:2]
    mask = greenness(base) > 60
    contour, quad = screen_quad(mask)

    # Arayüz dikey kalır; telefon yan yatınca ekran görüntüsü onunla döner (ada solda).
    screen = np.asarray(shot.convert("RGB").rotate(90, expand=True))
    sh, sw = screen.shape[:2]
    src = np.array([[0, 0], [sw, 0], [sw, sh], [0, sh]], dtype=np.float32)
    warped = cv2.warpPerspective(screen, cv2.getPerspectiveTransform(src, quad), (w, h), flags=cv2.INTER_AREA)

    # Ekranın kendi şekli (yuvarlak köşeler, adanın üstü dahil) maske olur.
    shape = np.zeros((h, w), np.uint8)
    cv2.drawContours(shape, [cv2.convexHull(contour)], -1, 255, cv2.FILLED)
    shape = cv2.dilate(shape, np.ones((5, 5), np.uint8))
    alpha = cv2.GaussianBlur(shape, (3, 3), 0).astype(float)[..., None] / 255
    out = (warped * alpha + base * (1 - alpha)).astype(np.uint8)

    # Kenarda kalan yeşil sızıntıyı çerçeve rengine çek.
    band = cv2.dilate(shape, np.ones((9, 9), np.uint8)) > 0
    spill = band & (greenness(out) > 20)
    out[spill] = (18, 18, 24)
    return Image.fromarray(out)


def main() -> None:
    if len(sys.argv) != 6:
        sys.exit(__doc__)
    render_path, shot_path, lang, kind, out = sys.argv[1:]
    (w, h), title_pt, tag_pt, _ = LAYOUTS[kind]
    img = place_screen(cover(Image.open(render_path), (w, h)).convert("RGB"), Image.open(shot_path))

    title, tagline = COPY[lang]
    d = ImageDraw.Draw(img)
    title_f, tag_f = font(title_pt, "Bold"), font(tag_pt, "Medium")
    # header: iPhone'da üst ortaya Dynamic Island biner, başlık onun altında başlar.
    y = round(h * (0.17 if kind == "header" else 0.09))
    d.text(((w - d.textlength(title, font=title_f)) / 2, y), title, font=title_f, fill=WHITE)
    y += sum(title_f.getmetrics()) + round(tag_pt * 0.45)
    d.text(((w - d.textlength(tagline, font=tag_f)) / 2, y), tagline, font=tag_f, fill=LAVENDER)

    img.convert("RGB").save(out)
    print(out)


if __name__ == "__main__":
    main()
