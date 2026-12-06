-- smooth — спокойно и плавно, без перелётов. Лента прокручивается ~0.5 с, новые окна
-- чуть «вырастают» (popin 95%) с коротким проявлением, столы просто сдвигаются.
hl.curve("outQuint", { type = "bezier", points = { {0.22, 1}, {0.36, 1} } })
hl.curve("outCubic", { type = "bezier", points = { {0.33, 1}, {0.68, 1} } })

hl.animation({ leaf = "global",            enabled = true, speed = 4,   bezier = "outQuint" })
hl.animation({ leaf = "windows",           enabled = true, speed = 4.5, bezier = "outQuint", style = "slide" })
hl.animation({ leaf = "windowsIn",         enabled = true, speed = 4,   bezier = "outQuint", style = "popin 95%" })
hl.animation({ leaf = "windowsOut",        enabled = true, speed = 2.5, bezier = "outCubic", style = "popin 95%" })
hl.animation({ leaf = "windowsMove",       enabled = true, speed = 5,   bezier = "outQuint", style = "slide" })
hl.animation({ leaf = "fade",              enabled = true, speed = 3,   bezier = "outCubic" })
hl.animation({ leaf = "fadeIn",            enabled = true, speed = 2,   bezier = "outCubic" })
hl.animation({ leaf = "fadeOut",           enabled = true, speed = 2,   bezier = "outCubic" })
hl.animation({ leaf = "border",            enabled = true, speed = 3,   bezier = "outCubic" })
hl.animation({ leaf = "workspaces",        enabled = true, speed = 5,   bezier = "outQuint", style = "slide" })
hl.animation({ leaf = "specialWorkspace",  enabled = true, speed = 4,   bezier = "outQuint", style = "slidevert" })
