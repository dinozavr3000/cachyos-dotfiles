-- Внешний вид: отступы, рамки, скругление, блюр и раскладка окон.

hl.config({
    general = {
        gaps_in = 2,
        gaps_out = 3,
        border_size = 1,
        layout = "scrolling",   -- лента колонок на всех рабочих столах
    },

    scrolling = {
        column_width = 0.5,     -- новая колонка — половина экрана
        direction = "right",    -- новые окна открываются справа
        focus_fit_method = 1,   -- при фокусе прокручивать ровно настолько, чтобы окно влезло
    },

    decoration = {
        rounding = 14,
        rounding_power = 2,

        active_opacity = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled = false,
        },

        -- Блюр общий для окон и шелла (бар, панели Noctalia — см. rules.lua)
        blur = {
            enabled = true,
            size = 3,
            passes = 4,
            vibrancy = 0.15,
            vibrancy_darkness = 1.0,
            brightness = 0.9,
            popups = true,
            popups_ignorealpha = 0.3,
            new_optimizations = true,
        },
    },

    misc = {
        disable_hyprland_logo = false,
        disable_splash_rendering = true,
        force_default_wallpaper = 1,
    },
})
