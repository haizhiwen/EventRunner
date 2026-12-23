# -*- coding: utf-8 -*-
"""校验商店文案的字符数是否符合 Apple 上限。

直接解析 商店信息.md 里 <!-- copy:xxx --> 标记的字段，
保证校验的就是你真正会粘贴到 App Store Connect 的那段文字。

用法:
    python3 AppStore/validate_copy.py
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DOC = os.path.join(HERE, "商店信息.md")

LIMITS = {
    "name": 30,
    "subtitle": 30,
    "keywords": 100,
    "description": 4000,
    "promo": 170,
}

LABELS = {
    "name": "名称",
    "subtitle": "副标题",
    "keywords": "关键词",
    "description": "描述",
    "promo": "宣传文本",
}


def parse(path):
    if not os.path.exists(path):
        print("找不到 %s" % path)
        sys.exit(2)
    text = open(path, encoding="utf-8").read()
    out = {}
    for m in re.finditer(r"<!--\s*copy:([a-z.]+)\s*-->\n(.*?)\n<!--\s*/copy\s*-->",
                         text, re.S):
        out[m.group(1)] = m.group(2)
    return out


def main():
    fields = parse(DOC)
    if not fields:
        print("没有解析到任何 copy 字段")
        return 2

    ok = True
    print("商店文案字符数校验")
    print("-" * 52)
    for key in sorted(fields, key=lambda k: (k.split(".")[0], k)):
        lang, kind = key.split(".")
        if kind not in LIMITS:
            continue
        val = fields[key]
        n = len(val)
        limit = LIMITS[kind]
        if n > limit:
            ok = False
            print("  %-16s %4d / %-5d  超限 %d" % (key, n, limit, n - limit))
        else:
            print("  %-16s %4d / %-5d  OK" % (key, n, limit))
    print("-" * 52)
    print("全部通过" if ok else "存在超限项，请修改 商店信息.md 后重试")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
