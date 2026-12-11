-- Сочетания клавиш. Направления везде на hjkl: h — влево, j — вниз, k — вверх, l — вправо.
local v = require("vars")

-- 1. Базовые программы ---------------------------------------------------------------------------
hl.bind("SUPER + RETURN",           hl.dsp.exec_cmd(v.terminal))                -- Kitty
hl.bind("SUPER + CONTROL + RETURN", hl.dsp.exec_cmd(v.fileManager))             -- Thunar
hl.bind("SUPER + Z",                hl.dsp.exec_cmd("firefox"))                 -- Firefox
hl.bind("SUPER + P",                hl.dsp.exec_cmd(v.terminal .. " -e btop"))  -- btop
hl.bind("SUPER + W",                hl.dsp.exec_cmd("whisp"))                   -- Whisp

-- 2. Оболочка Noctalia (noctalia msg ...) --------------------------------------------------------
hl.bind("SUPER + F1",                  hl.dsp.exec_cmd("pgrep -x noctalia >/dev/null && killall noctalia || noctalia"))  -- Перезапуск / выключение Noctalia
hl.bind("ALT + SPACE",                 hl.dsp.exec_cmd(v.ipc .. "panel-toggle launcher"))                              -- Лаунчер (только приложения)
hl.bind("SUPER + S",                   hl.dsp.exec_cmd(v.ipc .. "screenshot-region"))                                  -- Скриншот области -> буфер обмена
hl.bind("Print",                       hl.dsp.exec_cmd(v.ipc .. "screenshot-region"))                                  -- Скриншот области -> буфер обмена
hl.bind("SUPER + SHIFT + S",           hl.dsp.exec_cmd(v.ipc .. "plugin noctalia/screen_recorder:service all toggle")) -- Запись экрана: старт / стоп
hl.bind("SUPER + V",                   hl.dsp.exec_cmd(v.ipc .. "panel-toggle clipboard"))                             -- Буфер обмена
hl.bind("SUPER + SHIFT + V",           hl.dsp.exec_cmd(v.ipc .. "clipboard-clear"))                                    -- Очистить буфер обмена
hl.bind("SUPER + E",                   hl.dsp.exec_cmd(v.ipc .. "panel-toggle control-center notifications"))          -- Уведомления
hl.bind("SUPER + SHIFT + E",           hl.dsp.exec_cmd(v.ipc .. "notification-clear-history"))                         -- Очистить уведомления
hl.bind("SUPER + B",                   hl.dsp.exec_cmd(v.ipc .. "session lock"))                                       -- Экран блокировки
hl.bind("SUPER + SHIFT + W",           hl.dsp.exec_cmd(v.ipc .. "panel-toggle alex/wallpaper-strip:strip"))            -- Обои: лента в стиле Prism (← → / h l, Enter)
hl.bind("SUPER + SHIFT + Q",           hl.dsp.exec_cmd(v.ipc .. "panel-toggle control-center"))                        -- Меню шелла (Control Centre)
hl.bind("SUPER + CONTROL + Control_L", hl.dsp.exec_cmd(v.ipc .. "settings-toggle"), { release = true })                -- Настройки шелла
hl.bind("SUPER + ALT + Alt_L",         hl.dsp.exec_cmd(v.ipc .. "panel-toggle session"), { release = true })           -- Power Menu
hl.bind("ALT + TAB",                   hl.dsp.exec_cmd(v.ipc .. "window-switcher"))                                    -- Переключатель окон
hl.bind("SUPER + F11",                 hl.dsp.exec_cmd(v.scripts .. "gamemode.sh"))                                    -- Игровой режим: без бара, окно на весь экран

