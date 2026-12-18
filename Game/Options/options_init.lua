local LPS = _G.ArpeksLPS and _G.ArpeksLPS.LPS
if not LPS then return end

LPS.Options = LPS.Options or {}
LPS.Options.BuildTree = LPS.Options.BuildTree or {}
LPS.Options.BuildTree.tabs = LPS.Options.BuildTree.tabs or {}

--- Единая точка применения настроек: инвалидация кэша, пересчёт layout,
--- обновление нативного окна опций.
function LPS:ApplyOptionsRefresh()
    if LPS.RefreshAfterProfileChange then
        LPS:RefreshAfterProfileChange()
    end
    if LPS.RefreshOptionWindowPage then
        LPS:RefreshOptionWindowPage()
    end
end

--- Запись значения по «точечному» пути в БД ("general.is24H").
--- @param path string
--- @param value any
function LPS:SetOptionByPath(path, value)
    local db = LPS:GetDB()
    if not db or type(path) ~= "string" then return end
    local cur, segs = db, {}
    for seg in path:gmatch("[^%.]+") do segs[#segs + 1] = seg end
    for i = 1, #segs - 1 do
        cur[segs[i]] = cur[segs[i]] or {}
        cur = cur[segs[i]]
    end
    cur[segs[#segs]] = value
    LPS:ApplyOptionsRefresh()
end

--- Собирает и возвращает полное дерево настроек.
function LPS:GetOptionsTree()
    local tabs = LPS.Options.BuildTree.tabs
    return {
        name = LPS.addon.title .. " v" .. LPS.addon.version,
        childGroups = "tab",
        args = {
            general = tabs.general and tabs.general() or {},
            show = tabs.show and tabs.show() or {},
            tooltip = tabs.tooltip and tabs.tooltip() or {},
            layout = tabs.layout and tabs.layout() or {},
            profiles = tabs.profiles and tabs.profiles() or {},
            about = tabs.about and tabs.about() or {},
        },
    }
end

local aboutAuthor = nil
if LPS.GetAddOnMetadata and LPS.addon and LPS.addon.name then
    aboutAuthor = LPS.GetAddOnMetadata(LPS.addon.name, "Author")
end
if not aboutAuthor or aboutAuthor == "" then
    aboutAuthor = "Arpeks"
end
LPS.Options.aboutAuthor = aboutAuthor

--------------------------------------------------
-- Метки «НОВИНКА» для новых пунктов меню
--------------------------------------------------
--- Реестр новых пунктов: путь -> версия, в которой пункт добавлен.
--- Метка показывается, пока версия аддона >= указанной и пункт ещё не
--- просмотрен (не наведён мышкой). Просмотр хранится в LPS_DB.global.newSeen
--- (для всего аккаунта, переживает смену профиля).
--- Форматы пути:
---   - ключ страницы-вкладки:        "show", "layout" (метка на кнопке слева);
---   - путь пункта настроек:         "show.locCoords" (метка на строке).
--- Заполняется при каждом релизе (вместе с обновлением CHANGELOG.md):
--- новые пункты получают свои ключи с версией релиза.
LPS.Options.NEW = {
    ["show"] = "2.2.5",
    ["layout"] = "2.2.5",
    ["show.locCoords"] = "2.2.5",
    ["layout.locCoordsGap"] = "2.2.5",
}

--- Режим отладки: случайные пункты помечаются новинками (проверка меток).
--- Выборка пересобирается при каждом открытии окна настроек; отдельно от
--- релизного NEW, чтобы не смешивать реестры.
LPS.Options.DEBUG_NEW = {}

--- Сравнение версий вида "a.b.c": >0 если a больше b, <0 если меньше, 0 если равны.
--- Числа вне цифр игнорируются (беты вида "2.3-beta" сравниваются по "2.3").
function LPS:CompareVersions(a, b)
    local function parts(v)
        local t = {}
        for num in tostring(v or ""):gmatch("%d+") do t[#t + 1] = tonumber(num) end
        return t
    end
    local pa, pb = parts(a), parts(b)
    for i = 1, math.max(#pa, #pb) do
        local va, vb = pa[i] or 0, pb[i] or 0
        if va ~= vb then return va > vb and 1 or -1 end
    end
    return 0
end

--- Записи реестра новинки: релизный NEW и отладочный DEBUG_NEW.
local function newRegistries()
    return { LPS.Options.NEW, LPS.Options.DEBUG_NEW }
end

--- Показывать ли метку «НОВИНКА» для пути (версия вышла и пункт не просмотрен).
function LPS:IsOptionNew(path)
    for _, reg in ipairs(newRegistries()) do
        local since = reg and reg[path]
        if since then
            if LPS:CompareVersions(LPS.addon.version, since) >= 0 then
                local acc = LPS:GetAccountDB()
                local seen = acc and acc.newSeen
                if not (seen and seen[path] == since) then
                    return true
                end
            end
        end
    end
    return false
end

--- Есть ли новинки в категории: сам путь или любой вложенный (show.locCoords).
--- Используется для кнопок категорий: метка держится, пока внутри есть хоть
--- одна непрочитанная новинка.
function LPS:HasNewInPath(prefix)
    if LPS:IsOptionNew(prefix) then return true end
    local head = prefix .. "."
    for _, reg in ipairs(newRegistries()) do
        for path in pairs(reg or {}) do
            if path:sub(1, #head) == head and LPS:IsOptionNew(path) then
                return true
            end
        end
    end
    return false
end

--- Отметить путь просмотренным: метка больше не показывается (до следующей
--- версии, в которой пункт снова станет новым). Вызывается при наведении.
function LPS:MarkOptionSeen(path)
    local acc = LPS:GetAccountDB()
    if not acc then return end
    acc.newSeen = acc.newSeen or {}
    for _, reg in ipairs(newRegistries()) do
        local since = reg and reg[path]
        if since and acc.newSeen[path] ~= since then
            acc.newSeen[path] = since
        end
    end
end

--- Отладка: собирает листовые пункты дерева: {node, path} (path = tab.key).
function LPS:CollectDebugNewPaths(group, prefix, out)
    local args = group and group.args
    if type(args) ~= "table" then return out end
    for key, node in pairs(args) do
        if type(node) == "table" then
            if type(node.args) == "table" or type(node.args) == "function" then
                LPS:CollectDebugNewPaths(node, prefix, out)
            elseif node.get or node.func then
                out[#out + 1] = { node = node, path = prefix .. "." .. tostring(key) }
            end
        end
    end
    return out
end

--- Отладка: случайные пункты помечаются новинками. Вызывается при каждом
--- построении страниц (BuildOptionPages): newKey прописывается в узлы
--- текущего дерева (строки получают метку через CollectOptionRows), пути —
--- в DEBUG_NEW (для IsOptionNew/HasNewInPath и кнопок категорий).
--- По умолчанию метки получают два случайных пункта на весь режим.
function LPS:DebugRollNewMarks(count)
    if not LPS.DEBUG then return end
    LPS.Options.DEBUG_NEW = {}
    local tree = LPS.Options.tree
    if not tree or type(tree.args) ~= "table" then return end
    local version = tostring(LPS.addon.version or "0")
    local pool = {}
    for tabKey, tab in pairs(tree.args) do
        if type(tab) == "table" then
            LPS:CollectDebugNewPaths(tab, tostring(tabKey), pool)
        end
    end
    local picked = 0
    for _ = 1, math.min(#pool, count or 2) do
        local idx = math.random(#pool)
        local leaf = pool[idx]
        leaf.node.newKey = leaf.path
        LPS.Options.DEBUG_NEW[leaf.path] = version
        picked = picked + 1
        pool[idx] = pool[#pool]
        pool[#pool] = nil
    end
    return picked
end
