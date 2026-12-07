-- Мониторы.
-- Любой монитор: родное разрешение с максимальной частотой, масштаб подбирается сам.
hl.monitor({
    output = "",
    mode = "highrr",
    position = "auto",
    scale = "auto",
})

-- Мой Xiaomi 2K 165 Гц — по модели, а не по разъёму (DP-2), чтобы правило не цеплялось к чужим мониторам
hl.monitor({
    output = "desc:Xiaomi Corporation Mi Monitor",
    mode = "2560x1440@165",
    position = "auto",
    scale = 1,
})
