-- Ввод: раскладки, мышь, колёсико в биндах.

hl.config({
    input = {
        kb_layout = "us,ru",
        kb_options = "grp:caps_toggle",   -- смена раскладки на Caps Lock

        sensitivity = 0.3,
        accel_profile = "flat",           -- без ускорения мыши
    },

    binds = {
        scroll_event_delay = 0,           -- Super+колёсико прокручивает ленту без задержки между щелчками
    },
})
