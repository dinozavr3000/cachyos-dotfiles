# Всплывающее окно ввода имени вкладки (запускается из tab_prompt.py).
# Рисует затемнённую копию экрана и поверх неё — окошко в цветах текущей темы.
#   Enter — сохранить, Ctrl+C — очистить поле, Esc — отмена; кнопки кликабельны мышью.
import json
import os
import select
import signal
import sys
import termios
import tty
from typing import Any

from kittens.tui.handler import result_handler

try:
    from kitty.fast_data_types import wcswidth
except Exception:  # pragma: no cover
    def wcswidth(s: str) -> int:
        return len(s)

ESC = '\x1b'
CSI = ESC + '['


def rgb(h: str, bg: bool = False) -> str:
    h = h.lstrip('#')
    r, g, b = int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)
    return f'{CSI}{48 if bg else 38};2;{r};{g};{b}m'


def mix(a: str, b: str, t: float) -> str:
    a, b = a.lstrip('#'), b.lstrip('#')
    ca = [int(a[i:i + 2], 16) for i in (0, 2, 4)]
    cb = [int(b[i:i + 2], 16) for i in (0, 2, 4)]
    return '#' + ''.join(f'{round(x + (y - x) * t):02x}' for x, y in zip(ca, cb))


def clip(s: str, width: int) -> str:
    out, w = [], 0
    for ch in s:
        cw = max(wcswidth(ch), 0)
        if w + cw > width:
            break
        out.append(ch)
        w += cw
    return ''.join(out)


