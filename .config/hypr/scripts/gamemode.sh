#!/usr/bin/env bash
# Игровой режим (Super+F11), повторное нажатие — выход.
#   вкл:  бар Noctalia скрыт, активное окно в настоящем fullscreen (100% экрана, без скруглений,
#         отступов и рамки), «Не беспокоить» для уведомлений, профиль питания performance
#   выкл: всё обратно (профиль питания — тот, что был до включения)
STATE="${XDG_RUNTIME_DIR:-/tmp}/hypr-gamemode"

# 0 — обычное окно, 1 — развёрнуто, 2 — fullscreen
fullscreen_state() { hyprctl activewindow -j | jq -r '.fullscreen // 0'; }
toggle_fullscreen() { hyprctl dispatch 'hl.dsp.window.fullscreen({ action = "toggle", mode = "fullscreen" })' >/dev/null; }

if [[ -f $STATE ]]; then
  profile=$(<"$STATE")
  rm -f "$STATE"
  [[ $(fullscreen_state) == 2 ]] && toggle_fullscreen
  noctalia msg bar-show >/dev/null 2>&1
  noctalia msg notification-dnd-set off >/dev/null 2>&1
  [[ -n $profile ]] && noctalia msg power-set "$profile" >/dev/null 2>&1
else
  # Запоминаем текущий профиль питания, чтобы вернуть его при выходе
  powerprofilesctl get 2>/dev/null > "$STATE" || : > "$STATE"
  noctalia msg bar-hide >/dev/null 2>&1
  [[ $(fullscreen_state) != 2 ]] && toggle_fullscreen
  noctalia msg notification-dnd-set on >/dev/null 2>&1
  noctalia msg power-set performance >/dev/null 2>&1
fi
