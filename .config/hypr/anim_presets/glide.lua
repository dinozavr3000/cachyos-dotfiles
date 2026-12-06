-- glide — длинное мягкое скольжение (~0.7 с), с плавным разгоном и торможением.
-- Новые окна выезжают сбоку, столы сменяются сдвигом с лёгким растворением краёв.
hl.curve("inOutSine", { type = "bezier", points = { {0.37, 0}, {0.63, 1} } })
hl.curve("outSine",   { type = "bezier", points = { {0.61, 1}, {0.88, 1} } })
hl.curve("outCubic",  { type = "bezier", points = { {0.33, 1}, {0.68, 1} } })

hl.animation({ leaf = "global",            enabled = true, speed = 6,   bezier = "inOutSine" })
hl.animation({ leaf = "windows",           enabled = true, speed = 6,   bezier = "inOutSine", style = "slide" })
hl.animation({ leaf = "windowsIn",         enabled = true, speed = 5,   bezier = "outSine",   style = "slide" })
hl.animation({ leaf = "windowsOut",        enabled = true, speed = 3,   bezier = "outCubic",  style = "popin 90%" })
hl.animation({ leaf = "windowsMove",       enabled = true, speed = 7,   bezier = "inOutSine", style = "slide" })
hl.animation({ leaf = "fade",              enabled = true, speed = 4,   bezier = "outCubic" })
hl.animation({ leaf = "fadeIn",            enabled = true, speed = 2.5, bezier = "outCubic" })
hl.animation({ leaf = "fadeOut",           enabled = true, speed = 2.5, bezier = "outCubic" })
hl.animation({ leaf = "border",            enabled = true, speed = 4,   bezier = "outCubic" })
hl.animation({ leaf = "workspaces",        enabled = true, speed = 7,   bezier = "inOutSine", style = "slidefade 15%" })
hl.animation({ leaf = "specialWorkspace",  enabled = true, speed = 5,   bezier = "inOutSine", style = "slidevert" })
