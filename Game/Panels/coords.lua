local LPS = _G.ArpeksLPS and _G.ArpeksLPS.LPS
if not LPS then return end

local function getDB() return LPS:GetDB() or {} end

LPS:RegisterDatatext({
    key = "coords",
    nameKey = "COORDS",
    events = { "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED_INDOORS" },
    ticker = math.max(tonumber(getDB().general and getDB().general.coordsTimeUpdate) or 0.2, 0.05),
    update = function(f)
        local db = getDB()

        local x, y = LPS:GetPlayerCoords()
        if f.text then
            if x and y then
                local dig = (db.show and db.show.dig) and 2 or 0
                local xf = LPS:Round(x * 100, dig)
                local yf = LPS:Round(y * 100, dig)
                local newText
                if dig == 0 then
                    newText = string.format("%d | %d", xf, yf)
                else
                    newText = string.format("%.2f | %.2f", xf, yf)
                end
                if f._lpsLastText ~= newText then
                    f._lpsLastText = newText
                    f.text:SetText(newText)
                end
            elseif f._lpsLastText ~= "N/A" then
                f._lpsLastText = "N/A"
                f.text:SetText("N/A")
            end
        end
    end,
    onClick = function(self, button)
        if button == "LeftButton" then
            ToggleWorldMap()
            if WorldMapFrame then
                WorldMapFrame:ClearAllPoints()
                WorldMapFrame:SetPoint("CENTER", UIParent, "CENTER")
            end
        end
    end,
})

--- Компактные отступы и минимальная ширина мини-фреймов координат у панели локации.
local ATTACHED_PADDING_X = 10
local ATTACHED_MIN_WIDTH = 40

--- Эталон самого широкого текста ("-100.00" — максимальная координата): ширина
--- мини-фрейма фиксируется по нему, чтобы смена цифр во время движения
--- не заставляла фрейм прыгать.
local WIDTH_TEMPLATE = "-100.00"

--- Обновление одной оси (X или Y) мини-фрейма координат.
local function updateAttachedCoords(f)
    local db = getDB()

    if f._lpsMeasureText then
        local tw = f._lpsMeasureText(WIDTH_TEMPLATE)
        f._lpsMinWidth = math.max(ATTACHED_MIN_WIDTH, tw + ATTACHED_PADDING_X * 2)
    end

    local x, y = LPS:GetPlayerCoords()
    if f.text then
        if x and y then
            local dig = (db.show and db.show.dig) and 2 or 0
            local v = (f._lpsCoordsAxis == "X") and x or y
            local vf = LPS:Round(v * 100, dig)
            local newText
            if dig == 0 then
                newText = string.format("%d", vf)
            else
                newText = string.format("%.2f", vf)
            end
            if f._lpsLastText ~= newText then
                f._lpsLastText = newText
                f.text:SetText(newText)
            end
        elseif f._lpsLastText ~= "N/A" then
            f._lpsLastText = "N/A"
            f.text:SetText("N/A")
        end
    end
end

--- Создаёт мини-фрейм координат (ось "X" или "Y"), пристёгнутый к панели локации.
--- @param axis string "X" или "Y"
--- @return table? f
function LPS:EnsureLocCoordsFrame(axis)
    local frames = LPS.frame
    local loc = frames and frames.location
    if not frames or not loc then return nil end
    local key = "coords" .. axis
    if frames[key] then return frames[key] end

    local db = getDB()
    local bgR, bgG, bgB, bgA = LPS:GetColor("bg")
    local bdR, bdG, bdB, bdA = LPS:GetColor("border")
    ---@type LPSFrameParams
    local params = {
        name = "LPS_Coords" .. axis,
        frameType = "Button",
        parent = loc,
        --- Начальная точка: ApplyLocCoords сразу перепривязывает фрейм
        --- к соответствующему краю панели локации.
        anchor = { "CENTER", loc, "CENTER", 0, 0 },
        hidden = true,
        padding = { ATTACHED_PADDING_X, (db.layout and db.layout.dtPaddingY) or 7 },
        fontSize = db.settings and db.settings.fontSize or 12,
        bgColor = { bgR, bgG, bgB, bgA },
        borderColor = { bdR, bdG, bdB, bdA },
        updateFunc = function(fr) updateAttachedCoords(fr) end,
        updateTicker = { interval = math.max(tonumber(db.general and db.general.coordsTimeUpdate) or 0.5, 0.05) },
        registerClicks = { "LeftButtonUp" },
        onClick = function(self, button)
            if button == "LeftButton" then
                ToggleWorldMap()
                if WorldMapFrame then
                    WorldMapFrame:ClearAllPoints()
                    WorldMapFrame:SetPoint("CENTER", UIParent, "CENTER")
                end
            end
        end,
    }

    local f = LPS:CreateFrame(params)
    if f then
        f._lpsCoordsAxis = axis
        f._lpsMinWidth = ATTACHED_MIN_WIDTH
        frames[key] = f
    end
    return f
end

--- Показывает/скрывает мини-фреймы координат (X слева, Y справа) у краёв панели
--- локации с настраиваемым отступом (layout.locCoordsGap). Вертикальный отступ
--- равен отступу боковых фреймов (dtPaddingY), поэтому высота совпадает
--- с высотой боковых панелей.
function LPS:ApplyLocCoords()
    local db = getDB()
    local frames = LPS.frame
    local loc = frames and frames.location
    if not frames or not loc then return end

    if db.show and db.show.locCoords then
        local py = tonumber(db.layout and db.layout.dtPaddingY) or 7
        local gap = tonumber(db.layout and db.layout.locCoordsGap) or 0
        for _, axis in ipairs({ "X", "Y" }) do
            local f = LPS:EnsureLocCoordsFrame(axis)
            if f then
                f._lpsPaddingY = py
                f:ClearAllPoints()
                if axis == "X" then
                    f:SetPoint("RIGHT", loc, "LEFT", -gap, 0)
                else
                    f:SetPoint("LEFT", loc, "RIGHT", gap, 0)
                end
                if not f:IsShown() then f:Show() end
                if f._lpsUpdateFunc then f._lpsUpdateFunc(f) end
            end
        end
    else
        if frames.coordsX then frames.coordsX:Hide() end
        if frames.coordsY then frames.coordsY:Hide() end
    end
end
