-- Анимации. Пресет выбирается одной строкой ниже (или скриптом: scripts/anim-preset.sh next|prev|<имя>);
-- Hyprland подхватывает изменение сразу после сохранения файла.
--
--   smooth  — спокойно и плавно, без перелётов, лента ~0.5 с
--   balanced — середина между smooth и snappy, ~0.4 с
--   snappy  — быстро и чётко, ~0.3 с
--   glide   — длинное мягкое скольжение, ~0.7 с
--   spring  — пружины без отскока, «физичное» движение
--   legacy  — как было до шага 3 (для сравнения)
--   ricelin — пресет из исходного конфига
local PRESET = "balanced"

hl.config({ animations = { enabled = true } })
require("anim_presets." .. PRESET)

-- Слои (бар, панели, лаунчер Noctalia) — всегда как было: их анимации нравятся, пресеты их не трогают.
hl.animation({ leaf = "layers",     enabled = true, speed = 8,  bezier = "default" })
hl.animation({ leaf = "fadeLayers", enabled = true, speed = 10, bezier = "default" })
