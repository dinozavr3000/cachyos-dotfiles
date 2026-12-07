-- Автозапуск при старте Hyprland
hl.on("hyprland.start", function()
    -- Сначала привязываем виджеты/обои Noctalia к реальному монитору (на чужом ПК это не DP-2), потом сам шелл
    hl.exec_cmd("python3 ~/.config/hypr/scripts/noctalia-outputs.py; noctalia")  -- оболочка: бар, лаунчер, уведомления, обои
    hl.exec_cmd("systemctl --user start sye.service")
    hl.exec_cmd("hyprctl setcursor Bibata-Modern-Classic 24")
    -- Тема курсора для GTK-приложений и порталов (без этого часть программ берёт Adwaita)
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme Bibata-Modern-Classic; gsettings set org.gnome.desktop.interface cursor-size 24")
end)
