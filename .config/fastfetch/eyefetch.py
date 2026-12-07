#!/usr/bin/env python3
# eyefetch: fastfetch с живым ASCII-глазом слева.
# Глаз — порт рендера asciieye (https://github.com/excepterr/asciieye, MIT, (c) excepterr) на чистый Python:
# сфера с радужкой, зрачком, веками и «чернильной» кожей вокруг, переведённые в символы по плотности.
# Глаз открывается, моргает и следит за курсором мыши (через hyprctl), пока не нажата любая клавиша
# или не прошло --time секунд. Последний кадр остаётся на экране и сохраняется в
# ~/.cache/eyefetch/logo.txt — его показывает обычный fastfetch как логотип.
#
#   eyefetch [--time 30] [--fps 20] [--theme ice|violet|blood|emerald|ash|rose] [--static]
import argparse
import json
import math
import os
import random
import re
import select
import shutil
import signal
import subprocess
import sys
import termios
import time
import tty

CACHE = os.path.expanduser("~/.cache/eyefetch")
COLS, ROWS = 64, 24        # размер глаза в символах: подгоняется под ширину терминала и высоту вывода fastfetch
CELL_ASPECT = 0.48         # ширина символа / высота символа (уточняется по реальному размеру окна)
MAX_COLS, MIN_COLS = 72, 20
RAMP = " .,:;!/|\\~+-=?*#%@MW&8$"
TEX = 128

THEMES = {  # env, iris, veins, pattern — из asciieye
    "ice":     ([0.45, 0.75, 1.0], [0.45, 0.75, 1.0], [0.45, 0.75, 1.0], [0.85, 0.95, 1.0]),
    "violet":  ([0.62, 0.30, 1.0], [0.62, 0.28, 1.0], [0.65, 0.30, 1.0], [0.82, 0.55, 1.0]),
    "blood":   ([1.0, 0.15, 0.18], [1.0, 0.12, 0.16], [1.0, 0.12, 0.10], [1.0, 0.95, 0.96]),
    "emerald": ([0.25, 1.0, 0.45], [0.25, 1.0, 0.45], [0.20, 0.95, 0.45], [0.80, 1.0, 0.88]),
    "ash":     ([0.85, 0.85, 0.88], [0.85, 0.85, 0.88], [0.80, 0.80, 0.85], [1.0, 1.0, 1.0]),
    "rose":    ([1.0, 0.35, 0.62], [1.0, 0.35, 0.62], [1.0, 0.38, 0.62], [1.0, 0.60, 0.80]),
}

sin, cos, exp, sqrt, atan2 = math.sin, math.cos, math.exp, math.sqrt, math.atan2


def clamp(x, a=0.0, b=1.0):
    return a if x < a else b if x > b else x


def smoothstep(e0, e1, x):
    t = clamp((x - e0) / (e1 - e0 + 1e-8))
    return t * t * (3 - 2 * t)


def noise(x, y, s):
    n = (sin(x * 2.3 + y * 3.1 + s) * 0.45 + cos(x * 5.7 - y * 4.9 + s * 1.6) * 0.30
         + sin(x * 13.1 + y * 11.7 - s * 2.1) * 0.15 + cos(x * 27.3 - y * 23.9 + s * 0.7) * 0.10)
    return 0.5 + 0.5 * n


def texture():
    """Процедурная текстура радужки/кожи (как в asciieye), кэшируется на диск."""
    path = os.path.join(CACHE, f"tex-{TEX}.json")
    try:
        with open(path) as f:
            return json.load(f)
    except (OSError, ValueError):
        pass
    out = []
    inv = TEX - 1
    for j in range(TEX):
        v = j / inv
        for i in range(TEX):
            u = i / inv
            du, dv = u - 0.5, v - 0.5
            rad = sqrt(du * du + dv * dv)
            ang = atan2(dv, du)
            n1, n2, n3 = noise(u * 6.5, v * 6.5, 1.3), noise(u * 14, v * 14, 3.7), noise(u * 29, v * 29, 7.1)
            fbm = 0.52 * n1 + 0.32 * n2 + 0.16 * n3
            rays = (0.48 * abs(sin(ang * 8 + n1 * 1.4)) ** 3 + 0.36 * abs(cos(ang * 15 - rad * 18)) ** 4
                    + 0.28 * abs(sin(ang * 27 + sin(rad * 22) * 1.8)) ** 2)
            ip = clamp(0.28 + 0.52 * fbm + 0.42 * rays - 0.38 * exp(-((rad - 0.17) ** 2) / 0.008))
            ir, ig = clamp(0.42 + 0.58 * ip), clamp((ip - 0.24) * 1.05)
            cheek = exp(-(((u - 0.26) ** 2) / 0.08 + ((v - 0.78) ** 2) / 0.06)) * 0.42
            brow = exp(-(((u - 0.72) ** 2) / 0.10 + ((v - 0.22) ** 2) / 0.05)) * 0.24
            sv = clamp(fbm * 0.88 + cheek + brow - 0.16)
            sr, sg = clamp(sv * 1.12), clamp((sv - 0.28) * 1.25)
            m = smoothstep(0.38, 0.30, rad)
            out.append((round(ir * m + sr * (1 - m), 3), round(ig * m + sg * (1 - m), 3)))
    os.makedirs(CACHE, exist_ok=True)
    with open(path, "w") as f:
        json.dump(out, f)
    return out


