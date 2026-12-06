#!/usr/bin/env python3
# Готовит превью обоев для ленты: каждую картинку режет в параллелограмм (наклон вправо, как в Prism)
# в двух вариантах — узкий (обычная карточка) и широкий с рамкой (выбранная карточка).
# Превью кэшируются: ключ — имя файла + время изменения + размеры, так что повторные открытия мгновенные.
#
# thumbs.py <папка_обоев> <папка_кэша> <ширина_узкой> <ширина_широкой> <высота> <наклон> <цвет_рамки>
# Печатает по строке на обои: <путь>\t<узкое_превью>\t<широкое_превью>
import hashlib
import os
import subprocess
import sys
import tempfile

import cairo

EXTS = {".jpg", ".jpeg", ".png", ".webp", ".bmp", ".gif", ".avif", ".jxl"}


def rgb(hexstr):
    h = hexstr.lstrip("#")[:6]
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def parallelogram(cr, w, h, s, inset=0.0):
    cr.move_to(s + inset, inset)
    cr.line_to(w - inset, inset)
    cr.line_to(w - s - inset, h - inset)
    cr.line_to(inset, h - inset)
    cr.close_path()


def make(src, out, w, h, s, border):
    with tempfile.NamedTemporaryFile(suffix=".png") as tmp:
        # Быстрое уменьшение: jpeg:size заставляет декодер сразу читать картинку в меньшем размере
        subprocess.run(["magick", "-define", f"jpeg:size={w * 2}x{h * 2}", src + "[0]",
                        "-resize", f"{w}x{h}^", "-gravity", "center", "-extent", f"{w}x{h}",
                        "PNG32:" + tmp.name], check=True, capture_output=True)
        img = cairo.ImageSurface.create_from_png(tmp.name)
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    cr = cairo.Context(surf)
    parallelogram(cr, w, h, s)
    cr.set_source_surface(img, 0, 0)
    cr.fill()
    if border:
        lw = 3.0
        parallelogram(cr, w, h, s, inset=lw / 2)
        cr.set_source_rgb(*rgb(border))
        cr.set_line_width(lw)
        cr.set_line_join(cairo.LINE_JOIN_MITER)
        cr.stroke()
    surf.write_to_png(out)


def main():
    wdir, cache, nw, ww, h, s, border = sys.argv[1:8]
    nw, ww, h, s = int(nw), int(ww), int(h), int(s)
    wdir = os.path.expanduser(wdir)
    os.makedirs(cache, exist_ok=True)
    files = sorted(f for f in os.listdir(wdir)
                   if os.path.splitext(f)[1].lower() in EXTS and os.path.isfile(os.path.join(wdir, f)))
    keep = set()
    for f in files:
        src = os.path.join(wdir, f)
        st = os.stat(src)
        base = hashlib.sha1(f"{src}|{st.st_mtime_ns}|{h}|{s}".encode()).hexdigest()[:16]
        narrow = os.path.join(cache, f"{base}-n{nw}.png")
        wide = os.path.join(cache, f"{base}-w{ww}-{border.lstrip('#').lower()}.png")
        try:
            if not os.path.exists(narrow):
                make(src, narrow, nw, h, s, None)
            if not os.path.exists(wide):
                make(src, wide, ww, h, s, border)
        except Exception as e:  # битая картинка не должна ломать всю ленту
            print(f"skip {f}: {e}", file=sys.stderr)
            continue
        keep.update((os.path.basename(narrow), os.path.basename(wide)))
        print(f"{src}\t{narrow}\t{wide}", flush=True)
    # Чистим превью удалённых обоев и старых размеров/цветов
    for f in os.listdir(cache):
        if f.endswith(".png") and f not in keep:
            os.remove(os.path.join(cache, f))


if __name__ == "__main__":
    main()