class Prompt:
    def __init__(self, payload: dict[str, Any], fd: int) -> None:
        self.fd = fd
        self.p = payload
        self.c = payload['colors']
        self.text = list(payload.get('prefill', ''))
        self.cur = len(self.text)
        self.buttons: list[tuple[str, int, int, int]] = []  # (action, row, col_start, col_end)
        self.result: str | None = None
        self.done = False

    # ---------- вывод ----------
    def w(self, s: str) -> None:
        os.write(self.fd, s.encode('utf-8'))

    def size(self) -> tuple[int, int]:
        sz = os.get_terminal_size(self.fd)
        return sz.lines, sz.columns

    def draw(self) -> None:
        c = self.c
        lines, cols = self.size()
        out = [CSI + '?25l', CSI + '0m', CSI + '2J']

        # затемнённый фон: текст экрана приглушённым цветом
        dim = rgb(c['dim'])
        for i, row in enumerate(self.p.get('rows', [])[:lines]):
            if row.strip():
                out.append(f'{CSI}{i + 1};1H{dim}{clip(row, cols)}{CSI}0m')

        box_w = max(min(60, cols - 4), 24)
        box_h = 7
        top = max((lines - box_h) // 2, 0) + 1
        left = max((cols - box_w) // 2, 0) + 1
        inner = box_w - 2
        # фон окошка чуть темнее фона темы: kitty рисует ячейки с цветом фона
        # по умолчанию прозрачными (background_opacity), а так — непрозрачно
        box_bg = mix(c['bg'], '#000000', 0.2)
        bg = rgb(box_bg, True)
        border = rgb(c['accent']) + bg
        fg = rgb(c['fg'])

        def at(r: int, col: int) -> str:
            return f'{CSI}{r};{col}H'

        blank = ' ' * inner
        # рамка из блоков 1/8 ячейки: линия ложится ровно по внешнему краю окошка
        out.append(at(top, left) + border + '\U0001FB7D' + '▔' * inner + '\U0001FB7E')
        for r in range(1, box_h - 1):
            out.append(at(top + r, left) + border + '▏' + bg + blank + border + '▕')
        out.append(at(top + box_h - 1, left) + border + '\U0001FB7C' + '▁' * inner + '\U0001FB7F')

        # заголовок
        out.append(at(top + 1, left + 2) + bg + rgb(c['accent']) + CSI + '1m' + self.p['title'] + CSI + '22m')

        # поле ввода
        field_w = inner - 2
        field_bg = rgb(mix(box_bg, c['fg'], 0.10), True)
        text = ''.join(self.text)
        before = ''.join(self.text[: self.cur])
        # если текст длиннее поля — показываем хвост вокруг курсора
        visible, offset = text, 0
        while wcswidth(before[offset:]) > field_w - 2:
            offset += 1
        visible = clip(text[offset:], field_w - 2)
        field_row = top + 3
        out.append(at(field_row, left + 2) + field_bg + fg + ' ' + visible + ' ' * (field_w - 1 - wcswidth(visible)))
        cursor_col = left + 3 + wcswidth(before[offset:])

        # кнопки
        btns = [('save', '↵ save', True), ('clear', '^c clear', False), ('cancel', 'esc cancel', False)]
        total = sum(wcswidth(b[1]) + 2 for b in btns) + 2 * (len(btns) - 1)
        col = left + 1 + max((inner - total) // 2, 0)
        btn_row = top + 5
        self.buttons = []
        for action, label, primary in btns:
            if primary:
                style = rgb(c['accent'], True) + rgb(c['accent_fg']) + CSI + '1m'
            else:
                style = rgb(c['muted_bg'], True) + rgb(c['muted_fg'])
            seg = f' {label} '
            out.append(at(btn_row, col) + style + seg + CSI + '22m')
            self.buttons.append((action, btn_row, col, col + wcswidth(seg) - 1))
            col += wcswidth(seg) + 2

        out.append(CSI + '0m' + at(field_row, cursor_col) + CSI + '?25h')
        self.w(''.join(out))

    # ---------- ввод ----------
    def act(self, action: str) -> None:
        if action == 'save':
            self.result = ''.join(self.text)
            self.done = True
        elif action == 'cancel':
            self.result = None
            self.done = True
        elif action == 'clear':
            self.text, self.cur = [], 0

    def handle(self, data: str) -> None:
        i = 0
        while i < len(data) and not self.done:
            ch = data[i]
            if ch == ESC:
                rest = data[i + 1:]
                if not rest:
                    self.act('cancel')
                    return
                if rest.startswith('[<'):  # SGR mouse: ESC [ < b ; x ; y M/m
                    end = next((k for k in range(2, len(rest)) if rest[k] in 'Mm'), -1)
                    if end == -1:
                        return
                    parts = rest[2:end].split(';')
                    if rest[end] == 'M' and len(parts) == 3 and parts[0] == '0':
                        x, y = int(parts[1]), int(parts[2])
                        for action, row, c0, c1 in self.buttons:
                            if y == row and c0 <= x <= c1:
                                self.act(action)
                    i += 1 + end + 1
                    continue
                if rest[:1] in '[O':
                    # SS3: ESC O X;  CSI: ESC [ параметры... конечный байт @..~
                    if rest[0] == 'O':
                        k = 1
                    else:
                        k = 1
                        while k < len(rest) and not ('@' <= rest[k] <= '~'):
                            k += 1
                    seq = rest[: k + 1]
                    if seq in ('[D', 'OD'):
                        self.cur = max(self.cur - 1, 0)
                    elif seq in ('[C', 'OC'):
                        self.cur = min(self.cur + 1, len(self.text))
                    elif seq in ('[H', 'OH', '[1~', '[7~'):
                        self.cur = 0
                    elif seq in ('[F', 'OF', '[4~', '[8~'):
                        self.cur = len(self.text)
                    elif seq == '[3~' and self.cur < len(self.text):
                        del self.text[self.cur]
                    i += 1 + k + 1
                    continue
                i += 2  # alt+<клавиша> — игнорируем
                continue
            if ch in '\r\n':
                self.act('save')
            elif ch == '\x03':
                self.act('clear')
            elif ch in '\x7f\x08':
                if self.cur > 0:
                    self.cur -= 1
                    del self.text[self.cur]
            elif ch == '\x15':  # ctrl+u
                del self.text[: self.cur]
                self.cur = 0
            elif ch == '\x17':  # ctrl+w — удалить слово
                k = self.cur
                while k > 0 and self.text[k - 1] == ' ':
                    k -= 1
                while k > 0 and self.text[k - 1] != ' ':
                    k -= 1
                del self.text[k: self.cur]
                self.cur = k
            elif ch == '\x01':
                self.cur = 0
            elif ch == '\x05':
                self.cur = len(self.text)
            elif ch >= ' ':
                self.text.insert(self.cur, ch)
                self.cur += 1
            i += 1

    def run(self) -> str | None:
        old = termios.tcgetattr(self.fd)
        tty.setraw(self.fd)
        signal.signal(signal.SIGWINCH, lambda *_: self.draw())
        self.w(CSI + '?1049h' + CSI + '?1000h' + CSI + '?1006h' + CSI + '6 q')
        try:
            self.draw()
            pending = b''
            while not self.done:
                r, _, _ = select.select([self.fd], [], [], None if not pending else 0.05)
                if r:
                    pending += os.read(self.fd, 4096)
                    # одиночный ESC — ждём чуть-чуть: вдруг это начало последовательности
                    if pending == b'\x1b':
                        r2, _, _ = select.select([self.fd], [], [], 0.05)
                        if r2:
                            pending += os.read(self.fd, 4096)
                try:
                    data = pending.decode('utf-8')
                except UnicodeDecodeError:
                    continue
                pending = b''
                self.handle(data)
                if not self.done:
                    self.draw()
        finally:
            self.w(CSI + '?1006l' + CSI + '?1000l' + CSI + '0 q' + CSI + '0m' + CSI + '?1049l')
            termios.tcsetattr(self.fd, termios.TCSADRAIN, old)
        return self.result


def main(args: list[str]) -> dict[str, str] | None:
    payload = json.loads(sys.stdin.read() or '{}')
    fd = os.open('/dev/tty', os.O_RDWR)
    try:
        name = Prompt(payload, fd).run()
    finally:
        os.close(fd)
    return None if name is None else {'name': name}


@result_handler()
def handle_result(args: list[str], answer: Any, target_window_id: int, boss: Any) -> None:
    pass  # результат обрабатывает custom_callback из tab_prompt.py
