-- Noctalia: блюр за баром, панелями, уведомлениями, OSD и караоке (плагин tranzem/media-lyrics). ignore_alpha 0.2 —
-- чтобы размывался и прозрачный (0.3) бар, но не пустые области вокруг скруглений.
hl.layer_rule({
    name = "noctalia",
    match = { namespace = "^noctalia-(bar-.+|attached-.+|notification|dock|panel|osd|desktop-widget-(noctalia/lyrics|tranzem/media-lyrics|alex/media-lyrics):.+)$" },
    ignore_alpha = 0.2,
    blur = true,
    blur_popups = true,
    -- xray: true — под стеклом всегда размытые обои, а не окна под панелью (power menu, буфер обмена
    -- и лаунчер выглядят так же светло, как бар, даже поверх тёмного окна).
    -- false — сквозь стекло видны размытые окна под панелью. Сейчас на пробу false.
    xray = false
})

-- Окна: прозрачность и fullscreen для отдельных приложений
hl.window_rule({ match = { class = "thunar" }, opacity = "0.75 0.65 override"})
hl.window_rule({ match = { class = "mpv" }, fullscreen = true, rounding = 0, no_blur = true, opacity = "1.0 1.0 override"})
hl.window_rule({ match = { class = "balls-in-circle" }, fullscreen = true, rounding = 0, no_blur = true, opacity = "1.0 1.0 override"})
hl.window_rule({ match = { class = "org.telegram.desktop", title = "Просмотр медиа" }, fullscreen = true, opacity = "1.0 1.0 override"})
