# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Path to your oh-my-zsh installation.
export ZSH="/usr/share/oh-my-zsh"

# Uncomment the following line if pasting URLs and other text is messed up.
DISABLE_MAGIC_FUNCTIONS="true"

# Не ставить заголовок окна "user@host:dir" — заголовок ставит kitty
# (текущая папка или запущенная команда).
DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
ENABLE_CORRECTION="true"

# Красные точки во время дополнения выключены — без лишнего шума на экране.
COMPLETION_WAITING_DOTS="false"

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
[[ -z "${plugins[*]}" ]] && plugins=(git fzf extract)

source $ZSH/oh-my-zsh.sh

# User configuration

# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

# Ignore commands that start with spaces and duplicates.

export HISTCONTROL=ignoreboth

# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

# Don't add certain commands to the history file.

export HISTORY_IGNORE="(\&|[bf]g|c|clear|history|exit|q|pwd|* --help)"

# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

# Use custom `less` colors for `man` pages.

export LESS_TERMCAP_md="$(tput bold 2> /dev/null; tput setaf 2 2> /dev/null)"
export LESS_TERMCAP_me="$(tput sgr0 2> /dev/null)"

# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

# Make new shells get the history lines from all previous
# shells instead of the default "last window closed" history.

export PROMPT_COMMAND="history -a; $PROMPT_COMMAND"

# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

# =====================================================================
#  Алиасы и функции
# =====================================================================

# --- Навигация -------------------------------------------------------
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias -- -='cd -'
mkcd() { mkdir -p -- "$1" && cd -- "$1"; }       # создать папку и зайти в неё

# zoxide: z <часть пути>, zi — выбор через fzf
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"

# --- Файлы и редактор ------------------------------------------------
alias v='vim'

# y — yazi; после выхода остаёшься в папке, где закрыл yazi
y() {
  local tmp="$(mktemp -t yazi-cwd.XXXXXX)" cwd
  yazi "$@" --cwd-file="$tmp"
  cwd="$(<"$tmp")"
  [[ -n "$cwd" && "$cwd" != "$PWD" ]] && builtin cd -- "$cwd"
  rm -f -- "$tmp"
}

# ls -> eza (если установлен)
if (( $+commands[eza] )); then
  alias ls='eza --icons=auto --group-directories-first'
  alias l='eza -lah --icons=auto --group-directories-first --git'
  alias ll='eza -lh --icons=auto --group-directories-first --git'
  alias la='eza -lAh --icons=auto --group-directories-first --git'
  alias lt='eza --tree --level=2 --icons=auto'
fi

# cat -> bat (если установлен)
if (( $+commands[bat] )); then
  alias cat='bat --paging=never --style=plain'
  alias bcat='bat'
fi

# --- Терминал --------------------------------------------------------
alias c='clear'
alias reload='exec zsh'                           # перезапустить zsh с новым .zshrc
alias zshrc='${EDITOR:-vim} ~/.zshrc'
alias kittyconf='${EDITOR:-vim} ~/.config/kitty/kitty.conf'

# Киттены kitty (работают только внутри kitty)
if [[ "$TERM" == "xterm-kitty" ]]; then
  alias icat='kitten icat'                        # картинка прямо в терминале
  alias kdiff='kitten diff'                       # side-by-side diff с подсветкой
  alias kssh='kitten ssh'                         # ssh с переносом terminfo kitty
  alias clip='kitten clipboard'                   # echo hi | clip
  alias clippaste='kitten clipboard --get-clipboard'
  alias kthemes='kitten themes'
  alias ktitle='kitten @ set-tab-title'           # ktitle "имя вкладки"
fi

# --- Пакеты (pacman / paru) ------------------------------------------
alias update='sudo pacman -Syu'                   # обновить систему
alias pacin='sudo pacman -S'                      # установить
alias pacsearch='pacman -Ss'                      # поиск в репозиториях
alias pacinfo='pacman -Qi'                        # инфо об установленном пакете
alias rmpkg='sudo pacman -Rsn'                    # удалить пакет с зависимостями
alias aur='paru'
alias orphans='pacman -Qtdq'                      # список осиротевших пакетов
alias cleanup='sudo pacman -Rsn $(pacman -Qtdq)'  # удалить осиротевшие пакеты
alias cleanch='sudo pacman -Scc'                  # очистить кэш пакетов
alias fixpacman='sudo rm /var/lib/pacman/db.lck'  # снять зависшую блокировку pacman
alias rip="expac --timefmt='%Y-%m-%d %T' '%l\t%n %v' | sort | tail -200 | nl"  # недавно установленные

# --- Сборка ----------------------------------------------------------
alias make="make -j$(nproc)"
alias ninja="ninja -j$(nproc)"
alias n='ninja'

# --- Система ---------------------------------------------------------
alias jctl='journalctl -p 3 -xb'                  # ошибки с текущей загрузки
alias ports='ss -tulpn'                           # открытые порты
alias myip='curl -s ifconfig.me; echo'            # внешний IP
alias tb='nc termbin.com 9999'                    # cmd | tb -> ссылка на вывод
#alias open='xdg-open'

# --- Для пришедших с Debian/Ubuntu -----------------------------------
alias apt='man pacman'
alias apt-get='man pacman'
alias please='sudo'

source /usr/share/zsh-theme-powerlevel10k/powerlevel10k.zsh-theme

# Fish-like syntax highlighting and autosuggestions
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# =====================================================================
#  Подсказки: продолжение команды тусклым текстом, Tab — дописать
# =====================================================================
# Сначала ищем в истории, если там нет — берём первый вариант дополнения
# (папки и файлы для cd/vim/..., имена команд, опции).
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#94a1b5'      # светло-серый: color8 (#5a6577) сливался с полупрозрачным фоном
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=200               # на длинных вставках не думать
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh

# Tab: есть подсказка — дописать её и сразу показать следующую
# (cd Doc<Tab> -> cd Documents/ + подсказка вложенной папки);
# подсказки нет — обычное дополнение, но без списков и меню.
_tab_accept_or_complete() {
  if [[ -n $POSTDISPLAY ]]; then
    zle autosuggest-accept
    zle autosuggest-fetch
  else
    zle expand-or-complete
  fi
}
zle -N _tab_accept_or_complete
ZSH_AUTOSUGGEST_IGNORE_WIDGETS+=(_tab_accept_or_complete)
bindkey -M emacs '^I' _tab_accept_or_complete
bindkey -M viins '^I' _tab_accept_or_complete

# Никаких всплывающих списков и меню выбора под строкой ввода
unsetopt auto_list auto_menu list_beep
zstyle -d ':completion:*:*:*:*:*' menu

# Use history substring search
source /usr/share/zsh/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh

# pkgfile "command not found" handler
source /usr/share/doc/pkgfile/command-not-found.zsh

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

export FZF_BASE=/usr/share/fzf
# eyefetch: fastfetch с живым ASCII-глазом слева (следит за курсором, моргает).
# Анимация идёт 30 с или до нажатия любой клавиши; обычный fastfetch показывает последний кадр.
eyefetch() { python3 ~/.config/fastfetch/eyefetch.py --info <(fastfetch --logo none --pipe false) "$@" }
alias ff='eyefetch'
