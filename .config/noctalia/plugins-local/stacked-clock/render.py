#!/usr/bin/env python3
# Рисует часы в стиле Prism «Stacked» в PNG с прозрачным фоном:
# часы — жирные залитые цифры, под ними минуты контуром, сбоку снизу вверх день недели
# рукописным шрифтом с градиентом. Под всем мягкая тёмная тень, чтобы часы читались на светлых обоях.
#
# render.py <out.png> <HH> <MM> <день> <высота_px> <fg> <primary> <secondary> <shadow> <shadow_alpha>
import math
import sys

import cairo
import gi

gi.require_version("Pango", "1.0")
gi.require_version("PangoCairo", "1.0")
from gi.repository import Pango, PangoCairo  # noqa: E402

HEAVY = "Noto Sans Black"
SCRIPT = "Water Brush"


def rgb(hexstr):
    h = hexstr.lstrip("#")[:6]
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def text_path(cr, text, family, px, x, y):
    """Контур текста; (x, y) — левый верхний угол чернил (ink), а не логического бокса."""
    layout = PangoCairo.create_layout(cr)
    fd = Pango.FontDescription.from_string(family)
    fd.set_absolute_size(px * Pango.SCALE)
    layout.set_font_description(fd)
    layout.set_text(text, -1)
    ink, _ = layout.get_pixel_extents()
    cr.move_to(x - ink.x, y - ink.y)
    PangoCairo.layout_path(cr, layout)
    return ink.width, ink.height


def ink_size(text, family, px):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, 1, 1)
    cr = cairo.Context(s)
    w, h = text_path(cr, text, family, px, 0, 0)
    cr.new_path()
    return w, h


def main():
    out, hh, mm, day, height = sys.argv[1:6]
    fg, primary, secondary, shadow = (rgb(c) for c in sys.argv[6:10])
    shadow_a = float(sys.argv[10])
    H = int(height)

    # Раскладка на эталонном размере 100 px, потом масштабируем под нужную высоту.
    hw, hh_ = ink_size(hh, HEAVY, 100)
    mw, mh = ink_size(mm, HEAVY, 100)
    gap = 0.08 * hh_
    tall = hh_ + gap + mh
    s = H / tall
    px = 100 * s
    hw, hh_ = ink_size(hh, HEAVY, px)
    mw, mh = ink_size(mm, HEAVY, px)
    gap *= s
    tall = hh_ + gap + mh
    digits_w = max(hw, mw)

    # День недели: вдоль высоты двух строк цифр, слегка залезает на них.
    dlen, dthick = ink_size(day, SCRIPT, 100)
    day_px = 100 * tall / max(dlen, 1) * 0.92
    dlen, dthick = ink_size(day, SCRIPT, day_px)
    leak = dthick * 0.2

    pad = math.ceil(px * 0.18)  # место под тень
    W = math.ceil(digits_w - leak + dthick + 2 * pad)
    Ht = math.ceil(tall + 2 * pad)
    x0, y0 = pad, pad + (tall - (hh_ + gap + mh)) / 2

    def draw(cr, solid=None):
        """solid: рисовать всё одним цветом (для тени)."""
        def paint(color, alpha=1.0):
            c = solid or color
            cr.set_source_rgba(*c, alpha if solid is None else 1.0)

        # Часы — залитые
        text_path(cr, hh, HEAVY, px, x0 + (digits_w - hw) / 2, y0)
        paint(fg)
        cr.fill()
        # Минуты — контуром
        lw = max(px * 0.03, 1.5)
        text_path(cr, mm, HEAVY, px, x0 + (digits_w - mw) / 2, y0 + hh_ + gap)
        paint(primary)
        cr.set_line_width(lw * (3 if solid else 1))
        cr.set_line_join(cairo.LINE_JOIN_ROUND)
        cr.stroke()
        # День недели — поворот на четверть оборота, снизу вверх
        cr.save()
        cr.translate(x0 + digits_w - leak, y0 + tall)
        cr.rotate(-math.pi / 2)
        along = (tall - dlen) / 2
        text_path(cr, day, SCRIPT, day_px, along, 0)
        pen = max(day_px * 0.05, 1.5)
        cr.set_line_width(pen)
        cr.set_line_cap(cairo.LINE_CAP_ROUND)
        cr.set_line_join(cairo.LINE_JOIN_ROUND)
        if solid:
            cr.set_source_rgba(*solid, 1.0)
        else:
            g = cairo.LinearGradient(along, 0, along + dlen, 0)
            g.add_color_stop_rgb(0, *primary)
            g.add_color_stop_rgb(1, *secondary)
            cr.set_source(g)
        cr.fill_preserve()
        cr.stroke()
        cr.restore()

    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, Ht)
    cr = cairo.Context(surf)

    # Тень: рисуем силуэт в уменьшенном виде и растягиваем с билинейной фильтрацией —
    # получается мягкое размытое пятно. Два прохода с разным масштабом — мягче края.
    for k, a in (((12, 0.55), (6, 0.45), (3, 0.35)) if shadow_a > 0 else ()):
        small = cairo.ImageSurface(cairo.FORMAT_ARGB32, max(W // k, 1) + 2, max(Ht // k, 1) + 2)
        sc = cairo.Context(small)
        sc.scale(1 / k, 1 / k)
        draw(sc, solid=shadow)
        cr.save()
        cr.scale(k, k)
        pat = cairo.SurfacePattern(small)
        pat.set_filter(cairo.FILTER_GOOD)
        cr.set_source(pat)
        cr.paint_with_alpha(shadow_a * a)
        cr.restore()

    draw(cr)
    surf.write_to_png(out)
    print(W, Ht)
    cleanup(out)


def cleanup(out):
    # Картинки, брошенные прошлыми запусками Noctalia и перезагрузками плагина. Живые часы
    # рисуют новый файл каждую минуту, так что всё старше 10 минут уже никто не показывает.
    import glob
    import os
    import time
    limit = time.time() - 600
    for f in glob.glob(os.path.join(os.path.dirname(out) or ".", "clock-*.png")):
        try:
            if f != out and os.path.getmtime(f) < limit:
                os.remove(f)
        except OSError:
            pass


if __name__ == "__main__":
    main()