class Eye:
    def __init__(self, cols, rows, theme):
        self.cols, self.rows = cols, rows
        self.env, self.iris, self.vein, self.pat = THEMES[theme]
        self.tex = texture()
        self.yaw = self.pitch = self.vyaw = self.vpitch = 0.0
        self.pupil = 1.0
        aspect = cols * CELL_ASPECT / rows
        scale = min(aspect / 1.62, 1.0)   # глаз занимает ~90% ширины блока
        rs = 1.18
        rng = random.Random(666)
        self.grid = []
        for r in range(rows):
            gy = -1 + 2 * r / (rows - 1)
            for c in range(cols):
                gx = -1 + 2 * c / (cols - 1)
                x, y = gx * aspect / scale, gy / scale
                nz = sqrt(max(rs * rs - x * x - y * y, 0.0)) / rs
                # Края блока плавно гаснут, чтобы вокруг глаза было «облако», а не прямоугольник
                fade = clamp(1.25 - (gx * gx + gy * gy) * 0.95)
                self.grid.append((x, y, x / rs, y / rs, nz, rng.uniform(-0.06, 0.06), fade))

    def sample(self, u, v):
        m = TEX - 1
        ix = min(max(int(u * m), 0), m)
        iy = min(max(int(v * m), 0), m)
        return self.tex[iy * TEX + ix]

    def step(self, dt, mx, my, t, blink):
        sx = 0.014 * sin(t * 7.3) + 0.008 * cos(t * 17.1)
        sy = 0.010 * cos(t * 6.1) + 0.006 * sin(t * 14.9)
        dy = clamp(mx * 0.56 + sx, -0.62, 0.62)
        dp = clamp(my * 0.44 + sy, -0.46, 0.46)
        self.vyaw += ((dy - self.yaw) * 78 - self.vyaw * 14.5) * dt
        self.vpitch += ((dp - self.pitch) * 78 - self.vpitch * 14.5) * dt
        self.yaw += self.vyaw * dt
        self.pitch += self.vpitch * dt
        prox = clamp(1 - sqrt(mx * mx + my * my) / 0.85)
        target = clamp(1.12 - 0.46 * prox, 0.35, 2.2)
        self.pupil += (target - self.pupil) * min(dt * 11, 1.0)
        self.lid = clamp((0.764 - 0.06 * prox) * (1 - blink), 0.02, 0.95)
        self.threat = clamp(prox * 0.85, 0, 1.6)

    def pixel(self, cell):
        ax, ay, nx, ny, nz, grain, fade = cell
        tx = ax * 0.97 + ay * 0.20
        ty = -ax * 0.20 + ay * 0.97
        shift = self.pitch * 0.32
        q0 = clamp(1 - (tx / 1.46) ** 2)
        sq = sqrt(q0)
        arch = sq * sqrt(sq)
        uy = -self.lid * 0.92 * arch + shift * 0.62
        ly = self.lid * 0.80 * arch + shift * 0.34
        inside = uy < ty < ly and abs(tx) < 1.46
        if inside:
            x1 = nx * self.cy + nz * self.sy
            z1 = -nx * self.sy + nz * self.cy
            y2 = ny * self.cp - z1 * self.sp
            z2 = ny * self.sp + z1 * self.cp
            proj = 0.54 / max(z2 + 0.50, 0.35)
            u, v = 0.5 + x1 * proj, 0.5 + y2 * proj
            du, dv = u - 0.5, v - 0.5
            rad = sqrt(du * du + dv * dv)
            ang = atan2(dv, du)
            outer = 0.34
            if rad >= outer:  # белок с прожилками
                veins = abs(sin(ang * 14 + sin(rad * 22) * 2.2)) ** 9 * smoothstep(outer, outer + 0.2, rad)
                spl = noise(u * 22, v * 22, 3.1)
                shade = clamp(0.95 - (rad - outer) * 1.15 - 0.18 * (1 - nz), 0.22, 1.0)
                if spl > 0.87:
                    r0 = g0 = b0 = 0.02
                else:
                    r0, g0, b0 = (clamp(shade * (1 - veins + veins * k)) for k in self.vein)
            elif rad < self.pupil_r:
                r0 = g0 = b0 = 0.01
            else:  # радужка
                warp = smoothstep(outer, 0.06, rad)
                rw = rad * (1 + warp * (self.pupil_inv - 1) * 0.52)
                tex = self.sample(0.5 + cos(ang) * rw, 0.5 + sin(ang) * rw)
                rl = 0.30 * tex[0] + 0.59 * tex[1]
                base = (abs(sin(ang * 7 + 0.35)) ** 10 * 0.85 + abs(cos(ang * 13 - 0.8)) ** 14 * 0.70
                        + abs(sin(ang * 23 + rad * 18)) ** 6 * 0.45)
                dr = rad - (outer - 0.055)
                rim = exp(-(dr * dr) / 0.0022) * (0.45 + 0.85 * noise(ang * 4.5, rad * 20, 1.7))
                iw = clamp(base * 0.72 + (0.88 if rl > 0.42 else 0.0) + rim * 0.78)
                fib = 0.42 + 0.58 * abs(sin(ang * 28 + sin(rad * 25) * 1.6))
                ic = clamp((0.52 + 0.55 * tex[0] + 0.38 * fib) * (1 + 0.45 * self.threat))
                r0, g0, b0 = (clamp(max(ic * k, iw * p)) for k, p in zip(self.iris, self.pat))
                if rad >= outer - 0.032:
                    r0, g0, b0 = r0 * 0.2, g0 * 0.2, b0 * 0.2
            # блики
            p1x, p1y = ax + 0.18 - self.yaw * 0.45, ay + 0.16 - self.pitch * 0.45
            p2x, p2y = ax - 0.24 - self.yaw * 0.35, ay - 0.12 - self.pitch * 0.35
            gl = clamp(exp(-(p1x * p1x + p1y * p1y) / 0.0055) + 0.85 * exp(-(p2x * p2x + p2y * p2y) / 0.0025))
            r0, g0, b0 = min(r0 + gl, 1), min(g0 + gl, 1), min(b0 + gl, 1)
            sh = smoothstep(0, 0.14, ty - uy) * smoothstep(0, 0.06, ly - ty)
            r, g, b = r0 * (0.28 + 0.72 * sh), g0 * (0.16 + 0.84 * sh), b0 * (0.16 + 0.84 * sh)
        else:  # «чернильная» кожа вокруг
            ku = 0.5 + ax * 0.34
            kv = 0.5 + ay * 0.45 + (0.72 - self.lid) * 0.22 * (1 if ty > (uy + ly) * 0.5 else -1)
            s = self.sample(ku, kv)
            lum = clamp(0.35 * s[0] + 0.50 * s[1] + 0.35 * noise(ax * 7, ay * 8, 2.4))
            if lum > 0.62:
                r, g, b = (0.92 * (0.5 + 0.5 * e) for e in self.env)
            elif lum > 0.22:
                bse = clamp(lum * 1.25 * (1 + 0.2 * self.threat), 0.25, 0.98)
                r, g, b = (bse * e for e in self.env)
            else:
                r = g = b = 0.03
            r, g, b = r * fade, g * fade, b * fade
        atx = abs(tx)
        if atx < 1.46:  # контур век и ресницы
            black = abs(ty - uy) < 0.048 or abs(ty - ly) < 0.036
            if not black and atx < 1.42 and uy - 0.40 < ty <= uy + 0.05:
                black = sin(tx * 24 + sin(ty * 15) * 2.1) + 0.6 * cos(tx * 43 - ty * 10) > 0.28 + (uy - ty) * 1.9
            if not black and atx < 1.40 and ly - 0.04 <= ty < ly + 0.32:
                black = sin(tx * 20 - cos(ty * 13) * 1.8) + 0.55 * cos(tx * 39 + ty * 9) > 0.38 + (ty - ly) * 2.2
            if black:
                return None
        dens = clamp(max(r, g, b) + grain * 0.6)
        if dens <= 0.10:
            return None
        ch = RAMP[min(int(dens * (len(RAMP) - 1)), len(RAMP) - 1)]
        return ch, int(r * 255), int(g * 255), int(b * 255)

    def render(self):
        self.cy, self.sy = cos(-self.yaw), sin(-self.yaw)
        self.cp, self.sp = cos(self.pitch), sin(self.pitch)
        self.pupil_r = 0.135 * self.pupil
        self.pupil_inv = 1 / max(self.pupil, 0.48)
        lines = []
        cells = self.grid
        for r in range(self.rows):
            out, last = [], None
            for c in range(self.cols):
                px = self.pixel(cells[r * self.cols + c])
                if px is None:
                    out.append(" ")
                    continue
                ch, R, G, B = px
                col = (R >> 3, G >> 3, B >> 3)  # чуть огрубляем цвет — меньше escape-кодов
                if col != last:
                    out.append(f"\x1b[38;2;{R};{G};{B}m")
                    last = col
                out.append(ch)
            out.append("\x1b[0m")
            lines.append("".join(out))
        return lines