-- Громкость и медиа (с OSD); работают с зажатой клавишей и на экране блокировки
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(v.ipc .. "volume-up"),      { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(v.ipc .. "volume-down"),    { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd(v.ipc .. "volume-mute"),    { locked = true })
hl.bind("XF86AudioPlay",        hl.dsp.exec_cmd(v.ipc .. "media toggle"),   { locked = true })
hl.bind("XF86AudioNext",        hl.dsp.exec_cmd(v.ipc .. "media next"),     { locked = true })
hl.bind("XF86AudioPrev",        hl.dsp.exec_cmd(v.ipc .. "media previous"), { locked = true })

-- 3. Лента окон (раскладка scrolling) ------------------------------------------------------------
hl.bind("SUPER + H",            hl.dsp.layout("focus l"))                 -- Фокус на колонку слева
hl.bind("SUPER + L",            hl.dsp.layout("focus r"))                 -- Фокус на колонку справа
hl.bind("SUPER + K",            hl.dsp.layout("focus u"))                 -- Фокус на окно выше в колонке
hl.bind("SUPER + J",            hl.dsp.layout("focus d"))                 -- Фокус на окно ниже в колонке
hl.bind("SUPER + SHIFT + H",    hl.dsp.layout("swapcol l"))               -- Поменять колонку с левой
hl.bind("SUPER + SHIFT + L",    hl.dsp.layout("swapcol r"))               -- Поменять колонку с правой
hl.bind("SUPER + SHIFT + K",    hl.dsp.window.move({ direction = "u" }))  -- Окно вверх в колонке
hl.bind("SUPER + SHIFT + J",    hl.dsp.window.move({ direction = "d" }))  -- Окно вниз в колонке
hl.bind("SUPER + R",            hl.dsp.layout("colresize +0.1"))          -- Колонка шире
hl.bind("SUPER + SHIFT + R",    hl.dsp.layout("colresize -0.1"))          -- Колонка уже
hl.bind("SUPER + bracketleft",  hl.dsp.layout("consume"))                 -- Забрать окно из колонки справа в текущую
hl.bind("SUPER + bracketright", hl.dsp.layout("expel"))                   -- Вынести окно из колонки в отдельную справа
hl.bind("SUPER + C",            hl.dsp.layout("center"))                  -- Отцентрировать текущую колонку
hl.bind("SUPER + backslash",    hl.dsp.layout("colresize 0.5"))           -- Колонка ровно на пол-экрана
hl.bind("SUPER + mouse_down",   hl.dsp.layout("move +500"))               -- Прокрутить ленту колёсиком
hl.bind("SUPER + mouse_up",     hl.dsp.layout("move -500"))               -- Прокрутить ленту колёсиком
hl.bind("SUPER + TAB",          hl.dsp.window.cycle_next(), { repeating = true }) -- Следующее окно

-- 4. Окна ----------------------------------------------------------------------------------------
hl.bind("SUPER + Q",           hl.dsp.window.close())                                                -- Закрыть
hl.bind("SUPER + F",           hl.dsp.window.fullscreen({ action = "toggle", mode = "maximized" }))  -- Развернуть
hl.bind("SUPER + SHIFT + F",   hl.dsp.window.fullscreen({ action = "toggle", mode = "fullscreen" })) -- Полноэкранный режим
hl.bind("SUPER + CONTROL + F", hl.dsp.window.float({ action = "toggle" }))                           -- Плавающий режим
hl.bind("SUPER + mouse:272",   hl.dsp.window.drag(), { mouse = true })                               -- Перетащить мышью
hl.bind("SUPER + mouse:273",   hl.dsp.window.resize(), { mouse = true })                             -- Изменить размер мышью

-- 5. Рабочие столы -------------------------------------------------------------------------------
for i = 1, 10 do
    local key = i % 10
    hl.bind("SUPER + " .. key,         hl.dsp.focus({ workspace = i }), { submap_universal = true })        -- Стол i
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), { submap_universal = true })  -- Окно на стол i
end

hl.bind("SUPER + CONTROL + SHIFT + H", hl.dsp.window.move({ workspace = "-1" }), { submap_universal = true })            -- Окно на предыдущий стол
hl.bind("SUPER + CONTROL + SHIFT + L", hl.dsp.window.move({ workspace = "+1" }), { submap_universal = true })            -- Окно на следующий стол
hl.bind("SUPER + CONTROL + H",         hl.dsp.focus({ workspace = "-1" }), { submap_universal = true })                 -- Предыдущий стол
hl.bind("SUPER + CONTROL + L",         hl.dsp.focus({ workspace = "+1" }), { submap_universal = true })                 -- Следующий стол
hl.bind("SUPER + escape",              hl.dsp.focus({ workspace = "previous" }), { submap_universal = true })           -- Вернуться на прошлый стол

-- 6. Приложения ----------------------------------------------------------------------------------
hl.bind("SUPER + T",           hl.dsp.exec_cmd("Telegram"))         -- Telegram
hl.bind("SUPER + G",           hl.dsp.exec_cmd("prismlauncher"))    -- Prism Launcher
hl.bind("SUPER + N",           hl.dsp.exec_cmd("throne"))           -- Throne
hl.bind("SUPER + SHIFT + N",   hl.dsp.exec_cmd("killall Throne"))   -- Закрыть Throne

-- 7. Скрипты и утилиты ---------------------------------------------------------------------------
hl.bind("SUPER + CONTROL + U", hl.dsp.exec_cmd(v.terminal .. " --hold topgrade"))                         -- Обновить всё: pacman/AUR, cargo, npm, oh-my-zsh… (topgrade)
hl.bind("SUPER + CONTROL + C", hl.dsp.exec_cmd(v.terminal .. " --hold zsh -c 'cd " .. v.hypr .. "; vim ./'")) -- Конфиг Hyprland
hl.bind("SUPER + CONTROL + I", hl.dsp.exec_cmd(v.terminal .. " --hold zsh -c 'python3 ~/.config/fastfetch/eyefetch.py --info <(fastfetch --logo none --pipe false)'"))  -- Fastfetch с живым глазом (любая клавиша — остановить)
hl.bind("SUPER + Print",       hl.dsp.exec_cmd("grim -g \"$(slurp -d -b 000000b0 -c 76946a -B 1f1f28)\" - | satty --filename - --fullscreen --output-filename ~/Pictures/Screenshots/satty-$(date '+%Y%m%d-%H%M%S').png")) -- Скриншот с разметкой (satty)
hl.bind("SUPER + SHIFT + P",   hl.dsp.exec_cmd("hyprpicker -a"))                                              -- Пипетка: HEX цвета под курсором -> буфер обмена
