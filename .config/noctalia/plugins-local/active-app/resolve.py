#!/usr/bin/env python3
# resolve.py <класс окна> — печатает Name= из подходящего .desktop-файла (или ничего).
# Совпадение: имя файла, его последний сегмент (org.telegram.desktop -> desktop не считается,
# поэтому сначала полное имя) или StartupWMClass, без учёта регистра.
import glob
import os
import sys

DIRS = [
    "~/.local/share/applications",
    "~/.local/share/flatpak/exports/share/applications",
    "/var/lib/flatpak/exports/share/applications",
    "/usr/local/share/applications",
    "/usr/share/applications",
]


def entry(path):
    name = wm = None
    section = None
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            for line in f:
                line = line.rstrip("\n")
                if line.startswith("["):
                    section = line
                elif section == "[Desktop Entry]":
                    if line.startswith("Name=") and name is None:
                        name = line[5:]
                    elif line.startswith("StartupWMClass="):
                        wm = line[15:]
    except OSError:
        pass
    return name, wm


def main():
    cls = sys.argv[1].lower()
    seg = cls.rsplit(".", 1)[-1]
    by_id, by_seg, by_wm = {}, {}, {}
    for d in DIRS:
        for path in sorted(glob.glob(os.path.expanduser(d) + "/*.desktop")):
            name, wm = entry(path)
            if not name:
                continue
            ident = os.path.basename(path)[:-8].lower()
            by_id.setdefault(ident, name)
            by_seg.setdefault(ident.rsplit(".", 1)[-1], name)
            if wm:
                by_wm.setdefault(wm.lower(), name)
    name = by_wm.get(cls) or by_id.get(cls) or by_seg.get(seg) or by_wm.get(seg)
    if name:
        print(name)


main()