ANSI = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")


def visible_len(s):
    return len(ANSI.sub("", s))


def term_geometry():
    """(колонки, строки, ширина_символа/высота_символа) по ioctl; аспект по умолчанию — 0.48."""
    import fcntl
    import struct
    try:
        rows, cols, xp, yp = struct.unpack("HHHH", fcntl.ioctl(sys.stdout.fileno(), termios.TIOCGWINSZ, b"\0" * 8))
        aspect = (xp / cols) / (yp / rows) if xp and yp else CELL_ASPECT
        return cols, rows, aspect
    except OSError:
        c, r = shutil.get_terminal_size()
        return c, r, CELL_ASPECT


def fastfetch_lines(path=None):
    if path:
        with open(path) as f:
            return f.read().rstrip("\n").split("\n")
    try:
        r = subprocess.run(["fastfetch", "--logo", "none", "--pipe", "false"], capture_output=True, text=True,
                           timeout=10)
        return r.stdout.rstrip("\n").split("\n")
    except (OSError, subprocess.TimeoutExpired):
        return []


class Pointer:
    """Где курсор мыши относительно глаза: (-1..1, -1..1). Без Hyprland — глаз сам оглядывается."""

    def __init__(self, top_row):
        self.ok = False
        self.target = (0.0, 0.0)
        self.next_t = 0.0
        try:
            win = json.loads(subprocess.run(["hyprctl", "-j", "activewindow"], capture_output=True,
                                            text=True, timeout=1).stdout)
            tc, tr, _ = term_geometry()
            cw, chh = win["size"][0] / tc, win["size"][1] / tr
            self.cx = win["at"][0] + (2 + COLS / 2) * cw
            self.cy = win["at"][1] + (top_row + ROWS / 2) * chh
            self.ok = True
        except Exception:
            pass

    def get(self, t):
        if self.ok:
            try:
                out = subprocess.run(["hyprctl", "cursorpos"], capture_output=True, text=True, timeout=0.2).stdout
                x, y = (float(v) for v in out.split(","))
                return clamp((x - self.cx) / 900, -1, 1), clamp((y - self.cy) / 700, -1, 1)
            except Exception:
                self.ok = False
        if t >= self.next_t:
            self.target = (random.uniform(-0.8, 0.8), random.uniform(-0.5, 0.5))
            self.next_t = t + random.uniform(0.8, 2.2)
        return self.target


