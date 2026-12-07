#!/usr/bin/env python3
# Хук перед запуском Noctalia: виджеты рабочего стола, локскрина и обои в settings.toml привязаны к
# имени монитора (у меня DP-2). Если ни один из сохранённых мониторов не подключён (другой компьютер),
# всё переносится на текущий основной монитор. Координаты Noctalia сама пересчитает под его разрешение
# (по placement_width/placement_height). Если хоть один сохранённый монитор на месте — ничего не трогаем:
# Noctalia сама хранит раскладку для временно отключённых мониторов.
import json
import os
import re
import subprocess
import time

PATH = os.path.expanduser(os.environ.get("XDG_STATE_HOME", "~/.local/state")) + "/noctalia/settings.toml"

monitors = []
for _ in range(20):  # на старте Hyprland мониторы могут появиться не сразу
    try:
        monitors = json.loads(subprocess.run(["hyprctl", "-j", "monitors"], capture_output=True, text=True,
                                             timeout=2).stdout)
    except Exception:
        monitors = []
    if monitors:
        break
    time.sleep(0.1)

try:
    text = open(PATH).read()
except OSError:
    raise SystemExit(0)

connected = {m["name"] for m in monitors}
saved = set(re.findall(r'^\s*output = "([^"]+)"', text, re.M))
saved |= set(re.findall(r'^\s*\[wallpaper\.monitors\.([^\]]+)\]', text, re.M))
# Селекторы по описанию («Mi Monitor») сравнивать с именами разъёмов бессмысленно — их не трогаем
saved = {s for s in saved if re.fullmatch(r"[A-Za-z]+(-[A-Za-z]+)?-\d+", s)}
if not monitors or not saved or saved & connected:
    raise SystemExit(0)

primary = next((m["name"] for m in monitors if m.get("focused")), monitors[0]["name"])
for old in saved:
    q = re.escape(old)
    text = re.sub(rf'(output = )"{q}"', rf'\1"{primary}"', text)
    text = re.sub(rf'@{q}"', f'@{primary}"', text)
    text = re.sub(rf'(\[wallpaper\.monitors\.){q}\]', rf'\g<1>{primary}]', text)
open(PATH, "w").write(text)
print(f"noctalia-outputs: {', '.join(sorted(saved))} -> {primary}")
