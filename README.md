# cachyos-dotfiles

Hyprland + Noctalia + kitty + zsh (powerlevel10k) on CachyOS.

## Install

```sh
git clone https://github.com/dinozavr3000/cachyos-dotfiles.git
cd cachyos-dotfiles
./install.sh                 # packages + configs
./install.sh --no-packages   # configs only
```

Existing configs are backed up to `~/.local/share/dotfiles-backups/<date>/` before being replaced.
Log out and pick the Hyprland session afterwards.

What adapts automatically:
- **Monitor** — any monitor runs at its native resolution with the highest refresh rate (`.config/hypr/monitor.lua`).
- **Widgets** — on first start, desktop/lockscreen widgets and the wallpaper are moved to your monitor
  (`.config/hypr/scripts/noctalia-outputs.py`); Noctalia rescales their positions to your resolution.
- **Paths** — `/home/alex` in Noctalia settings is replaced with your `$HOME`.

What you may want to change by hand:
- `.config/hypr/env.lua` — NVIDIA variables (remove them on AMD/Intel).

## Contents

| Path | What |
|---|---|
| `.config/hypr` | Hyprland (Lua): binds, animation presets (`scripts/anim-preset.sh`), rules |
| `.config/noctalia` | `pastel` palette, bar icons and custom plugins: stacked clock, karaoke lyrics, wallpaper strip, focused app name |
| `.local/state/noctalia/settings.toml` | Noctalia settings: bar, widgets, lockscreen |
| `.config/fastfetch` | boxed fastfetch + `eyefetch`: a live ASCII eye next to it (port of [asciieye](https://github.com/excepterr/asciieye), MIT) |
| `.config/kitty`, `.zshrc`, `.p10k.zsh` | terminal and shell |
| `Wallpapers` | wallpapers → `~/Pictures/Wallpapers` |
| `packages/prism-shell` | PKGBUILD + patches for Prism Shell (unused, `makepkg -si`) |

## Main binds

| Keys | Action |
|---|---|
| `Super+Enter` | kitty |
| `Alt+Space` | launcher |
| `Super+H/J/K/L` | move focus along the window strip |
| `Super+1…0` | workspaces |
| `Super+V` | clipboard history |
| `Super+S` | region screenshot |
| `Super+Shift+S` | screen recording |
| `Super+Shift+W` | wallpaper picker |
| `Super+B` | lock |
| `Super+Ctrl+I` | fastfetch with the live eye (`ff` in the shell) |
| `Super+Ctrl+U` | update everything (topgrade) |

All binds live in `.config/hypr/binds.lua`.

## Updating the repo

`./autofetch.sh` copies the current configs from the system into the repo.