def cursor_row(fd):
    """Номер строки курсора (0-based) через запрос DSR; None, если терминал не ответил."""
    try:
        os.write(sys.stdout.fileno(), b"\x1b[6n")
        buf = b""
        end = time.time() + 0.3
        while time.time() < end:
            if select.select([fd], [], [], 0.05)[0]:
                buf += os.read(fd, 32)
                m = re.search(rb"\x1b\[(\d+);(\d+)R", buf)
                if m:
                    return int(m.group(1)) - 1
    except OSError:
        pass
    return None


def main():
    global ROWS
    ap = argparse.ArgumentParser(description="fastfetch с живым ASCII-глазом")
    ap.add_argument("--time", type=float, default=30, help="сколько секунд анимировать (0 — до нажатия клавиши)")
    ap.add_argument("--fps", type=float, default=20)
    ap.add_argument("--theme", default="ice", choices=THEMES)
    ap.add_argument("--static", action="store_true", help="без анимации: один кадр с открытым глазом")
    ap.add_argument("--info", help="готовый вывод fastfetch (иначе eyefetch запустит его сам)")
    a = ap.parse_args()

    global COLS, CELL_ASPECT
    info = fastfetch_lines(a.info)
    tcols, trows, CELL_ASPECT = term_geometry()
    if sys.stdout.isatty():
        # Новое окно kitty Hyprland растягивает не сразу — ждём, пока размер перестанет меняться
        for _ in range(8):
            time.sleep(0.05)
            g = term_geometry()
            if g[:2] == (tcols, trows):
                break
            tcols, trows, CELL_ASPECT = g
    info_w = max((visible_len(l) for l in info), default=0)
    COLS = min(MAX_COLS, tcols - info_w - 5)
    if not sys.stdout.isatty():  # вывод в файл/пайп (например, --static для логотипа): фиксированный размер
        COLS, trows = 56, 999
    if COLS < MIN_COLS or len(info) + 1 >= trows:  # глаз не помещается — просто fastfetch
        print("\n".join(info))
        return
    ROWS = max(len(info), 18)
    info += [""] * (ROWS - len(info))
    # В узком окне глаз упирается в ширину: рисуем его в меньшем числе строк и центрируем по вертикали,
    # иначе вокруг маленького глаза остаётся высокая полоса «чернил»
    eye_rows = min(ROWS, max(8, int(COLS * CELL_ASPECT / 1.62)))
    pad_top = (ROWS - eye_rows) // 2
    blank = " " * COLS
    eye = Eye(COLS, eye_rows, a.theme)
    _render = eye.render
    eye.render = lambda: [blank] * pad_top + _render() + [blank] * (ROWS - eye_rows - pad_top)

    def frame(lines):
        return "\n".join(f" {l}   {i}" for l, i in zip(lines, info))

    def save_logo(lines):
        os.makedirs(CACHE, exist_ok=True)
        with open(os.path.join(CACHE, "logo.txt"), "w") as f:
            f.write("\n".join(lines[: ROWS]) + "\n")

    interactive = sys.stdin.isatty() and sys.stdout.isatty() and not a.static
    if not interactive:
        for i in range(60):
            eye.step(1 / 30, 0.0, 0.0, i / 30, 0.0)
        lines = eye.render()
        save_logo(lines)
        print(frame(lines))
        return

    fd = sys.stdin.fileno()
    old = termios.tcgetattr(fd)
    out = sys.stdout
    lines = None
    try:
        tty.setcbreak(fd)
        # Освобождаем место под блок, чтобы прокрутка не сбивала перерисовку
        out.write("\x1b[?25l" + "\n" * (ROWS - 1) + f"\x1b[{ROWS - 1}A")
        out.flush()
        top = cursor_row(fd) or 0
        ptr = Pointer(top)
        start = last = time.time()
        next_blink = 2.5
        blink_t = -1.0
        first = True
        while True:
            now = time.time()
            t, dt = now - start, min(now - last, 0.1)
            last = now
            # Открытие глаза в начале, потом моргание раз в 2.5–5 с
            blink = 1 - smoothstep(0.05, 0.6, t)
            if t >= next_blink:
                blink_t, next_blink = t, t + random.uniform(2.5, 5.0)
            if 0 <= t - blink_t < 0.22:
                blink = max(blink, sin(math.pi * (t - blink_t) / 0.22))
            mx, my = ptr.get(t)
            eye.step(dt, mx, my, t, blink)
            lines = eye.render()
            if not first:
                out.write(f"\x1b[{ROWS - 1}A\r")
            out.write(frame(lines).replace("\n", "\x1b[K\n") + "\x1b[K")
            out.flush()
            first = False
            if a.time and t > a.time:
                break
            wait = max(0.0, 1 / a.fps - (time.time() - now))
            if select.select([fd], [], [], wait)[0]:
                os.read(fd, 64)  # съедаем нажатую клавишу, чтобы она не попала в shell
                break
    except KeyboardInterrupt:
        pass
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, old)
        out.write("\x1b[0m\x1b[?25h\n")
        out.flush()
    if lines:
        save_logo(lines)


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    main()
