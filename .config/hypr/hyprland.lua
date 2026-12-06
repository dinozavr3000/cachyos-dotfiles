-- Hyprland (Lua-конфиг). Порядок важен: окружение -> вывод/ввод -> внешний вид -> автозапуск -> правила -> бинды.
--
--   env.lua          переменные окружения (NVIDIA, курсор)
--   noctalia.lua     цвета рамок из палитры Noctalia (файл генерирует Noctalia, руками не править)
--   monitor.lua      монитор
--   input.lua        клавиатура, мышь
--   appearance.lua   отступы, рамки, скругление, блюр, раскладка scrolling
--   animations.lua   анимации: выбор пресета из anim_presets/
--   start.lua        автозапуск
--   rules.lua        правила слоёв, рабочих столов и окон
--   binds.lua        сочетания клавиш
--   vars.lua         общие переменные для binds.lua

require("env")
require("noctalia").apply_theme()

require("monitor")
require("input")

require("appearance")
require("animations")

require("start")
require("rules")
require("binds")
