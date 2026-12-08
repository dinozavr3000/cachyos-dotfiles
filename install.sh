#!/usr/bin/env bash
# Ставит пакеты и раскладывает конфиги из этого репозитория по системе (CachyOS / Arch).
# Всё, что будет перезаписано, сначала копируется в ~/.local/share/dotfiles-backups/<дата>/.
#
#   ./install.sh                 — пакеты + конфиги
#   ./install.sh --no-packages   — только конфиги
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

REPO_HOME="/home/alex"   # домашняя папка, под которой конфиги сохранены (autofetch пишет абсолютные пути)
BACKUP="$HOME/.local/share/dotfiles-backups/$(date +%Y%m%d-%H%M%S)"
INSTALL_PACKAGES=1
[[ "${1:-}" == "--no-packages" ]] && INSTALL_PACKAGES=0

PACKAGES=(
  # Окружение
  hyprland noctalia kitty
  # Shell
  zsh oh-my-zsh-git zsh-theme-powerlevel10k zsh-autosuggestions zsh-syntax-highlighting
  zsh-history-substring-search zsh-completions pkgfile fzf zoxide eza bat fd ripgrep yazi
  # Нужны конфигам и плагинам (часы, лента обоев, караоке, скриншоты, запись экрана)
  python python-cairo python-gobject pango imagemagick rsync curl systemd
  grim slurp satty hyprpicker wl-clipboard gpu-screen-recorder
  # Шрифты (интерфейс, терминал с иконками, караоке)
  noto-fonts ttf-jetbrains-mono-nerd inter-font
  # Приложения из биндов
  thunar firefox btop fastfetch vim topgrade-bin prismlauncher telegram-desktop throne
)

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }

if (( INSTALL_PACKAGES )); then
  step "Пакеты"
  if ! command -v paru >/dev/null; then
    sudo pacman -S --needed --noconfirm paru || {
      echo "paru не найден в репозиториях: поставь его из AUR и перезапусти скрипт"; exit 1; }
  fi
  # Курсор Bibata из репозитория CachyOS; если он уже стоит (например, bibata-cursor-theme-bin) — не трогаем
  [[ -d /usr/share/icons/Bibata-Modern-Classic ]] || PACKAGES+=(bibata-cursor-theme)
  paru -S --needed "${PACKAGES[@]}"
fi

# install_path <путь в репо> <куда в системе>: бэкапит существующее и копирует
install_path() {
  local src="$1" dst="$2"
  [[ -e "$src" ]] || { echo "  - $src (нет в репо)"; return; }
  if [[ -e "$dst" ]]; then
    mkdir -p "$BACKUP/$(dirname "${dst#"$HOME"/}")"
    cp -a "$dst" "$BACKUP/${dst#"$HOME"/}"
  fi
  mkdir -p "$(dirname "$dst")"
  if [[ -d "$src" ]]; then
    rsync -a "$src/" "$dst/"
  else
    cp "$src" "$dst"
  fi
  echo "  + $dst"
}

step "Конфиги (бэкап: $BACKUP)"
# Запущенная Noctalia подхватит новый settings.toml на лету и успеет дописать в него своё
# (например, стандартную форму входа для текущего монитора) — останавливаем её на время установки
NOCTALIA_WAS_RUNNING=0
if pgrep -x noctalia >/dev/null; then
  NOCTALIA_WAS_RUNNING=1
  pkill -x noctalia || true
  sleep 1
fi
install_path .config/hypr                       "$HOME/.config/hypr"
install_path .config/kitty                      "$HOME/.config/kitty"
install_path .config/fastfetch                  "$HOME/.config/fastfetch"
install_path .config/noctalia                   "$HOME/.config/noctalia"
install_path .config/btop/btop.conf             "$HOME/.config/btop/btop.conf"
install_path .config/gtk-3.0                    "$HOME/.config/gtk-3.0"
install_path .config/gtk-4.0                    "$HOME/.config/gtk-4.0"
install_path .config/xsettingsd                 "$HOME/.config/xsettingsd"
install_path .local/state/noctalia/settings.toml "$HOME/.local/state/noctalia/settings.toml"
install_path .icons/default                     "$HOME/.icons/default"
install_path .local/share/fonts                 "$HOME/.local/share/fonts"
install_path .zshrc                             "$HOME/.zshrc"
install_path .p10k.zsh                          "$HOME/.p10k.zsh"
install_path Wallpapers                         "$HOME/Pictures/Wallpapers"

# Пути в настройках Noctalia (обои, папка обоев) — под текущего пользователя
if [[ "$HOME" != "$REPO_HOME" ]]; then
  sed -i "s|$REPO_HOME/|$HOME/|g" "$HOME/.local/state/noctalia/settings.toml"
fi
chmod +x "$HOME/.config/hypr/scripts/"* "$HOME/.config/fastfetch/eyefetch.py" 2>/dev/null || true
# Мастер первого запуска Noctalia не нужен: кнопка «Начать» в нём перезаписывает палитру
touch "$HOME/.local/state/noctalia/.setup-complete"
# Виджеты, форма входа и обои привязаны к моему монитору (DP-2): переносим их на твой.
# Если ставишь не из Hyprland — перенос сделает start.lua при первом входе в сессию
rm -f "$HOME/.local/state/noctalia/.outputs-adapted"
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
  XDG_STATE_HOME="$HOME/.local/state" python3 "$HOME/.config/hypr/scripts/noctalia-outputs.py" || true
fi
if (( NOCTALIA_WAS_RUNNING )); then
  setsid -f noctalia >/dev/null 2>&1 || true
fi
# Статичный кадр глаза — логотип для обычного fastfetch (живой глаз: ff или Super+Ctrl+I)
python3 "$HOME/.config/fastfetch/eyefetch.py" --static >/dev/null 2>&1 || true

step "Шрифты, курсор и shell"
fc-cache -f >/dev/null
if [[ -d /usr/share/icons/Bibata-Modern-Classic || -d "$HOME/.local/share/icons/Bibata-Modern-Classic" ]]; then
  gsettings set org.gnome.desktop.interface cursor-theme Bibata-Modern-Classic 2>/dev/null || true
  gsettings set org.gnome.desktop.interface cursor-size 24 2>/dev/null || true
else
  echo "  ! курсор Bibata не установлен: paru -S bibata-cursor-theme (иначе будет курсор-капля Hyprland)"
fi
command -v pkgfile >/dev/null && sudo pkgfile -u >/dev/null 2>&1 || true
if [[ "$(getent passwd "$USER" | cut -d: -f7)" != "$(command -v zsh)" ]]; then
  chsh -s "$(command -v zsh)" || echo "  ! не удалось сменить shell: выполни chsh -s $(command -v zsh) сам"
fi

step "Готово"
echo "Перезайди в систему и выбери сессию Hyprland."
echo "Монитор и виджеты подстроятся сами: любой монитор запускается в родном разрешении"
echo "с максимальной частотой, виджеты Noctalia переносятся на него при первом запуске."
