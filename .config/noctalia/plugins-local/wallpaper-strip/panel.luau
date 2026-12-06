--!nonstrict
-- Лента обоев: выбранная карточка всегда в центре, по бокам — узкие соседи (по кругу).
-- При смене выбора лента плавно доезжает до нового центра (onFrameTick).

local dir = noctalia.pluginDir() or "."
local cache = (noctalia.pluginDataDir() or "/tmp") .. "/thumbs"

local walls = {}      -- { path, narrow, wide }
local sel = 1         -- индекс выбранной карточки
local slide = 0       -- текущий сдвиг ленты в px (анимация, стремится к 0)
local loading = false
local K = 5           -- сколько карточек показывать с каждой стороны от выбранной

local function sizes()
  local h = noctalia.getConfig("card_height") or 400
  local s = math.floor(h * 0.325 + 0.5)      -- наклон (сдвиг верхнего края вправо)
  return {
    h = h,
    s = s,
    nw = math.floor(h * 0.75 + 0.5),         -- узкая карточка
    ww = math.floor(h * 2.25 + 0.5),         -- выбранная карточка
    ov = s - math.floor(h * 0.035 + 0.5),    -- насколько карточки заходят друг на друга (зазор ~14px)
  }
end

local function apply(i)
  local w = walls[i]
  if w then
    noctalia.setWallpaper(w.path)
  end
end

local render

-- Монитор, на котором открыта лента (в панели focusedOutputName() бывает nil)
function focusedOutput()
  local outs = noctalia.outputs() or {}
  local name = noctalia.focusedOutputName()
  for _, o in ipairs(outs) do
    if (name and o.name == name) or (not name and o.focused) then
      return o
    end
  end
  return outs[1]
end

-- Сдвинуть выбор на d карточек; лента стартует со смещением и доезжает до центра
local function move(d)
  local n = #walls
  if n == 0 or d == 0 then
    return
  end
  local z = sizes()
  local step = z.ww / 2 + z.nw / 2 - z.ov     -- расстояние между центрами выбранной и соседней
  local far = z.nw - z.ov                     -- между центрами двух узких
  local dist = step + (math.abs(d) - 1) * far
  slide = slide + (d > 0 and dist or -dist)
  sel = ((sel - 1 + d) % n) + 1
  panel.setNeedsFrameTick(true)
  render()
end

render = function()
  local n = #walls
  if n == 0 then
    panel.render(ui.column({ align = "center", padding = 24 }, {
      ui.label({ text = loading and "Готовлю превью…" or "В папке обоев нет картинок", fontSize = 16,
        color = "on_surface_variant" }),
    }))
    return
  end
  local z = sizes()
  local k = math.min(K, math.floor((n - 1) / 2))
  local cards = {}
  local out = focusedOutput()
  local rowW = z.ww + 2 * k * (z.nw - z.ov)
  local innerW = ((out and out.width) or 2560) - 40   -- ширина панели без отступов
  local shift = slide - math.max(0, rowW - innerW) / 2
  for d = -k, k do
    local i = ((sel - 1 + d) % n) + 1
    local w = walls[i]
    local isSel = d == 0
    table.insert(cards, ui.image({
      key = "w" .. i,
      path = isSel and w.wide or w.narrow,
      width = isSel and z.ww or z.nw,
      height = z.h,
      fit = "stretch",
      translateX = shift,
      opacity = isSel and 1 or math.max(0.35, 0.9 - 0.1 * math.abs(d)),
      onClick = function()
        if d ~= 0 then
          move(d)
        end
        apply(i)
        if noctalia.getConfig("close_on_click") == true then
          panel.close()
        end
      end,
    }))
  end
  panel.render(ui.column({ key = "root", align = "center", clip = true, paddingV = 4 }, {
    ui.row({ key = "strip", gap = -z.ov, align = "center" }, cards),
  }))
end

function onFrameTick(dt)
  -- Экспоненциальное затухание: быстрые нажатия складываются, без рывков
  slide = slide * math.exp(-dt / 70)
  if math.abs(slide) < 0.5 then
    slide = 0
    panel.setNeedsFrameTick(false)
  end
  render()
end

local function load()
  if loading then
    return
  end
  loading = true
  local wdir = noctalia.wallpaperDirectory() or "~/Pictures/Wallpapers"
  local z = sizes()
  local border = noctalia.getColor("primary") or "#ffffff"
  noctalia.runAsync({ "python3", dir .. "/thumbs.py", wdir, cache, tostring(z.nw), tostring(z.ww),
    tostring(z.h), tostring(z.s), border }, function(r)
    loading = false
    if r.exitCode ~= 0 then
      noctalia.log("wallpaper-strip: thumbs.py failed: " .. tostring(r.stderr))
    end
    local list = {}
    for line in string.gmatch(r.stdout or "", "[^\n]+") do
      local p, nrw, wde = string.match(line, "^(.-)\t(.-)\t(.-)$")
      if p then
        table.insert(list, { path = p, narrow = nrw, wide = wde })
      end
    end
    walls = list
    -- Выбираем текущие обои
    local out = focusedOutput()
    local cur = (out and noctalia.wallpaperPath(out.name)) or ""
    sel = 1
    for i, w in ipairs(walls) do
      if w.path == cur then
        sel = i
      end
    end
    slide = 0
    render()
  end, 120000)
end

function onOpen(context)
  render()
  load()
end

function onKey(chord, pressed)
  if not pressed then
    return
  end
  if chord == "Left" or chord == "h" then
    move(-1)
  elseif chord == "Right" or chord == "l" then
    move(1)
  elseif chord == "Home" then
    move(1 - sel)
  elseif chord == "End" then
    move(#walls - sel)
  elseif chord == "Return" or chord == "KP_Enter" or chord == "space" then
    apply(sel)
    panel.close()
  end
end

-- noctalia msg plugin alex/wallpaper-strip:strip all <next|prev|apply>
function onIpc(event, payload)
  if event == "next" then
    move(1)
  elseif event == "prev" then
    move(-1)
  elseif event == "apply" then
    apply(sel)
  end
end
