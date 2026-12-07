#!/usr/bin/env bash
# Копирует актуальные конфиги из системы в этот репозиторий.
# Можно запускать из любой папки: работает относительно расположения скрипта.
# Если какого-то конфига ещё нет в системе — он просто пропускается.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}"

# sync_dir <откуда> <куда> [rsync-опции...] — зеркалирует папку без мусора
sync_dir() {
  local src="$1" dst="$2"; shift 2
  if [[ -d "$src" ]]; then
    mkdir -p "$dst"
    rsync -a --delete --exclude '*.bak' --exclude '__pycache__/' "$@" "$src/" "$dst/"
    echo "  + $src"
  else
    echo "  - $src (нет, пропущено)"
  fi
}

# sync_file <откуда> <куда>
sync_file() {
  local src="$1" dst="$2"
  if [[ -f "$src" ]]; then
    mkdir -p "$(dirname "$dst")"
    cp "$src" "$dst"
    echo "  + $src"
  else
    echo "  - $src (нет, пропущено)"
  fi
}

echo "autofetch:"

# Шаг 1 — Kitty (конфиг, темы, киттены) + Zsh
sync_dir  "$CONFIG_DIR/kitty"   .config/kitty
sync_file "$HOME/.zshrc"        .zshrc
sync_file "$HOME/.p10k.zsh"     .p10k.zsh
sync_dir  "$CONFIG_DIR/fastfetch" .config/fastfetch   # fastfetch + eyefetch (живой глаз)

# Шаг 2 — оболочка Noctalia: настройки (бар, лаунчер, виджеты, локскрин, ...) и палитра pastel.
# Темы для kitty, GTK, btop, cava, KDE/Qt и Hyprland Noctalia генерирует сама из этой палитры.
sync_file "$STATE_DIR/noctalia/settings.toml"  .local/state/noctalia/settings.toml
sync_dir  "$CONFIG_DIR/noctalia"               .config/noctalia
sync_file "$CONFIG_DIR/gtk-3.0/gtk.css"        .config/gtk-3.0/gtk.css
sync_file "$CONFIG_DIR/gtk-4.0/gtk.css"        .config/gtk-4.0/gtk.css
sync_file "$CONFIG_DIR/btop/btop.conf"         .config/btop/btop.conf

# Курсор Bibata для X11/XWayland-приложений (Spotify и т.п.): без этого они берут тему «default» = Adwaita
sync_file "$HOME/.icons/default/index.theme"   .icons/default/index.theme
sync_file "$CONFIG_DIR/gtk-3.0/settings.ini"   .config/gtk-3.0/settings.ini
sync_file "$CONFIG_DIR/gtk-4.0/settings.ini"   .config/gtk-4.0/settings.ini
sync_file "$CONFIG_DIR/xsettingsd/xsettingsd.conf" .config/xsettingsd/xsettingsd.conf

# Prism (пробовал на шаге 2, сейчас выключен): его конфиг и пакет с патчами (packages/prism-shell,
# собирается через makepkg -si) остаются в репозитории на случай возврата.
sync_dir  "$CONFIG_DIR/prism"   .config/prism

# Шаг 3 — Hyprland
sync_dir  "$CONFIG_DIR/hypr"    .config/hypr

# Обои
sync_dir  "$HOME/Pictures/Wallpapers" Wallpapers

echo "готово"
