-- Автозапуск при старте Hyprland
hl.on("hyprland.start", function()
    hl.exec_cmd("noctalia")                                 -- оболочка: бар, лаунчер, уведомления, обои
    hl.exec_cmd("systemctl --user start sye.service")
    hl.exec_cmd("hyprctl setcursor Bibata-Modern-Classic 24")
end)
