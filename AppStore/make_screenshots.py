#!/usr/bin/env python3
"""把模拟器截图与小组件渲染合成为 App Store 商店截图。

用法:
    python3 AppStore/make_screenshots.py

依赖: Pillow (pip install Pillow)
输入: /tmp/shots/<尺寸>/ 下的模拟器截图 + widget-*.png 小组件渲染
输出: AppStore/Screenshots/<尺寸>/ 下的商店截图

尺寸遵循 Apple 现行规格（2026-12）:
    iPhone 6.9"/6.7"  1320 x 2868
    iPhone 6.3"/6.1"  1206 x 2622
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

SHOTS = "/tmp/shots"
OUT_ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "Screenshots")

SETS = {
    "6.9inch": {"dir": "1320", "size": (1320, 2868)},
    "6.1inch": {"dir": "1206", "size": (1206, 2622)},
}

SLIDES = [
    ("01-templates.png", "8 个场景模板", "考试、吃药、喂养、组间休息…… 点一下就能用", "app"),
    ("02-editor.png", "填个时间就好", "设定后就不用再打开 App 了", "app"),
    ("03-events.png", "所有事件，实时倒计时", "重复事件完成一次自动续到下一轮", "app"),
    ("04-settings.png", "没有账号，没有服务器", "数据只存在你的手机里", "app"),
    ("__widget.png", "主屏小组件，直接完成或推迟", "小、中、大三种尺寸，还能配 8 种主题色", "widget"),
]

GRAD_TOP = (67, 56, 202)
GRAD_BOTTOM = (124, 58, 237)
FONT_BOLD = "/System/Library/Fonts/Hiragino Sans GB.ttc"
FONT_REG = "/System/Library/Fonts/STHeiti Light.ttc"


def load_font(size, bold=True):
    try:
        if bold:
            return ImageFont.truetype(FONT_BOLD, size, index=0)
        return ImageFont.truetype(FONT_REG, size)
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


def text_block(draw, xy, title, subtitle, scale):
    x, y = xy
    draw.text((x, y), title, font=load_font(int(68 * scale)), fill=(255, 255, 255))
    draw.text((x, y + int(96 * scale)), subtitle,
              font=load_font(int(34 * scale), bold=False), fill=(226, 221, 255))


def widget_card(scale):
    """把三种尺寸的小组件渲染排进一张浅色卡片（浅色模式观感）。

    布局：中尺寸在上，小尺寸与大尺寸并排在下。
    """
    paths = {
        "small": os.path.join(SHOTS, "widget-small.png"),
        "medium": os.path.join(SHOTS, "widget-medium.png"),
        "large": os.path.join(SHOTS, "widget-large.png"),
    }
    if not all(os.path.exists(p) for p in paths.values()):
        return None

    # 逻辑尺寸（点）：small 170x170、medium 364x170、large 364x382
    s = 2.24 * scale
    w_small = int(170 * s)
    w_med = int(364 * s)
    w_large = int(364 * s)
    h_small = int(170 * s)
    h_med = int(170 * s)
    h_large = int(382 * s)

    gap = int(20 * scale)
    pad = int(30 * scale)
    row2_h = max(h_small, h_large)
    card_w = w_small + gap + w_large
    card_h = h_med + gap + row2_h + pad * 2

    card = Image.new("RGB", (card_w, card_h), (255, 255, 255))
    d = ImageDraw.Draw(card)
    d.rounded_rectangle([0, 0, card_w - 1, card_h - 1],
                        radius=int(56 * scale), fill=(255, 255, 255),
                        outline=(228, 226, 240), width=max(1, int(2 * scale)))

    radius = int(44 * scale)

    def place(name, w, h, x, y):
        im = Image.open(paths[name]).convert("RGBA")
        im = im.resize((w, h), Image.LANCZOS)
        tile = Image.new("RGBA", (w, h), (255, 255, 255, 255))
        tile.alpha_composite(im)
        mask = Image.new("L", (w, h), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, w - 1, h - 1], radius=radius, fill=255)
        card.paste(tile.convert("RGB"), (x, y), mask)

    place("medium", w_med, h_med, pad, pad)
    place("small", w_small, h_small, pad, pad + h_med + gap)
    place("large", w_large, h_large, pad + w_small + gap, pad + h_med + gap)
    return card


def main():
    # 只重做指定的几张（--only 03,04），其余保持原样不动
    only = None
    if len(sys.argv) > 1 and sys.argv[1] == "--only":
        only = set(sys.argv[2].split(","))

    missing = []
    for set_name, cfg in SETS.items():
        src_dir = os.path.join(SHOTS, cfg["dir"])
        out_dir = os.path.join(OUT_ROOT, set_name)
        os.makedirs(out_dir, exist_ok=True)
        W, H = cfg["size"]
        scale = W / 1320

        for idx, (fname, title, subtitle, kind) in enumerate(SLIDES, start=1):
            if only is not None and "%02d" % idx not in only:
                continue
            canvas = gradient((W, H))
            draw = ImageDraw.Draw(canvas)

            if kind == "app":
                src = os.path.join(src_dir, fname)
                if not os.path.exists(src):
                    missing.append(src)
                    continue
                shot = Image.open(src).convert("RGB")
                top_crop = int(150 * scale)
                shot = shot.crop((0, top_crop, shot.width, shot.height))
                target_w = int(940 * scale)
                shot = shot.resize((target_w, int(shot.height * target_w / shot.width)), Image.LANCZOS)
                card = with_shadow(shot, radius=int(78 * scale), blur=int(38 * scale),
                                   offset=int(16 * scale))
            else:
                sheet = widget_card(scale)
                if sheet is None:
                    missing.append("widget renders")
                    continue
                card = with_shadow(sheet, radius=int(56 * scale), blur=int(38 * scale),
                                   offset=int(16 * scale))

            x = (W - card.width) // 2
            top = int(320 * scale)
            bottom = H - int(110 * scale)
            y = max(top, top + (bottom - top - card.height) // 2)
            canvas.paste(card, (x, y), card)

            text_block(draw, (int(96 * scale), int(150 * scale)), title, subtitle, scale)

            out = os.path.join(out_dir, "%02d.png" % idx)
            canvas.convert("RGB").save(out, "PNG")
            print("  %s/%s  %dx%d" % (set_name, os.path.basename(out), W, H))

    if missing:
        print("\n缺少输入文件:")
        for m in missing:
            print("  -", m)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
