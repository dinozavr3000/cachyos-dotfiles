#!/usr/bin/env bash
# Переключение пресета анимаций Hyprland: anim-preset.sh next | prev | <имя>
# Меняет строку PRESET в animations.lua (Hyprland перечитывает конфиг сам) и показывает уведомление.
set -euo pipefail
HYPR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
FILE="$HYPR/animations.lua"
PRESETS=(smooth balanced snappy glide spring legacy ricelin)

cur=$(sed -n 's/^local PRESET = "\(.*\)"/\1/p' "$FILE")
idx=0
for i in "${!PRESETS[@]}"; do [[ ${PRESETS[$i]} == "$cur" ]] && idx=$i; done
n=${#PRESETS[@]}

case "${1:-next}" in
  next) new=${PRESETS[$(( (idx + 1) % n ))]} ;;
  prev) new=${PRESETS[$(( (idx - 1 + n) % n ))]} ;;
  *)    new=$1; [[ -f "$HYPR/anim_presets/$new.lua" ]] || { echo "нет пресета: $new" >&2; exit 1; } ;;
esac

sed -i "s/^local PRESET = \".*\"/local PRESET = \"$new\"/" "$FILE"
notify-send -a Hyprland -t 2000 "Анимации: $new" 2>/dev/null || true
echo "$new"
