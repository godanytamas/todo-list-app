#!/usr/bin/env python3
"""Store képek összeállítása a nyers képernyőképekből.

Bemenet:  store/screenshots/raw/<nyelv>/<eszköz>/NN_nev.png
Kimenet:  store/screenshots/<nyelv>/<eszköz>/NN_nev.png (a store-ok által
          elvárt pontos méretben), valamint store/google_play/ grafikák.
Futtatás a projekt gyökeréből: python3 tool/store_screenshots/compose.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "store/screenshots/raw"
OUT = ROOT / "store/screenshots"
FONTS = Path(__file__).resolve().parent / "fonts"
TOP, BOTTOM = (0x5B, 0x7C, 0xFA), (0x7B, 0x4D, 0xEB)

HEADLINES = {
    "hu": {
        "01_summary": "Minden feladatod\negy pillantással",
        "02_list": "Prioritások, címkék,\nrészfeladatok",
        "03_task": "Határidők és\nemlékeztetők",
        "04_projects": "Projektek színekkel\nés ikonokkal",
        "tagline": "Letisztult feladatkezelő, minden eszközödön szinkronban.",
    },
    "en": {
        "01_summary": "All your tasks\nat a glance",
        "02_list": "Priorities, tags\nand subtasks",
        "03_task": "Due dates and\nreminders",
        "04_projects": "Projects with colors\nand icons",
        "tagline": "A clean task manager, in sync on all your devices.",
    },
}


def gradient(w, h):
    img = Image.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        for x in range(0, w):
            t = (x / w * 0.35 + y / h * 0.65)
            px[x, y] = tuple(int(a + (b - a) * t) for a, b in zip(TOP, BOTTOM))
    return img


def fast_gradient(w, h):
    small = gradient(64, 64)
    return small.resize((w, h), Image.BICUBIC)


def rounded(img, r):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, *img.size), r, fill=255)
    out = Image.new("RGBA", img.size)
    out.paste(img, (0, 0), mask)
    return out


def font(size, weight="Bold"):
    return ImageFont.truetype(str(FONTS / f"Inter-{weight}.otf"), size)


def compose(shot: Path, lang: str, key: str, dst: Path):
    raw = Image.open(shot).convert("RGB")
    W, H = raw.size
    landscape = W > H
    canvas = fast_gradient(W, H).convert("RGBA")
    draw = ImageDraw.Draw(canvas)

    title = HEADLINES[lang][key]
    fsize = int((H if landscape else W) * (0.055 if landscape else 0.075))
    f = font(fsize)
    top = int(H * (0.06 if landscape else 0.055))
    draw.multiline_text((W / 2, top), title, font=f, fill="white",
                        anchor="ma", align="center", spacing=fsize * 0.25)
    bbox = draw.multiline_textbbox((W / 2, top), title, font=f, anchor="ma",
                                   align="center", spacing=fsize * 0.25)

    scale = 0.78 if landscape else 0.82
    sw, sh = int(W * scale), int(H * scale)
    shot_img = raw.resize((sw, sh), Image.LANCZOS)
    radius = int(sw * (0.025 if landscape else 0.07))
    shot_img = rounded(shot_img, radius)
    x = (W - sw) // 2
    y = int(bbox[3]) + int(H * 0.04)

    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        (x, y + int(H * 0.01), x + sw, y + sh + int(H * 0.01)), radius,
        fill=(20, 10, 60, 110))
    shadow = shadow.filter(ImageFilter.GaussianBlur(int(W * 0.02)))
    canvas = Image.alpha_composite(canvas, shadow)
    canvas.alpha_composite(shot_img, (x, y))

    dst.parent.mkdir(parents=True, exist_ok=True)
    canvas.convert("RGB").save(dst, optimize=True)


def feature_graphic(lang):
    W, H = 1024, 500
    canvas = fast_gradient(W, H).convert("RGBA")
    logo = Image.open(ROOT / "store/logo/logo.png").convert("RGBA").resize((220, 220), Image.LANCZOS)
    # világos keret a logó köré, hogy a háttérből kiváljon
    ring = Image.new("RGBA", (244, 244), (0, 0, 0, 0))
    ImageDraw.Draw(ring).rounded_rectangle((0, 0, 243, 243), 58, fill=(255, 255, 255, 60))
    canvas.alpha_composite(ring, (68, 128))
    canvas.alpha_composite(logo, (80, 140))
    d = ImageDraw.Draw(canvas)
    d.text((350, 190), "Alpha ToDo List", font=font(64), fill="white", anchor="ls")
    tagline = HEADLINES[lang]["tagline"]
    words, lines, cur = tagline.split(), [], ""
    for w_ in words:
        test = (cur + " " + w_).strip()
        if d.textlength(test, font=font(30, "Medium")) > 620:
            lines.append(cur)
            cur = w_
        else:
            cur = test
    lines.append(cur)
    d.multiline_text((352, 225), "\n".join(lines), font=font(30, "Medium"),
                     fill=(255, 255, 255, 230), spacing=10)
    dst = ROOT / f"store/google_play/{lang}/feature_graphic_1024x500.png"
    dst.parent.mkdir(parents=True, exist_ok=True)
    canvas.convert("RGB").save(dst, optimize=True)


def main():
    for lang_dir in sorted(RAW.iterdir()):
        lang = lang_dir.name
        for device_dir in sorted(lang_dir.iterdir()):
            for shot in sorted(device_dir.glob("*.png")):
                dst = OUT / lang / device_dir.name / shot.name
                compose(shot, lang, shot.stem, dst)
                print("✓", dst.relative_to(ROOT))
        feature_graphic(lang)

    icon = Image.open(ROOT / "store/logo/icon_square.png").convert("RGB")
    (ROOT / "store/app_store").mkdir(parents=True, exist_ok=True)
    icon.save(ROOT / "store/app_store/app_icon_1024.png")
    (ROOT / "store/google_play").mkdir(parents=True, exist_ok=True)
    Image.open(ROOT / "store/logo/logo.png").convert("RGBA").resize(
        (512, 512), Image.LANCZOS).save(ROOT / "store/google_play/app_icon_512.png")


if __name__ == "__main__":
    main()
