-- Stacked Clock: раз в секунду проверяет время и цвета палитры; когда что-то поменялось,
-- перерисовывает PNG через render.py и показывает его. У каждой отрисовки своё имя файла:
-- Noctalia кэширует картинку по пути, и с двумя чередующимися именами (a/b) часы через пару
-- минут застревали на старом времени.

local dir = noctalia.pluginDir() or "."
local dataDir = noctalia.pluginDataDir() or "/tmp"
local lastKey = ""
local seq = 0
local shown = nil   -- файл, который сейчас на экране
-- Уникальный префикс файлов для этого экземпляра: часы на рабочем столе и на локскрине
-- не должны перезаписывать картинки друг друга
math.randomseed(math.floor(noctalia.nowMs()))
local inst = tostring(math.floor(noctalia.nowMs())) .. "-" .. tostring(math.random(1, 1000000))
local busy = false

local function color(key, fallback)
  local v = noctalia.getConfig(key) or fallback
  if string.sub(v, 1, 1) == "#" then
    return v
  end
  local role = string.match(v, "^([%w_]+)")
  return noctalia.getColor(role) or noctalia.getColor(fallback) or "#ffffff"
end

function update()
  noctalia.setUpdateInterval(1000)
  if busy then
    return
  end
  local now = os.time()
  local hh = noctalia.formatTime("%H", now)
  local mm = noctalia.formatTime("%M", now)
  -- День недели всегда по-английски (рукописный шрифт Water Brush не умеет кириллицу)
  local DAYS = { "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday" }
  local day = DAYS[tonumber(noctalia.formatTime("%u", now)) or 1]
  local height = noctalia.getConfig("height") or 240
  local shadow = (noctalia.getConfig("shadow") or 0) / 100
  local fg = color("hour_color", "on_surface")
  local primary = color("minute_color", "primary")
  local secondary = color("day_color_end", "tertiary")
  local shadowColor = noctalia.getColor("shadow") or "#000000"

  -- Дата под часами (по-английски, как и день недели): «December 6»
  local MONTHS = { "January", "February", "March", "April", "May", "June", "July",
    "August", "September", "October", "November", "December" }
  local showDate = noctalia.getConfig("show_date") == true
  local dateText = MONTHS[tonumber(noctalia.formatTime("%m", now)) or 1] .. " " .. tostring(tonumber(noctalia.formatTime("%d", now)))
  local dateColor = color("date_color", "on_surface_variant")

  local key = table.concat({ hh, mm, day, tostring(height), tostring(shadow), fg, primary, secondary,
    tostring(showDate), dateText, dateColor }, "|")
  if key == lastKey then
    return
  end

  seq = seq + 1
  local out = dataDir .. "/clock-" .. inst .. "-" .. tostring(seq) .. ".png"
  busy = true
  noctalia.runAsync({ "python3", dir .. "/render.py", out, hh, mm, day, tostring(height),
    fg, primary, secondary, shadowColor, tostring(shadow) }, function(r)
    busy = false
    if r.exitCode ~= 0 then
      noctalia.log("stacked-clock: render failed: " .. r.stderr)
      return
    end
    local w, h = string.match(r.stdout, "(%d+) (%d+)")
    lastKey = key
    local img = ui.image({ key = "clock", path = out, width = tonumber(w), height = tonumber(h), fit = "contain" })
    if showDate then
      desktopWidget.render(ui.column({ key = "root", align = "center", gap = 0 }, {
        img,
        ui.label({ key = "date", text = dateText, fontSize = math.floor(height * 0.11 + 0.5),
          color = dateColor, textAlign = "center" }),
      }))
    else
      desktopWidget.render(img)
    end
    if shown then noctalia.removeFile(shown) end
    shown = out
  end, 10000)
end
