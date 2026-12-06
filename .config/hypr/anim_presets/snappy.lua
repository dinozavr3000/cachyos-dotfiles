-- snappy — быстро и чётко, но не рывком: всё укладывается в ~0.3 с.
-- Новые окна появляются почти без проявления, столы сдвигаются коротким движением.
hl.curve("outExpo",  { type = "bezier", points = { {0.16, 1}, {0.3, 1} } })
hl.curve("outCubic", { type = "bezier", points = { {0.33, 1}, {0.68, 1} } })

hl.animation({ leaf = "global",            enabled = true, speed = 3,   bezier = "outExpo" })
hl.animation({ leaf = "windows",           enabled = true, speed = 3,   bezier = "outExpo", style = "slide" })
hl.animation({ leaf = "windowsIn",         enabled = true, speed = 2.5, bezier = "outExpo", style = "popin 90%" })
hl.animation({ leaf = "windowsOut",        enabled = true, speed = 1.8, bezier = "outCubic", style = "popin 90%" })
hl.animation({ leaf = "windowsMove",       enabled = true, speed = 3.5, bezier = "outExpo", style = "slide" })
hl.animation({ leaf = "fade",              enabled = true, speed = 2,   bezier = "outCubic" })
hl.animation({ leaf = "fadeIn",            enabled = true, speed = 1.2, bezier = "outCubic" })
hl.animation({ leaf = "fadeOut",           enabled = true, speed = 1.5, bezier = "outCubic" })
hl.animation({ leaf = "border",            enabled = true, speed = 2,   bezier = "outCubic" })
hl.animation({ leaf = "workspaces",        enabled = true, speed = 3.5, bezier = "outExpo", style = "slide" })
hl.animation({ leaf = "specialWorkspace",  enabled = true, speed = 3,   bezier = "outExpo", style = "slidevert" })
