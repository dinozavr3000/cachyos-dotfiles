-- spring — «физичные» пружины с критическим демпфированием: движение живое, но без отскока.
-- Длительность задаёт сама пружина (stiffness/dampening), speed на неё почти не влияет.
hl.curve("spring",     { type = "spring", mass = 1, stiffness = 120, dampening = 22 })
hl.curve("springSoft", { type = "spring", mass = 1, stiffness = 70,  dampening = 17 })
hl.curve("outCubic",   { type = "bezier", points = { {0.33, 1}, {0.68, 1} } })

hl.animation({ leaf = "global",            enabled = true, speed = 4,   spring = "spring" })
hl.animation({ leaf = "windows",           enabled = true, speed = 4,   spring = "spring",     style = "slide" })
hl.animation({ leaf = "windowsIn",         enabled = true, speed = 4,   spring = "spring",     style = "popin 92%" })
hl.animation({ leaf = "windowsOut",        enabled = true, speed = 2.5, bezier = "outCubic",   style = "popin 92%" })
hl.animation({ leaf = "windowsMove",       enabled = true, speed = 5,   spring = "springSoft", style = "slide" })
hl.animation({ leaf = "fade",              enabled = true, speed = 3,   bezier = "outCubic" })
hl.animation({ leaf = "fadeIn",            enabled = true, speed = 2,   bezier = "outCubic" })
hl.animation({ leaf = "fadeOut",           enabled = true, speed = 2,   bezier = "outCubic" })
hl.animation({ leaf = "border",            enabled = true, speed = 3,   bezier = "outCubic" })
hl.animation({ leaf = "workspaces",        enabled = true, speed = 5,   spring = "springSoft", style = "slide" })
hl.animation({ leaf = "specialWorkspace",  enabled = true, speed = 4,   spring = "spring",     style = "slidevert" })
