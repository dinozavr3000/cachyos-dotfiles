-- Облегчённый вид без блюра и анимаций (сейчас не подключён в hyprland.lua).
-- Чтобы включить: заменить require("appearance") и require("animations") на require("appearance_lite").

hl.config({
    general = {
        gaps_in = 2,
        gaps_out = 3,
        border_size = 1,
    },
  
    decoration = {
        rounding = 14,
        rounding_power = 2,

        shadow = {
            enabled = false,
        },

        blur = {
            enabled = false,
        },
    },

    animations = {
        enabled = false,
    },

    misc = {
        disable_hyprland_logo = false,
        disable_splash_rendering = true,
        force_default_wallpaper = 1,
    },
})
