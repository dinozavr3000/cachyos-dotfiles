--!nonstrict
-- Имя приложения в фокусе. Класс окна приходит из событий Hyprland (activewindow>>класс,заголовок),
-- по классу ищем .desktop-файл (имя файла или StartupWMClass) и берём из него Name=.
-- Поиск идёт отдельным процессом (resolve.py): читать все .desktop прямо из Luau слишком долго —
-- Noctalia прерывает скрипт по лимиту времени. Результаты кэшируются по классу.

local ICON_PX = 16

local nameCache = {}       -- класс -> отображаемое имя
local pending = {}         -- класс -> идёт поиск
local iconCache = {}       -- класс -> путь к иконке или false
local currentClass = ""

local function fallbackName(class)
  local seg = class:match("([^%.]+)$") or class
  return seg:sub(1, 1):upper() .. seg:sub(2)
end

local function appIcon(class)
  if iconCache[class] == nil then
    iconCache[class] = noctalia.appIconPath(class, ICON_PX) or false
  end
  return iconCache[class] or nil
end

local show

local function resolve(class)
  if pending[class] then return end
  pending[class] = true
  noctalia.runAsync({ "python3", noctalia.pluginDir() .. "/resolve.py", class }, function(result)
    pending[class] = nil
    local name = (result.stdout or ""):gsub("%s+$", "")
    nameCache[class] = name ~= "" and name or fallbackName(class)
    if class == currentClass then show(class) end
  end)
end

show = function(class)
  currentClass = class or ""
  if currentClass == "" then
    local empty = noctalia.getConfig("empty_label") or ""
    if empty == "" then
      barWidget.setVisible(false)
      return
    end
    barWidget.setVisible(true)
    barWidget.setGlyph("app-window")
    barWidget.setText(empty)
    barWidget.clearTooltip()
    return
  end
  local name = nameCache[currentClass]
  if name == nil then
    resolve(currentClass)
    name = fallbackName(currentClass)   -- пока ищем — временное имя, чтобы виджет не мигал
  end
  barWidget.setVisible(true)
  local icon = noctalia.getConfig("show_icon") ~= false and appIcon(currentClass) or nil
  if icon then
    barWidget.setImage(icon, false, ICON_PX)
  else
    barWidget.setGlyph("app-window")
  end
  barWidget.setText(name)
  barWidget.setTooltip(currentClass)
end

local function queryActive()
  noctalia.runAsync({ "hyprctl", "-j", "activewindow" }, function(result)
    local ok, data = pcall(noctalia.json.decode, result.stdout or "")
    show(ok and type(data) == "table" and data.class or "")
  end)
end

local sub = noctalia.compositor.subscribe(nil, function(event, data)
  if event == "activewindow" then
    show((data or ""):match("^([^,]*)") or "")
  elseif event == "reset" then
    queryActive()
  end
end)
if sub == nil then
  noctalia.log("active-app: no compositor event stream on " .. noctalia.compositor.name())
end

function onConfigChanged()
  iconCache = {}
  show(currentClass)
end

barWidget.setVisible(false)
queryActive()
