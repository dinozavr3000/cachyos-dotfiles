# cachyos-dotfiles

Hyprland + Noctalia + kitty + zsh (powerlevel10k) на CachyOS.

## Установка

```sh
git clone https://github.com/dinozavr3000/cachyos-dotfiles.git
cd cachyos-dotfiles
./install.sh            # пакеты + конфиги
./install.sh --no-packages   # только конфиги
```

Существующие конфиги перед заменой копируются в `~/.local/share/dotfiles-backups/<дата>/`.
После установки перезайди в сессию Hyprland.

Под свою машину поправь:
- `~/.config/hypr/monitor.lua` — монитор (сейчас `2560x1440@165`);
- `~/.config/hypr/env.lua` — переменные NVIDIA (на AMD/Intel их нужно удалить);
- виджеты Noctalia привязаны к монитору `DP-2`: если имя другое, расставь их заново (`noctalia msg desktop-widgets-edit`).

## Что внутри

| Путь | Что |
|---|---|
| `.config/hypr` | Hyprland (Lua): бинды, анимации с пресетами (`scripts/anim-preset.sh`), правила |
| `.config/noctalia` | палитра `pastel` и свои плагины: часы, караоке, лента обоев |
| `.local/state/noctalia/settings.toml` | настройки Noctalia: бар, виджеты, локскрин |
| `.config/kitty`, `.zshrc`, `.p10k.zsh` | терминал и shell |
| `Wallpapers` | обои → `~/Pictures/Wallpapers` |
| `packages/prism-shell` | PKGBUILD + патчи Prism Shell (не используется, `makepkg -si`) |

## Основные бинды

| Клавиши | Действие |
|---|---|
| `Super+Enter` | kitty |
| `Alt+Space` | лаунчер |
| `Super+H/J/K/L` | фокус по ленте окон |
| `Super+1…0` | рабочие столы |
| `Super+V` | буфер обмена |
| `Super+S` | скриншот области |
| `Super+Shift+S` | запись экрана |
| `Super+Shift+W` | выбор обоев |
| `Super+B` | блокировка |
| `Super+Ctrl+U` | обновить всё (topgrade) |

Все бинды — в `.config/hypr/binds.lua`.

## Обновление репозитория

`./autofetch.sh` копирует актуальные конфиги из системы в репозиторий.
