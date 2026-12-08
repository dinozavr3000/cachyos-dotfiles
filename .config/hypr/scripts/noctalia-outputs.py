#!/usr/bin/env python3
# Хук перед запуском Noctalia: виджеты рабочего стола, локскрина и обои в settings.toml привязаны к
# имени монитора (у меня DP-2). На другом компьютере такого монитора нет, и виджеты не видны.
# Всё, что привязано к неподключённым мониторам, переносится на текущий основной монитор; координаты
# Noctalia сама пересчитает под его разрешение (по placement_width/placement_height).
#
# Срабатывает один раз на компьютере: после первого запуска ставится отметка .outputs-adapted, чтобы
# потом не переносить виджеты с временно отключённого второго монитора. install.sh эту отметку удаляет.
#
#   noctalia-outputs.py          — обычный запуск (из start.lua)
#   noctalia-outputs.py --force  — перенести, даже если отметка уже стоит
import json
import os
import re
import subprocess
import sys
import time

STATE = os.path.expanduser(os.environ.get("XDG_STATE_HOME", "~/.local/state")) + "/noctalia"
PATH = STATE + "/settings.toml"
MARKER = STATE + "/.outputs-adapted"
CONNECTOR = re.compile(r"[A-Za-z]+(-[A-Za-z]+)?-\d+")


def log(msg):
    print(f"noctalia-outputs: {msg}", file=sys.stderr)


def monitors():
    for _ in range(100):  # на старте Hyprland мониторы могут появиться не сразу (до 10 с)
        try:
            mons = json.loads(subprocess.run(["hyprctl", "-j", "monitors"], capture_output=True, text=True,
                                             timeout=2).stdout)
            if mons:
                return mons
        except Exception:
            pass
        time.sleep(0.1)
    return []


def split_sections(text):
    """[(заголовок или None, [строки])] — секция = заголовок [..] и строки до следующего заголовка."""
    sections, cur = [], (None, [])
    for line in text.splitlines(keepends=True):
        m = re.match(r"\s*\[\[?([^\]]+)\]\]?\s*$", line)
        if m:
            sections.append(cur)
            cur = (m.group(1).strip(), [])
        cur[1].append(line)
    sections.append(cur)
    return sections


def rename(header, old, new):
    q = re.escape(old)
    header = re.sub(rf'@{q}"', f'@{new}"', header)                        # lockscreen-login-box@DP-2
    header = re.sub(rf"(^|\.){q}(\.|$)", rf"\g<1>{new}\g<2>", header)     # wallpaper.monitors.DP-2
    return header


def main():
    force = "--force" in sys.argv
    if os.path.exists(MARKER) and not force:
        return
    try:
        text = open(PATH).read()
    except OSError:
        return
    mons = monitors()
    if not mons:
        log("hyprctl не вернул мониторы — пропускаю")
        return

    connected = {m["name"] for m in mons}
    saved = set(re.findall(r'^\s*output = "([^"]+)"', text, re.M))
    saved |= set(re.findall(r'^\s*\[wallpaper\.monitors\.([^\]]+)\]', text, re.M))
    saved |= set(re.findall(r'lockscreen-login-box@([^"]+)"', text))
    # Селекторы по описанию («Mi Monitor») — не имена разъёмов, их не трогаем
    missing = {s for s in saved if CONNECTOR.fullmatch(s)} - connected
    primary = next((m["name"] for m in mons if m.get("focused")), mons[0]["name"])

    if missing:
        sections = split_sections(text)
        headers = [h for h, _ in sections if h]
        # Секции, которые после переименования совпадут с уже существующими (Noctalia могла сама создать
        # стандартную форму входа или обои для нового монитора) — существующие убираем, мои настройки важнее
        drop = set()
        for h in headers:
            new = h
            for old in missing:
                new = rename(new, old, primary)
            if new != h:
                drop |= {x for x in headers if x == new or x.startswith(new + ".")}
        out = []
        for h, lines in sections:
            if h in drop:
                continue
            body = "".join(lines)
            for old in missing:
                q = re.escape(old)
                body = re.sub(rf'(output = )"{q}"', rf'\1"{primary}"', body)
                body = re.sub(rf'@{q}"', f'@{primary}"', body)
                body = re.sub(rf"(\[wallpaper\.monitors\.){q}(\.|\])", rf"\g<1>{primary}\g<2>", body)
            out.append(body)
        text = "".join(out)

        # В widget_order после переименования могли появиться дубли
        def dedup(m):
            items = re.findall(r'"[^"]*"', m.group(2))
            return m.group(1) + "[ " + ", ".join(dict.fromkeys(items)) + " ]"
        text = re.sub(r"^(\s*widget_order = )\[([^\]]*)\]", dedup, text, flags=re.M)
        open(PATH, "w").write(text)
        log(f"{', '.join(sorted(missing))} -> {primary}")

    open(MARKER, "w").close()


main()
