#!/usr/bin/env python3
"""把真机拍的截图合成为与 make_screenshots.py 同样风格的商店页。

用法:
    1. 把真机截图放进 AppStore/device-shots/
       liveactivity-lock.png / dynamic-island.png / widget-home.png / control-center.png
    2. python3 AppStore/add_device_shots.py

输出:
    AppStore/Screenshots/<语言>/6.9inch/06+.png
    AppStore/Screenshots/<语言>/6.1inch/06+.png

依赖: Pillow
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "device-shots")
OUT_ROOT = os.path.join(HERE, "Screenshots")

SETS = {
    "6.9inch": {"size": (1320, 2868), "start": 6},
    "6.1inch": {"size": (1206, 2622), "start": 6},
}

# 语言 -> 文件名 -> (标题, 副标题)
SHOTS = {
    "zh-Hans": {
        "liveactivity-lock": ("锁屏实时活动，抬头就能看到", "倒计时常驻锁屏，到点前不用解锁"),
        "dynamic-island": ("灵动岛也能操作", "点对勾直接完成，不用打开 App"),
        "widget-home": ("小组件直接完成或推迟", "放在主屏，随手一点就完成"),
        "control-center": ("控制中心一键完成", "最紧急的事件，一触即发"),
    },
    "en": {
        "liveactivity-lock": ("Live Activity on the Lock Screen", "Always visible — no need to unlock"),
        "dynamic-island": ("Works from the Dynamic Island", "Tap the checkmark to finish it"),
        "widget-home": ("Finish or snooze on the widget", "Right there on your Home Screen"),
        "control-center": ("One tap in Control Center", "Finishes your most urgent event"),
    },
}

GRAD_TOP = (67, 56, 202)
GRAD_BOTTOM = (124, 58, 237)
FONT_ZH_BOLD = "/System/Library/Fonts/Hiragino Sans GB.ttc"
FONT_ZH_REG = "/System/Library/Fonts/STHeiti Light.ttc"
FONT_EN = "/System/Library/Fonts/SFNS.ttf"


def load_font(size, bold=True, lang="zh-Hans"):
    try:
        if lang == "en":
            font = ImageFont.truetype(FONT_EN, size, index=0)
            try:
                font.set_variation_by_name("Bold" if bold else "Regular")
            except Exception:
                pass
            return font
        if bold:
            return ImageFont.truetype(FONT_ZH_BOLD, size, index=0)
        return ImageFont.truetype(FONT_ZH_REG, size)
    except Exception:
        return ImageFont.load_default()


def gradient(size):
    w, h = size
    strip = Image.new("RGB", (1, h))
    px = strip.load()
    for y in range(h):
        t = y / max(h - 1, 1)
        px[0, y] = tuple(int(GRAD_TOP[i] + (GRAD_BOTTOM[i] - GRAD_TOP[i]) * t) for i in range(3))
    return strip.resize((w, h))


def rounded(img, radius):
    img = img.convert("RGB")
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, img.width - 1, img.height - 1], radius=radius, fill=255)
    out = Image.new("RGB", img.size, (255, 255, 255))
    out.paste(img, (0, 0), mask)
    return out


def with_shadow(img, radius, blur, offset, opacity=95):
    w, h = img.size
    pad = blur * 3
    canvas = Image.new("RGBA", (w + pad * 2, h + pad * 2), (0, 0, 0, 0))
    sh = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([0, 0, w - 1, h - 1], radius=radius, fill=(22, 14, 64, opacity))
    sh = sh.filter(ImageFilter.GaussianBlur(blur))
    canvas.paste(sh, (pad, pad + offset), sh)
    card = rounded(img, radius).convert("RGBA")
    canvas.paste(card, (pad, pad), card)
    return canvas


def main():
    lang = "zh-Hans"
    if "--lang" in sys.argv:
        i = sys.argv.index("--lang")
        if i + 1 < len(sys.argv):
            lang = sys.argv[i + 1]

    if not os.path.isdir(SRC):
        print("没有找到 %s" % SRC)
        return 1

    files = sorted(f for f in os.listdir(SRC)
                   if f.lower().endswith(".png") and
                   os.path.splitext(f)[0] in SHOTS[lang])
    if not files:
        print("%s 里没有可识别的截图。" % SRC)
        print("支持的文件名: " + ", ".join(sorted(SHOTS[lang])))
        return 1

    for set_name, cfg in SETS.items():
        out_dir = os.path.join(OUT_ROOT, lang, set_name)
        os.makedirs(out_dir, exist_ok=True)
        W, H = cfg["size"]
        scale = W / 1320
        idx = cfg["start"]

        for fname in files:
            key = os.path.splitext(fname)[0]
            title, subtitle = SHOTS[lang][key]
            shot = Image.open(os.path.join(SRC, fname)).convert("RGB")
            # 去掉顶部状态栏，让内容更饱满
            top_crop = int(150 * scale)
            if shot.height > top_crop + 100:
                shot = shot.crop((0, top_crop, shot.width, shot.height))
            target_w = int(940 * scale)
            shot = shot.resize((target_w, int(shot.height * target_w / shot.width)), Image.LANCZOS)
            card = with_shadow(shot, radius=int(78 * scale), blur=int(38 * scale),
                               offset=int(16 * scale))

            canvas = gradient((W, H))
            x = (W - card.width) // 2
            top = int(320 * scale)
            bottom = H - int(110 * scale)
            y = max(top, top + (bottom - top - card.height) // 2)
            canvas.paste(card, (x, y), card)

            d = ImageDraw.Draw(canvas)
            d.text((int(96 * scale), int(150 * scale)), title,
                   font=load_font(int(68 * scale), lang=lang), fill=(255, 255, 255))
            d.text((int(96 * scale), int(246 * scale)), subtitle,
                   font=load_font(int(34 * scale), bold=False, lang=lang), fill=(226, 221, 255))

            out = os.path.join(out_dir, "%02d.png" % idx)
            canvas.convert("RGB").save(out, "PNG")
            print("  %s/%02d.png  <- %s" % (set_name, idx, fname))
            idx += 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
